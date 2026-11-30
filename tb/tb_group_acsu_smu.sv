`timescale 1ns/1ps
// Testbench nhom chuc nang: add_compare_select_unit + survivor_memory_unit.
// Test truc tiep, kiem tra tu dong, khong dung SVA.
// Chi dung tin hieu co trong spec va RTL:
//   ACSU: clk, i_valid, i_sof, i_bm00, i_bm01, i_bm10, i_bm11,
//         o_dec_00, o_dec_01, o_dec_10, o_dec_11, o_valid, o_sof, o_slt_node
//   SMU: clk, rstn, i_valid, i_sof, i_dec_00, i_dec_01, i_dec_10, i_dec_11,
//        o_bck_dec_00, o_bck_dec_01, o_bck_dec_10, o_bck_dec_11, o_memory_done
// Noi: o_dec* cua ACSU -> i_dec* cua SMU;
//      o_valid/o_sof cua ACSU -> i_valid/i_sof cua SMU.
// Chuoi Branch Metric la cua khung F3E2 (cap 11, 11, 00, 11, 11, 10, 00, 10).
// Quyet dinh dung, tinh tu cong thuc CSA (chuong 4) va khop voi mo hinh
// ref_decode cua testbench top, cho buoc 3-8:
//   mem[0..5] = 1111, 1000, 1101, 0001, 0010, 0000.
// Chu ky: 10 ns. Branch Metric doi o canh xuong; o_dec kiem tra truoc
// canh len (logic to hop), o_slt_node va dau ra SMU kiem tra sau canh len.
module tb_group_acsu_smu;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg i_valid = 1'b0;
  reg i_sof = 1'b0;
  reg [1:0] i_bm00 = 2'd0;
  reg [1:0] i_bm01 = 2'd0;
  reg [1:0] i_bm10 = 2'd0;
  reg [1:0] i_bm11 = 2'd0;
  wire o_dec_00;
  wire o_dec_01;
  wire o_dec_10;
  wire o_dec_11;
  wire acsu_valid;
  wire acsu_sof;
  wire [1:0] o_slt_node;
  wire o_bck_dec_00;
  wire o_bck_dec_01;
  wire o_bck_dec_10;
  wire o_bck_dec_11;
  wire o_memory_done;

  integer tests = 0;
  integer errors = 0;

  add_compare_select_unit acsu (
    .clk(clk), .i_valid(i_valid), .i_sof(i_sof),
    .i_bm00(i_bm00), .i_bm01(i_bm01), .i_bm10(i_bm10), .i_bm11(i_bm11),
    .o_dec_00(o_dec_00), .o_dec_01(o_dec_01),
    .o_dec_10(o_dec_10), .o_dec_11(o_dec_11),
    .o_valid(acsu_valid), .o_sof(acsu_sof), .o_slt_node(o_slt_node)
  );

  survivor_memory_unit smu (
    .clk(clk), .rstn(rstn), .i_valid(acsu_valid), .i_sof(acsu_sof),
    .i_dec_00(o_dec_00), .i_dec_01(o_dec_01),
    .i_dec_10(o_dec_10), .i_dec_11(o_dec_11),
    .o_bck_dec_00(o_bck_dec_00), .o_bck_dec_01(o_bck_dec_01),
    .o_bck_dec_10(o_bck_dec_10), .o_bck_dec_11(o_bck_dec_11),
    .o_memory_done(o_memory_done)
  );

  always #5 clk = ~clk;

  task automatic check_smu(input [3:0] exp_bck, input exp_done, input integer test_id);
    begin
      tests = tests + 1;
      if ({o_bck_dec_00, o_bck_dec_01, o_bck_dec_10, o_bck_dec_11} !== exp_bck ||
          o_memory_done !== exp_done) begin
        errors = errors + 1;
        $display("LOI test %0d: o_bck=%b%b%b%b (mong %b), o_memory_done=%b (mong %b)",
                 test_id, o_bck_dec_00, o_bck_dec_01, o_bck_dec_10, o_bck_dec_11,
                 exp_bck, o_memory_done, exp_done);
      end
    end
  endtask

  // 1 buoc: kiem tra o_dec truoc canh len, o_slt_node va SMU sau canh len.
  // check_slt = 0 o buoc 1 vi pm01/pm11 chua xac dinh (X).
  task automatic run_step(input [1:0] bm00, input [1:0] bm01,
                          input [1:0] bm10, input [1:0] bm11,
                          input sof, input [3:0] exp_dec,
                          input [1:0] exp_slt, input check_slt,
                          input exp_done, input integer test_id);
    begin
      @(negedge clk);
      i_valid = 1'b1; i_sof = sof;
      i_bm00 = bm00; i_bm01 = bm01; i_bm10 = bm10; i_bm11 = bm11;
      #1;
      tests = tests + 1;
      if ({o_dec_00, o_dec_01, o_dec_10, o_dec_11} !== exp_dec ||
          acsu_valid !== 1'b1 || acsu_sof !== sof) begin
        errors = errors + 1;
        $display("LOI test %0d (truoc canh len): dec=%b%b%b%b (mong %b), acsu_valid=%b, acsu_sof=%b (mong %b)",
                 test_id, o_dec_00, o_dec_01, o_dec_10, o_dec_11, exp_dec,
                 acsu_valid, acsu_sof, sof);
      end
      @(posedge clk); #1;
      if (check_slt) begin
        tests = tests + 1;
        if (o_slt_node !== exp_slt) begin
          errors = errors + 1;
          $display("LOI test %0d (sau canh len): o_slt_node=%b (mong %b)",
                   test_id, o_slt_node, exp_slt);
        end
      end
      // Sau buoc 8: o_memory_done = 1, doc ra mem[5] = 0000; cac buoc
      // truoc do: o_memory_done = 0, o_bck = 0000.
      if (exp_done) check_smu(4'b0000, 1'b1, test_id + 50);
      else          check_smu(4'b0000, 1'b0, test_id + 50);
    end
  endtask

  initial begin
    repeat (2) @(posedge clk);
    @(negedge clk); rstn = 1'b1;

    // Buoc 1-8 cua khung F3E2
    run_step(2'd2, 2'd1, 2'd1, 2'd0, 1'b1, 4'b0000, 2'b00, 1'b0, 1'b0, 1);
    run_step(2'd2, 2'd1, 2'd1, 2'd0, 1'b0, 4'b0000, 2'b01, 1'b1, 1'b0, 2);
    run_step(2'd0, 2'd1, 2'd1, 2'd2, 1'b0, 4'b1111, 2'b10, 1'b1, 1'b0, 3);
    run_step(2'd2, 2'd1, 2'd1, 2'd0, 1'b0, 4'b1000, 2'b00, 1'b1, 1'b0, 4);
    run_step(2'd2, 2'd1, 2'd1, 2'd0, 1'b0, 4'b1101, 2'b00, 1'b1, 1'b0, 5);
    run_step(2'd1, 2'd2, 2'd0, 2'd1, 1'b0, 4'b0001, 2'b01, 1'b1, 1'b0, 6);
    run_step(2'd0, 2'd1, 2'd1, 2'd2, 1'b0, 4'b0010, 2'b10, 1'b1, 1'b0, 7);
    run_step(2'd1, 2'd2, 2'd0, 2'd1, 1'b0, 4'b0000, 2'b01, 1'b1, 1'b1, 8);

    // Pha Doc cua SMU: doc nguoc mem[5] ve mem[0].
    // Sau buoc 8: mem[5] = 0000, o_memory_done = 1 (da kiem tra o tren).
    @(negedge clk); i_valid = 1'b0; i_sof = 1'b0;
    @(posedge clk); #1; check_smu(4'b0010, 1'b0, 61);  // mem[4]
    @(posedge clk); #1; check_smu(4'b0001, 1'b0, 62);  // mem[3]
    @(posedge clk); #1; check_smu(4'b1101, 1'b0, 63);  // mem[2]
    @(posedge clk); #1; check_smu(4'b1000, 1'b0, 64);  // mem[1]
    @(posedge clk); #1; check_smu(4'b1111, 1'b0, 65);  // mem[0]
    // Het pha Doc: ve pha Ghi, dau ra ve 0
    @(posedge clk); #1; check_smu(4'b0000, 1'b0, 66);
    // Path Metric giu nguyen khi i_valid = 0: o_slt_node van la 01
    tests = tests + 1;
    if (o_slt_node !== 2'b01) begin
      errors = errors + 1;
      $display("LOI test 67: sau pha Doc, o_slt_node=%b (mong 01)", o_slt_node);
    end

    $display("So test: %0d; So loi: %0d", tests, errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
