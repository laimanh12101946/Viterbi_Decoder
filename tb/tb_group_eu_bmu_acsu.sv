`timescale 1ns/1ps
// Testbench nhom chuc nang: extractor_unit + branch_metric_unit
//   + add_compare_select_unit.
// Test truc tiep, kiem tra tu dong, khong dung SVA.
// Chi dung tin hieu co trong spec va RTL:
//   EU: clk, rstn, viterbi_enable, input_data, o_pair, o_valid, o_sof
//   BMU: i_pair, o_bm00, o_bm01, o_bm10, o_bm11
//   ACSU: clk, i_valid, i_sof, i_bm00, i_bm01, i_bm10, i_bm11,
//         o_dec_00, o_dec_01, o_dec_10, o_dec_11, o_valid, o_sof, o_slt_node
// Noi: o_pair cua EU -> i_pair cua BMU; o_bm* cua BMU -> i_bm* cua ACSU;
//      o_valid/o_sof cua EU -> i_valid/i_sof cua ACSU.
// Chu ky: 10 ns. Dau vao doi o canh xuong.
// LUU Y ve dinh thoi: o_dec cua buoc s duoc kiem tra sau canh len bat dau
// buoc s (o_pair, Branch Metric cua buoc s vua xuat hien); o_slt_node cua
// buoc s duoc kiem tra sau canh len ket thuc buoc s, cung la canh len bat
// dau buoc s+1, vi o_slt_node phan anh Path Metric sau khi cap nhat.
// Khung 1: input_data = 16'hF3E2, cap 11, 11, 00, 11, 11, 10, 00, 10.
//   buoc:  dec | o_slt_node sau buoc
//   1:     0000 | X (khong kiem tra, pm01/pm11 chua xac dinh)
//   2:     0000 | 01
//   3:     1111 | 10
//   4:     1000 | 00
//   5:     1101 | 00
//   6:     0001 | 01
//   7:     0010 | 10
//   8:     0000 | 01
// Khung 2: input_data = 16'h0000, cap 00 x 8, Branch Metric = 0, 1, 1, 2.
//   dec = 0000 o moi buoc, o_slt_node = 00 sau moi buoc (Path Metric
//   ve [0, 3, 2, 3]); kiem tra khoi tao lai khung bang i_sof.
module tb_group_eu_bmu_acsu;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg viterbi_enable = 1'b0;
  reg [15:0] input_data = 16'd0;
  wire [1:0] eu_pair;
  wire eu_valid;
  wire eu_sof;
  wire [1:0] bm00;
  wire [1:0] bm01;
  wire [1:0] bm10;
  wire [1:0] bm11;
  wire o_dec_00;
  wire o_dec_01;
  wire o_dec_10;
  wire o_dec_11;
  wire acsu_valid;
  wire acsu_sof;
  wire [1:0] o_slt_node;

  integer tests = 0;
  integer errors = 0;
  integer s;
  reg [1:0] exp_pair [0:7];
  reg [1:0] exp_bm00 [0:7];
  reg [1:0] exp_bm01 [0:7];
  reg [1:0] exp_bm10 [0:7];
  reg [1:0] exp_bm11 [0:7];
  reg [3:0] exp_dec [0:7];
  reg [1:0] exp_slt [0:7];

  extractor_unit eu (
    .clk(clk), .rstn(rstn), .viterbi_enable(viterbi_enable),
    .input_data(input_data), .o_pair(eu_pair),
    .o_valid(eu_valid), .o_sof(eu_sof)
  );

  branch_metric_unit bmu (
    .i_pair(eu_pair),
    .o_bm00(bm00), .o_bm01(bm01), .o_bm10(bm10), .o_bm11(bm11)
  );

  add_compare_select_unit acsu (
    .clk(clk), .i_valid(eu_valid), .i_sof(eu_sof),
    .i_bm00(bm00), .i_bm01(bm01), .i_bm10(bm10), .i_bm11(bm11),
    .o_dec_00(o_dec_00), .o_dec_01(o_dec_01),
    .o_dec_10(o_dec_10), .o_dec_11(o_dec_11),
    .o_valid(acsu_valid), .o_sof(acsu_sof), .o_slt_node(o_slt_node)
  );

  always #5 clk = ~clk;

  // Kiem tra dau ra cua buoc hien tai sau canh len: cap, Branch Metric,
  // quyet dinh, o_valid/o_sof. exp_sof = 1 chi o buoc 1.
  task automatic check_front(input integer step, input integer test_id);
    begin
      tests = tests + 1;
      if (eu_pair !== exp_pair[step] || bm00 !== exp_bm00[step] ||
          bm01 !== exp_bm01[step] || bm10 !== exp_bm10[step] ||
          bm11 !== exp_bm11[step] ||
          {o_dec_00, o_dec_01, o_dec_10, o_dec_11} !== exp_dec[step] ||
          eu_valid !== 1'b1 || eu_sof !== (step == 0) ||
          acsu_valid !== 1'b1 || acsu_sof !== (step == 0)) begin
        errors = errors + 1;
        $display("LOI test %0d (buoc %0d): pair=%b (mong %b), bm=%0d %0d %0d %0d (mong %0d %0d %0d %0d), dec=%b%b%b%b (mong %b), eu_valid=%b eu_sof=%b acsu_valid=%b acsu_sof=%b",
                 test_id, step + 1, eu_pair, exp_pair[step],
                 bm00, bm01, bm10, bm11,
                 exp_bm00[step], exp_bm01[step], exp_bm10[step], exp_bm11[step],
                 o_dec_00, o_dec_01, o_dec_10, o_dec_11, exp_dec[step],
                 eu_valid, eu_sof, acsu_valid, acsu_sof);
      end
    end
  endtask

  task automatic check_slt(input integer step, input integer test_id);
    begin
      tests = tests + 1;
      if (o_slt_node !== exp_slt[step]) begin
        errors = errors + 1;
        $display("LOI test %0d (slt sau buoc %0d): o_slt_node=%b (mong %b)",
                 test_id, step + 1, o_slt_node, exp_slt[step]);
      end
    end
  endtask

  // Chay 1 khung day du: chap nhan o T0, 8 buoc T1-T8, roi kiem tra
  // o_slt_node cua buoc 8 va o_valid = 0 o pha DRAIN.
  // check_slt0 = 0 o khung 1 vi Path Metric truoc khung 1 la X,
  // nen o_slt_node sau buoc 1 la X; o khung 2 Path Metric da biet.
  task automatic run_frame(input [15:0] frame_value, input integer base_id,
                           input check_slt0);
    begin
      @(negedge clk); input_data = frame_value; viterbi_enable = 1'b1;
      @(posedge clk); #1; check_front(0, base_id + 0);
      @(negedge clk); viterbi_enable = 1'b0;
      for (s = 1; s < 8; s = s + 1) begin
        @(posedge clk); #1;
        if (s != 1 || check_slt0) check_slt(s - 1, base_id + 10 + s);
        check_front(s, base_id + 20 + s);
      end
      // Canh len ket thuc buoc 8: EU sang pha DRAIN, o_valid = 0
      @(posedge clk); #1;
      check_slt(7, base_id + 30);
      tests = tests + 1;
      if (eu_valid !== 1'b0 || eu_sof !== 1'b0 || acsu_valid !== 1'b0) begin
        errors = errors + 1;
        $display("LOI test %0d: pha DRAIN ma eu_valid=%b eu_sof=%b acsu_valid=%b",
                 base_id + 31, eu_valid, eu_sof, acsu_valid);
      end
      // 2 chu ky DRAIN nua: Path Metric giu nguyen, o_slt_node khong doi
      repeat (2) @(posedge clk);
      #1; check_slt(7, base_id + 32);
      // Cho het DRAIN: busy = 0, san sang nhan khung moi
      repeat (5) @(posedge clk);
    end
  endtask

  task automatic load_frame1;
    begin
      exp_pair[0] = 2'b11; exp_pair[1] = 2'b11; exp_pair[2] = 2'b00; exp_pair[3] = 2'b11;
      exp_pair[4] = 2'b11; exp_pair[5] = 2'b10; exp_pair[6] = 2'b00; exp_pair[7] = 2'b10;
      exp_bm00[0] = 2'd2; exp_bm00[1] = 2'd2; exp_bm00[2] = 2'd0; exp_bm00[3] = 2'd2;
      exp_bm00[4] = 2'd2; exp_bm00[5] = 2'd1; exp_bm00[6] = 2'd0; exp_bm00[7] = 2'd1;
      exp_bm01[0] = 2'd1; exp_bm01[1] = 2'd1; exp_bm01[2] = 2'd1; exp_bm01[3] = 2'd1;
      exp_bm01[4] = 2'd1; exp_bm01[5] = 2'd2; exp_bm01[6] = 2'd1; exp_bm01[7] = 2'd2;
      exp_bm10[0] = 2'd1; exp_bm10[1] = 2'd1; exp_bm10[2] = 2'd1; exp_bm10[3] = 2'd1;
      exp_bm10[4] = 2'd1; exp_bm10[5] = 2'd0; exp_bm10[6] = 2'd1; exp_bm10[7] = 2'd0;
      exp_bm11[0] = 2'd0; exp_bm11[1] = 2'd0; exp_bm11[2] = 2'd2; exp_bm11[3] = 2'd0;
      exp_bm11[4] = 2'd0; exp_bm11[5] = 2'd1; exp_bm11[6] = 2'd2; exp_bm11[7] = 2'd1;
      exp_dec[0] = 4'b0000; exp_dec[1] = 4'b0000; exp_dec[2] = 4'b1111; exp_dec[3] = 4'b1000;
      exp_dec[4] = 4'b1101; exp_dec[5] = 4'b0001; exp_dec[6] = 4'b0010; exp_dec[7] = 4'b0000;
      exp_slt[0] = 2'b00; exp_slt[1] = 2'b01; exp_slt[2] = 2'b10; exp_slt[3] = 2'b00;
      exp_slt[4] = 2'b00; exp_slt[5] = 2'b01; exp_slt[6] = 2'b10; exp_slt[7] = 2'b01;
    end
  endtask

  task automatic load_frame2;
    begin
      for (s = 0; s < 8; s = s + 1) begin
        exp_pair[s] = 2'b00;
        exp_bm00[s] = 2'd0; exp_bm01[s] = 2'd1; exp_bm10[s] = 2'd1; exp_bm11[s] = 2'd2;
        exp_dec[s] = 4'b0000; exp_slt[s] = 2'b00;
      end
    end
  endtask

  initial begin
    repeat (2) @(posedge clk);
    @(negedge clk); rstn = 1'b1;
    load_frame1;
    run_frame(16'hF3E2, 1, 1'b0);
    load_frame2;
    run_frame(16'h0000, 100, 1'b1);

    $display("So test: %0d; So loi: %0d", tests, errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
