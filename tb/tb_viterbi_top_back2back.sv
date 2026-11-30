`timescale 1ns/1ps
// Testbench top: 3 khung lien tiep, khung moi duoc chap nhan o T14 trong
// khi TBU van dang truy vet khung truoc (back-to-back).
// Test truc tiep, kiem tra tu dong, khong dung SVA.
// Chi dung tin hieu co trong spec va RTL:
//   viterbi_top: clk, rstn, viterbi_enable, input_data, output_data,
//   output_done.
// Dinh thoi 1 khung (T0-T17 theo spec): T0 chap nhan, T1-T8 cap vao,
// T9-T16 truy vet, output_done = 1 trong chu ky T17.
// Latency do duoc tu canh len chap nhan den canh len bat output_done
// la 16 chu ky: canh len chap nhan ket thuc chu ky T0, canh len bat
// output_done ket thuc chu ky T16 va mo chu ky T17.
// Khung 1: input_data = 16'hF3E2, chap nhan o canh len so 1 (sau khi
//   thoat reset), done bat o canh len so 17, output_data = 8'hCA.
// Khung 2: input_data = 16'h0000, chap nhan o canh len so 15, tuc la
//   chu ky T14 cua khung 1 (luc nay TBU cua khung 1 van dang truy vet,
//   SMU vua het pha Doc), done bat o canh len so 31, output_data = 8'h00.
// Khung 3: input_data = 16'hFFFF, chap nhan o canh len so 29, done bat
//   o canh len so 45, output_data = 8'hC9.
// Gia tri mong doi tinh tu mo hinh ref_decode doc lap cua testbench
// vet can (thu at toan Viterbi K=3, R=1/2, da thuc x^2+x+1 va x^2+1).
// Kiem tra: output_data dung, output_done bat dung 16 chu ky sau khi
// chap nhan, xung output_done chi dai 1 chu ky, khong co xung
// output_done ngoai du kien giua cac khung.
// Chu ky: 10 ns. Bo dem chu ky dung gan khong dong bo (nonblocking) va
// chi doc o canh xuong de tranh race. Dau vao doi o canh xuong.
module tb_viterbi_top_back2back;

  localparam integer MAX_WAIT_CYCLES = 40;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg viterbi_enable = 1'b0;
  reg [15:0] input_data = 16'd0;
  wire [7:0] output_data;
  wire output_done;

  integer tests = 0;
  integer errors = 0;
  integer cyc = 0;
  integer wait_cycles = 0;
  integer acc1 = 0;
  integer acc2 = 0;
  integer acc3 = 0;

  viterbi_top dut (
    .clk(clk), .rstn(rstn), .viterbi_enable(viterbi_enable),
    .input_data(input_data), .output_data(output_data),
    .output_done(output_done)
  );

  always #5 clk = ~clk;
  always @(posedge clk) cyc <= cyc + 1;

  // Chap nhan 1 khung o canh len so target (dem tu luc thoat reset).
  // viterbi_enable duoc dat o canh xuong khi cyc = target - 1.
  task automatic launch_frame(input [15:0] frame_value,
                              input integer target_cyc,
                              input integer test_id,
                              output integer got_cyc);
    begin
      while (cyc != target_cyc - 1) @(negedge clk);
      input_data = frame_value;
      viterbi_enable = 1'b1;
      @(posedge clk);
      @(negedge clk);
      got_cyc = cyc;
      viterbi_enable = 1'b0;
      tests = tests + 1;
      if (got_cyc != target_cyc || output_done !== 1'b0) begin
        errors = errors + 1;
        $display("LOI test %0d: chap nhan khung %h o chu ky %0d (mong %0d), output_done=%b",
                 test_id, frame_value, got_cyc, target_cyc, output_done);
      end
    end
  endtask

  // Cho xung output_done, kiem tra bat dung 16 chu ky sau khi chap nhan,
  // dung output_data, xung chi dai 1 chu ky.
  task automatic wait_done(input [7:0] exp_data, input integer frame_accept_cyc,
                           input integer test_id);
    begin
      wait_cycles = 0;
      while (output_done !== 1'b1 && wait_cycles < MAX_WAIT_CYCLES) begin
        @(negedge clk);
        wait_cycles = wait_cycles + 1;
      end
      tests = tests + 1;
      if (output_done !== 1'b1) begin
        errors = errors + 1;
        $display("LOI test %0d: khong thay output_done sau %0d chu ky cho",
                 test_id, MAX_WAIT_CYCLES);
      end else begin
        if (output_data !== exp_data || (cyc - frame_accept_cyc) !== 16) begin
          errors = errors + 1;
          $display("LOI test %0d: output_data=%h (mong %h), done bat o chu ky %0d sau khi chap nhan (mong 16)",
                   test_id, output_data, exp_data, cyc - frame_accept_cyc);
        end
        // Xung output_done chi dai 1 chu ky
        @(negedge clk);
        tests = tests + 1;
        if (output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI test %0d: output_done khong ve 0 sau 1 chu ky", test_id);
        end
      end
    end
  endtask

  initial begin
    repeat (2) @(posedge clk);
    @(negedge clk); rstn = 1'b1;
    cyc = 0;

    // Khung 1: chap nhan o canh len 1 (T0), done bat o canh len 17
    launch_frame(16'hF3E2, 1, 1, acc1);
    // Khung 2: chap nhan o canh len 15 (T14 cua khung 1)
    launch_frame(16'h0000, 15, 2, acc2);
    // Done cua khung 1 bat o canh len 17
    wait_done(8'hCA, acc1, 3);
    // Khung 3: chap nhan o canh len 29 (T14 cua khung 2)
    launch_frame(16'hFFFF, 29, 4, acc3);
    // Done cua khung 2 bat o canh len 31, cua khung 3 o canh len 45
    wait_done(8'h00, acc2, 5);
    wait_done(8'hC9, acc3, 6);

    // Sau khung cuoi: khong con xung output_done nao nua
    repeat (10) @(negedge clk);
    tests = tests + 1;
    if (output_done !== 1'b0) begin
      errors = errors + 1;
      $display("LOI test 7: output_done = 1 ngoai du kien sau khung cuoi");
    end

    $display("So test: %0d; So loi: %0d", tests, errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
