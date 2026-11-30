`timescale 1ns/1ps

module tb_traceback_unit;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg i_memory_done = 1'b0;
  reg [1:0] i_slt_node = 2'd0;
  reg i_bck_dec_00 = 1'b0;
  reg i_bck_dec_01 = 1'b0;
  reg i_bck_dec_10 = 1'b0;
  reg i_bck_dec_11 = 1'b0;
  wire [7:0] output_data;
  wire output_done;

  integer tests = 0;
  integer errors = 0;

  traceback_unit dut (
    .clk(clk),
    .rstn(rstn),
    .i_memory_done(i_memory_done),
    .i_slt_node(i_slt_node),
    .i_bck_dec_00(i_bck_dec_00),
    .i_bck_dec_01(i_bck_dec_01),
    .i_bck_dec_10(i_bck_dec_10),
    .i_bck_dec_11(i_bck_dec_11),
    .output_data(output_data),
    .output_done(output_done)
  );

  always #5 clk = ~clk;

  task automatic check_out(input [7:0] exp_data, input exp_done, input integer test_id);
    begin
      tests = tests + 1;
      if (output_data !== exp_data || output_done !== exp_done) begin
        errors = errors + 1;
        $display("LOI test %0d: output_data=%h (mong %h), output_done=%b (mong %b)",
                 test_id, output_data, exp_data, output_done, exp_done);
      end
    end
  endtask

  task automatic set_bck(input [3:0] word);
    begin
      i_bck_dec_00 = word[3]; i_bck_dec_01 = word[2];
      i_bck_dec_10 = word[1]; i_bck_dec_11 = word[0];
    end
  endtask

  // Bat dau truy vet o T9: i_memory_done = 1, target = i_slt_node
  task automatic start_trace(input [1:0] slt, input [3:0] word,
                             input [7:0] exp_data, input integer test_id);
    begin
      @(negedge clk);
      i_memory_done = 1'b1; i_slt_node = slt; set_bck(word);
      @(posedge clk); #1; check_out(exp_data, 1'b0, test_id);
      // Ha i_memory_done ngay sau canh len (khong cho canh xuong tiep theo),
      // de buoc trace_step ke tiep doi dung canh xuong ke sau canh len nay.
      i_memory_done = 1'b0;
    end
  endtask

  // 1 buoc truy vet khi run = 1: target = cur
  task automatic trace_step(input [3:0] word, input [7:0] exp_data,
                            input exp_done, input integer test_id);
    begin
      @(negedge clk); set_bck(word);
      @(posedge clk); #1; check_out(exp_data, exp_done, test_id);
    end
  endtask

  // Chay tron 1 khung F3E2: bat dau o T9, truy vet T10-T16, xong o T17.
  task automatic run_frame_f3e2(input integer base_id);
    begin
      start_trace(2'b01, 4'b0000, 8'h40, base_id + 0);      // T9, mem[5]
      trace_step(4'b0010, 8'hA0, 1'b0, base_id + 1);         // T10, mem[4]
      trace_step(4'b0001, 8'h50, 1'b0, base_id + 2);         // T11, mem[3]
      trace_step(4'b1101, 8'hA8, 1'b0, base_id + 3);         // T12, mem[2]
      trace_step(4'b1000, 8'h54, 1'b0, base_id + 4);         // T13, mem[1]
      trace_step(4'b1111, 8'h2A, 1'b0, base_id + 5);         // T14, mem[0]
      trace_step(4'b0000, 8'h95, 1'b0, base_id + 6);         // T15, buoc 2
      trace_step(4'b0000, 8'hCA, 1'b1, base_id + 7);         // T16, buoc 1
    end
  endtask

  initial begin
    // 1. Reset: rstn = 0
    repeat (2) @(posedge clk);
    #1; check_out(8'h00, 1'b0, 1);
    @(negedge clk); rstn = 1'b1;

    // 2. Trang thai nghi: i_memory_done = 0, run = 0
    @(posedge clk); #1; check_out(8'h00, 1'b0, 2);

    // 3. Truy vet khung F3E2: output_data = 8'hCA, output_done = 1 o T17
    run_frame_f3e2(10);
    // 4. Sau khi xong: output_done ve 0 o chu ky sau, output_data giu 8'hCA
    @(posedge clk); #1; check_out(8'hCA, 1'b0, 18);

    // 5. i_memory_done = 1 khi run = 1 thi bat dau lai khung moi:
    //    bat dau lai, chay 1 buoc, roi bat dau lai lan nua.
    start_trace(2'b01, 4'b0000, 8'h40, 20);      // T9 lan 2
    trace_step(4'b0010, 8'hA0, 1'b0, 21);         // T10 lan 2
    start_trace(2'b01, 4'b0000, 8'h40, 22);      // bat dau lai giua chung
    trace_step(4'b0010, 8'hA0, 1'b0, 23);         // T10 lan 3
    trace_step(4'b0001, 8'h50, 1'b0, 24);         // T11 lan 3
    trace_step(4'b1101, 8'hA8, 1'b0, 25);         // T12 lan 3
    trace_step(4'b1000, 8'h54, 1'b0, 26);         // T13 lan 3
    trace_step(4'b1111, 8'h2A, 1'b0, 27);         // T14 lan 3
    trace_step(4'b0000, 8'h95, 1'b0, 28);         // T15 lan 3
    trace_step(4'b0000, 8'hCA, 1'b1, 29);         // T16 lan 3

    $display("So test: %0d; So loi: %0d", tests, errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
