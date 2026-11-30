`timescale 1ns/1ps

module tb_extractor_unit;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg viterbi_enable = 1'b0;
  reg [15:0] input_data = 16'd0;
  wire [1:0] o_pair;
  wire o_valid;
  wire o_sof;

  integer tests = 0;
  integer errors = 0;
  integer i;
  reg [1:0] exp1 [0:7];
  reg [1:0] exp2 [0:7];

  extractor_unit dut (
    .clk(clk),
    .rstn(rstn),
    .viterbi_enable(viterbi_enable),
    .input_data(input_data),
    .o_pair(o_pair),
    .o_valid(o_valid),
    .o_sof(o_sof)
  );

  always #5 clk = ~clk;

  task automatic check_out(input [1:0] exp_pair, input exp_valid,
                           input exp_sof, input integer test_id);
    begin
      tests = tests + 1;
      if (o_pair !== exp_pair || o_valid !== exp_valid || o_sof !== exp_sof) begin
        errors = errors + 1;
        $display("LOI test %0d: o_pair=%b (mong %b), o_valid=%b (mong %b), o_sof=%b (mong %b)",
                 test_id, o_pair, exp_pair, o_valid, exp_valid, o_sof, exp_sof);
      end
    end
  endtask

  initial begin
    // 8 cap cua 16'hF3E2: 11, 11, 00, 11, 11, 10, 00, 10
    exp1[0] = 2'b11; exp1[1] = 2'b11; exp1[2] = 2'b00; exp1[3] = 2'b11;
    exp1[4] = 2'b11; exp1[5] = 2'b10; exp1[6] = 2'b00; exp1[7] = 2'b10;
    // 8 cap cua 16'h1234: 00, 01, 00, 10, 00, 11, 01, 00
    exp2[0] = 2'b00; exp2[1] = 2'b01; exp2[2] = 2'b00; exp2[3] = 2'b10;
    exp2[4] = 2'b00; exp2[5] = 2'b11; exp2[6] = 2'b01; exp2[7] = 2'b00;

    // 1. Reset: rstn = 0
    repeat (2) @(posedge clk);
    #1; check_out(2'b00, 1'b0, 1'b0, 1);

    // 2. Khong chap nhan khi rstn = 0: enable = 1 trong luc reset
    @(negedge clk); viterbi_enable = 1'b1; input_data = 16'hF3E2;
    @(posedge clk); #1; check_out(2'b00, 1'b0, 1'b0, 2);
    @(negedge clk); viterbi_enable = 1'b0;

    // 3. Chap nhan khung F3E2 o T0
    @(negedge clk); rstn = 1'b1; input_data = 16'hF3E2; viterbi_enable = 1'b1;
    @(posedge clk); #1; check_out(exp1[0], 1'b1, 1'b1, 3);
    // 4. input_data doi sau khi chap nhan: frame khong doi
    @(negedge clk); viterbi_enable = 1'b0; input_data = 16'h0000;
    for (i = 1; i < 8; i = i + 1) begin
      @(posedge clk); #1; check_out(exp1[i], 1'b1, 1'b0, 10 + i);
      if (i == 2) begin
        // 5. Khong chap nhan khi busy = 1: enable = 1 o count = 2
        @(negedge clk); viterbi_enable = 1'b1; input_data = 16'hFFFF;
      end else if (i == 3) begin
        @(negedge clk); viterbi_enable = 1'b0; input_data = 16'h0000;
      end
    end

    // 6. Pha DRAIN: count = 8..12, o_valid = 0, o_sof = 0, o_pair = 00
    for (i = 8; i < 13; i = i + 1) begin
      @(posedge clk); #1; check_out(2'b00, 1'b0, 1'b0, 20 + i);
    end
    // 7. Het DRAIN: busy = 0 o T14, san sang nhan khung moi
    @(posedge clk); #1; check_out(2'b00, 1'b0, 1'b0, 30);

    // 8. Chap nhan khung moi 16'h1234 o T14
    @(negedge clk); input_data = 16'h1234; viterbi_enable = 1'b1;
    @(posedge clk); #1; check_out(exp2[0], 1'b1, 1'b1, 31);
    @(negedge clk); viterbi_enable = 1'b0;
    for (i = 1; i < 8; i = i + 1) begin
      @(posedge clk); #1; check_out(exp2[i], 1'b1, 1'b0, 40 + i);
    end
    for (i = 8; i < 13; i = i + 1) begin
      @(posedge clk); #1; check_out(2'b00, 1'b0, 1'b0, 50 + i);
    end
    @(posedge clk); #1; check_out(2'b00, 1'b0, 1'b0, 60);

    // 9. Reset giua khung: dang busy thi rstn = 0
    @(negedge clk); input_data = 16'hF3E2; viterbi_enable = 1'b1;
    @(posedge clk); #1; check_out(exp1[0], 1'b1, 1'b1, 61);
    @(negedge clk); viterbi_enable = 1'b0; rstn = 1'b0;
    @(posedge clk); #1; check_out(2'b00, 1'b0, 1'b0, 62);
    @(negedge clk); rstn = 1'b1;

    // 10. Chu ky ranh sau khi nha reset: rstn = 1, enable = 0, busy = 0, count = 0.
    // Bao phu nhanh roi (fall-through) cua khoi dieu khien va dieu kien busy = 0
    // trong (busy && count < 12) - 2 cho thieu cuoi cung cua coverage EU.
    @(posedge clk); #1; check_out(2'b00, 1'b0, 1'b0, 63);

    $display("So test: %0d; So loi: %0d", tests, errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
