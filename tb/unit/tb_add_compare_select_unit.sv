`timescale 1ns/1ps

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

    // Buoc 11: tao trang thai pm01 > pm11 de bao phu 3 cho thieu:
    // - 2 nhanh false cua winner_01_11 / min_pm_01_11 (can pm01 > pm11).
    // - ve t2 trong cmp_01 = delta2 > t2 (can cung delta2 = 0 nhung t2 = -2
    //   cho cmp_01 = 1, doi lap voi cac buoc truoc t2 = 0 cho cmp_01 = 0).
    // Dung cap 01 (bm = 1, 0, 2, 1) voi i_sof = 1: pm01_next = pm10 + bm10 = 4,
    // pm11_next = pm10 + bm01 = 2, nen sau canh len pm = (1, 4, 1, 2).
    run_step(2'd1, 2'd0, 2'd2, 2'd1, 1'b1, 4'b0000, 2'b00, 1'b1, 12);

    // Buoc 12: bao phu nhanh false con lai cua winner_01_11 (dong 77).
    // Sau buoc 11 pm = (1, 4, 1, 2), i_sof_d = 1. Dung cap 01 (bm = 1, 0, 2, 1)
    // voi i_sof = 0: dec = 0000 do force_zero = 1, pm sau canh len = (2, 3, 2, 1),
    // min_pm_00_10 = 2 > min_pm_01_11 = 1 nen o_slt_node chon winner_01_11,
    // ma pm01 = 3 > pm11 = 1 nen nhanh false (2'b11) duoc chay.
    run_step(2'd1, 2'd0, 2'd2, 2'd1, 1'b0, 4'b0000, 2'b11, 1'b1, 13);

    $display("So test: %0d; So loi: %0d", tests, errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
