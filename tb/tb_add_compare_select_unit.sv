`timescale 1ns/1ps
// Testbench rieng cho add_compare_select_unit.
// Test truc tiep, kiem tra tu dong, khong dung SVA.
// Chi dung tin hieu co trong spec va RTL:
// clk, i_valid, i_sof, i_bm00, i_bm01, i_bm10, i_bm11,
// o_dec_00, o_dec_01, o_dec_10, o_dec_11, o_valid, o_sof, o_slt_node
// (noi bo: pm00, pm01, pm10, pm11, i_sof_d, force_zero, a_eff,
//  delta1, delta2, t1, t2, cmp_00, cmp_10, cmp_01, cmp_11,
//  pm00_next, pm10_next, pm01_next, pm11_next,
//  winner_00_10, winner_01_11, min_pm_00_10, min_pm_01_11).
// Khoi khong co rstn; khoi tao khung bang force_zero o 2 buoc dau.
// Chuoi Branch Metric la cua khung F3E2 (cap 11, 11, 00, 11, 11, 10, 00, 10).
// Gia tri mong doi duoc tinh tu cong thuc CSA trong spec chuong 4 va
// khop voi mo hinh ref_decode cua testbench top:
//   buoc:  dec00 dec01 dec10 dec11 | pm00 pm01 pm10 pm11 sau buoc | o_slt_node
//   1:     0 0 0 0 | 2 X 0 X | X (khong kiem tra, pm01/pm11 chua xac dinh)
//   2:     0 0 0 0 | 4 1 2 1 | 01
//   3:     1 1 1 1 | 3 2 1 2 | 10
//   4:     1 0 0 0 | 2 2 3 2 | 00
//   5:     1 1 0 1 | 2 3 2 3 | 00
//   6:     0 0 0 1 | 3 2 3 3 | 01
//   7:     0 0 1 0 | 3 4 2 4 | 10
//   8:     0 0 0 0 | 4 2 4 4 | 01
//   them 2 buoc Branch Metric = 0 de kiem tra uu tien khi bang nhau:
//   9:     1 0 1 0 | 2 4 2 4 | 00
//   10:    0 0 0 0 | 2 2 2 2 | 00
// Dau vao doi o canh xuong; o_dec, o_valid, o_sof kiem tra truoc canh len
// (logic to hop), o_slt_node kiem tra sau canh len 1 ns (pm moi).
module tb_add_compare_select_unit;

  reg clk = 1'b0;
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
  wire o_valid;
  wire o_sof;
  wire [1:0] o_slt_node;

  integer tests = 0;
  integer errors = 0;

  add_compare_select_unit dut (
    .clk(clk),
    .i_valid(i_valid),
    .i_sof(i_sof),
    .i_bm00(i_bm00),
    .i_bm01(i_bm01),
    .i_bm10(i_bm10),
    .i_bm11(i_bm11),
    .o_dec_00(o_dec_00),
    .o_dec_01(o_dec_01),
    .o_dec_10(o_dec_10),
    .o_dec_11(o_dec_11),
    .o_valid(o_valid),
    .o_sof(o_sof),
    .o_slt_node(o_slt_node)
  );

  always #5 clk = ~clk;

  // 1 buoc: kiem tra o_dec truoc canh len, o_slt_node sau canh len.
  // check_slt = 0 o buoc 1 vi pm01/pm11 chua xac dinh (X).
  task automatic run_step(input [1:0] bm00, input [1:0] bm01,
                          input [1:0] bm10, input [1:0] bm11,
                          input sof, input [3:0] exp_dec,
                          input [1:0] exp_slt, input check_slt,
                          input integer test_id);
    begin
      @(negedge clk);
      i_valid = 1'b1; i_sof = sof;
      i_bm00 = bm00; i_bm01 = bm01; i_bm10 = bm10; i_bm11 = bm11;
      #1;
      tests = tests + 1;
      if ({o_dec_00, o_dec_01, o_dec_10, o_dec_11} !== exp_dec ||
          o_valid !== 1'b1 || o_sof !== sof) begin
        errors = errors + 1;
        $display("LOI test %0d (truoc canh len): dec=%b%b%b%b (mong %b), o_valid=%b, o_sof=%b (mong %b)",
                 test_id, o_dec_00, o_dec_01, o_dec_10, o_dec_11, exp_dec,
                 o_valid, o_sof, sof);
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
    end
  endtask

  initial begin
    // Buoc 1: i_sof = 1, cap 11 -> bm = 2, 1, 1, 0
    run_step(2'd2, 2'd1, 2'd1, 2'd0, 1'b1, 4'b0000, 2'b00, 1'b0, 1);
    // Buoc 2: cap 11 -> bm = 2, 1, 1, 0
    run_step(2'd2, 2'd1, 2'd1, 2'd0, 1'b0, 4'b0000, 2'b01, 1'b1, 2);
    // Buoc 3: cap 00 -> bm = 0, 1, 1, 2
    run_step(2'd0, 2'd1, 2'd1, 2'd2, 1'b0, 4'b1111, 2'b10, 1'b1, 3);
    // Buoc 4: cap 11 -> bm = 2, 1, 1, 0
    run_step(2'd2, 2'd1, 2'd1, 2'd0, 1'b0, 4'b1000, 2'b00, 1'b1, 4);
    // Buoc 5: cap 11 -> bm = 2, 1, 1, 0
    run_step(2'd2, 2'd1, 2'd1, 2'd0, 1'b0, 4'b1101, 2'b00, 1'b1, 5);
    // Buoc 6: cap 10 -> bm = 1, 2, 0, 1
    run_step(2'd1, 2'd2, 2'd0, 2'd1, 1'b0, 4'b0001, 2'b01, 1'b1, 6);
    // Buoc 7: cap 00 -> bm = 0, 1, 1, 2
    run_step(2'd0, 2'd1, 2'd1, 2'd2, 1'b0, 4'b0010, 2'b10, 1'b1, 7);
    // Buoc 8: cap 10 -> bm = 1, 2, 0, 1
    run_step(2'd1, 2'd2, 2'd0, 2'd1, 1'b0, 4'b0000, 2'b01, 1'b1, 8);
    // Buoc 9: Branch Metric = 0, 0, 0, 0
    run_step(2'd0, 2'd0, 2'd0, 2'd0, 1'b0, 4'b1010, 2'b00, 1'b1, 9);
    // Buoc 10: Branch Metric = 0, 0, 0, 0; 4 Path Metric bang nhau = 2
    run_step(2'd0, 2'd0, 2'd0, 2'd0, 1'b0, 4'b0000, 2'b00, 1'b1, 10);

    // i_valid = 0 thi pm00, pm01, pm10, pm11 va i_sof_d giu nguyen
    @(negedge clk);
    i_valid = 1'b0; i_sof = 1'b0;
    i_bm00 = 2'd2; i_bm01 = 2'd2; i_bm10 = 2'd2; i_bm11 = 2'd2;
    #1;
    tests = tests + 1;
    if (o_valid !== 1'b0 || o_sof !== 1'b0) begin
      errors = errors + 1;
      $display("LOI test 11: i_valid=0 ma o_valid=%b, o_sof=%b", o_valid, o_sof);
    end
    @(posedge clk); #1;
    tests = tests + 1;
    if (o_slt_node !== 2'b00) begin
      errors = errors + 1;
      $display("LOI test 11: i_valid=0 ma o_slt_node doi thanh %b (mong 00)", o_slt_node);
    end

    $display("So test: %0d; So loi: %0d", tests, errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
