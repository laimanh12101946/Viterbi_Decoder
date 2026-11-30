`timescale 1ns/1ps
// Testbench rieng cho branch_metric_unit.
// Test truc tiep, kiem tra tu dong, khong dung SVA.
// Chi dung tin hieu co trong spec va RTL:
// i_pair, o_bm00, o_bm01, o_bm10, o_bm11 (noi bo: r1, r0, x).
// Khoi khong co clk va khong co rstn: logic to hop.
module tb_branch_metric_unit;

  reg [1:0] i_pair = 2'd0;
  wire [1:0] o_bm00;
  wire [1:0] o_bm01;
  wire [1:0] o_bm10;
  wire [1:0] o_bm11;

  integer tests = 0;
  integer errors = 0;
  integer sum;

  branch_metric_unit dut (
    .i_pair(i_pair),
    .o_bm00(o_bm00),
    .o_bm01(o_bm01),
    .o_bm10(o_bm10),
    .o_bm11(o_bm11)
  );

  task automatic check_bm(input [1:0] pair, input [1:0] e00, input [1:0] e01,
                          input [1:0] e10, input [1:0] e11, input integer test_id);
    begin
      i_pair = pair;
      #10;
      tests = tests + 1;
      if (o_bm00 !== e00 || o_bm01 !== e01 || o_bm10 !== e10 || o_bm11 !== e11) begin
        errors = errors + 1;
        $display("LOI test %0d: i_pair=%b, bm00=%0d (mong %0d), bm01=%0d (mong %0d), bm10=%0d (mong %0d), bm11=%0d (mong %0d)",
                 test_id, pair, o_bm00, e00, o_bm01, e01, o_bm10, e10, o_bm11, e11);
      end
      // Tong 4 Branch Metric = 4; bm00 + bm11 = 2; bm01 + bm10 = 2
      tests = tests + 1;
      sum = o_bm00 + o_bm01 + o_bm10 + o_bm11;
      if (sum !== 4 || (o_bm00 + o_bm11) !== 2 || (o_bm01 + o_bm10) !== 2) begin
        errors = errors + 1;
        $display("LOI test %0d: i_pair=%b, tong BM=%0d (mong 4), bm00+bm11=%0d (mong 2), bm01+bm10=%0d (mong 2)",
                 test_id, pair, sum, o_bm00 + o_bm11, o_bm01 + o_bm10);
      end
    end
  endtask

  initial begin
    // Bang chan ly 3-6 cua spec: x = r1 ^ r0
    // i_pair = 00: 0, 1, 1, 2
    check_bm(2'b00, 2'd0, 2'd1, 2'd1, 2'd2, 1);
    // i_pair = 01: 1, 0, 2, 1
    check_bm(2'b01, 2'd1, 2'd0, 2'd2, 2'd1, 2);
    // i_pair = 10: 1, 2, 0, 1
    check_bm(2'b10, 2'd1, 2'd2, 2'd0, 2'd1, 3);
    // i_pair = 11: 2, 1, 1, 0
    check_bm(2'b11, 2'd2, 2'd1, 2'd1, 2'd0, 4);
    // Doi i_pair thi dau ra doi ngay, khong cho clk (kiem tra sau 1 ns)
    i_pair = 2'b00;
    #1;
    tests = tests + 1;
    if (o_bm00 !== 2'd0 || o_bm01 !== 2'd1 || o_bm10 !== 2'd1 || o_bm11 !== 2'd2) begin
      errors = errors + 1;
      $display("LOI test 5: i_pair doi sang 00, dau ra khong doi ngay");
    end

    $display("So test: %0d; So loi: %0d", tests, errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
