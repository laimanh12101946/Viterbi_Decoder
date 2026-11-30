`timescale 1ns/1ps
// Testbench nhom chuc nang: survivor_memory_unit + traceback_unit.
// Test truc tiep, kiem tra tu dong, khong dung SVA.
// Chi dung tin hieu co trong spec va RTL:
//   SMU: clk, rstn, i_valid, i_sof, i_dec_00, i_dec_01, i_dec_10, i_dec_11,
//        o_bck_dec_00, o_bck_dec_01, o_bck_dec_10, o_bck_dec_11, o_memory_done
//   TBU: clk, rstn, i_memory_done, i_slt_node,
//        i_bck_dec_00, i_bck_dec_01, i_bck_dec_10, i_bck_dec_11,
//        output_data, output_done
// Noi: o_bck_dec* cua SMU -> i_bck_dec* cua TBU;
//      o_memory_done cua SMU -> i_memory_done cua TBU.
// Khung 1: quyet dinh cua khung F3E2 (buoc 3-8: D = 1111, 1000, 1101,
// 0001, 0010, 0000), i_slt_node = 01, output_data = 8'hCA.
// LUU Y: danh sach mem[0..5] trong spec chuong 6 (1111, 0001, 1101, 1000,
// 0100, 0000) sai 3 cot; gia tri dung o tren tinh tu cong thuc CSA.
// Khung 2: quyet dinh = 0000 o moi buoc, i_slt_node = 00,
// output_data = 8'h00.
// Dinh thoi: sau canh len ket thuc buoc 8 cua SMU, o_memory_done = 1,
// o_bck = mem[5]; TBU bat dau o canh len tiep theo (het chu ky R0).
// output_data sau moi canh len truy vet:
//   khung 1: 40, A0, 50, A8, 54, 2A, 95, CA (done = 1 o buoc cuoi)
//   khung 2: 40, 20, 10, 08, 04, 02, 01, 00 (done = 1 o buoc cuoi)
// Chu ky: 10 ns. Dau vao doi o canh xuong, kiem tra sau canh len 1 ns.
module tb_group_smu_tbu;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg i_valid = 1'b0;
  reg i_sof = 1'b0;
  reg i_dec_00 = 1'b0;
  reg i_dec_01 = 1'b0;
  reg i_dec_10 = 1'b0;
  reg i_dec_11 = 1'b0;
  reg [1:0] i_slt_node = 2'd0;
  wire o_bck_dec_00;
  wire o_bck_dec_01;
  wire o_bck_dec_10;
  wire o_bck_dec_11;
  wire o_memory_done;
  wire [7:0] output_data;
  wire output_done;

  integer tests = 0;
  integer errors = 0;

  survivor_memory_unit smu (
    .clk(clk), .rstn(rstn), .i_valid(i_valid), .i_sof(i_sof),
    .i_dec_00(i_dec_00), .i_dec_01(i_dec_01),
    .i_dec_10(i_dec_10), .i_dec_11(i_dec_11),
    .o_bck_dec_00(o_bck_dec_00), .o_bck_dec_01(o_bck_dec_01),
    .o_bck_dec_10(o_bck_dec_10), .o_bck_dec_11(o_bck_dec_11),
    .o_memory_done(o_memory_done)
  );

  traceback_unit tbu (
    .clk(clk), .rstn(rstn), .i_memory_done(o_memory_done),
    .i_slt_node(i_slt_node),
    .i_bck_dec_00(o_bck_dec_00), .i_bck_dec_01(o_bck_dec_01),
    .i_bck_dec_10(o_bck_dec_10), .i_bck_dec_11(o_bck_dec_11),
    .output_data(output_data), .output_done(output_done)
  );

  always #5 clk = ~clk;

  task automatic check_both(input [3:0] exp_bck, input exp_done,
                            input [7:0] exp_data, input exp_out_done,
                            input integer test_id);
    begin
      tests = tests + 1;
      if ({o_bck_dec_00, o_bck_dec_01, o_bck_dec_10, o_bck_dec_11} !== exp_bck ||
          o_memory_done !== exp_done ||
          output_data !== exp_data || output_done !== exp_out_done) begin
        errors = errors + 1;
        $display("LOI test %0d: o_bck=%b%b%b%b (mong %b), o_memory_done=%b (mong %b), output_data=%h (mong %h), output_done=%b (mong %b)",
                 test_id, o_bck_dec_00, o_bck_dec_01, o_bck_dec_10, o_bck_dec_11,
                 exp_bck, o_memory_done, exp_done,
                 output_data, exp_data, output_done, exp_out_done);
      end
    end
  endtask

  // 1 buoc ghi vao SMU: dat i_dec o canh xuong, cho canh len.
  task automatic wr_step(input [3:0] d, input sof, input integer test_id);
    begin
      @(negedge clk);
      i_valid = 1'b1; i_sof = sof;
      i_dec_00 = d[3]; i_dec_01 = d[2]; i_dec_10 = d[1]; i_dec_11 = d[0];
      @(posedge clk); #1;
      tests = tests + 1;
      if (o_memory_done !== 1'b0) begin
        errors = errors + 1;
        $display("LOI test %0d (ghi): o_memory_done=%b (mong 0)", test_id, o_memory_done);
      end
    end
  endtask

  // Sau buoc 8: o_memory_done = 1, o_bck = mem[5]; output_data cua TBU
  // van giu gia tri khung truoc vi TBU chi chay sau o_memory_done = 1,
  // nen chi kiem tra phia SMU o day.
  task automatic check_smu_only(input [3:0] exp_bck, input exp_done,
                                input integer test_id);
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

  // Ghi 1 khung day du (buoc 1-8) vao SMU, voi D cho buoc 3-8.
  // Sau buoc 8: o_memory_done = 1, o_bck = mem[5], TBU chua bat dau.
  task automatic write_frame(input [3:0] d3, input [3:0] d4, input [3:0] d5,
                             input [3:0] d6, input [3:0] d7, input [3:0] d8,
                             input integer base_id);
    begin
      wr_step(4'b0000, 1'b1, base_id + 1);  // buoc 1
      wr_step(4'b0000, 1'b0, base_id + 2);  // buoc 2
      wr_step(d3, 1'b0, base_id + 3);       // buoc 3 -> mem[0]
      wr_step(d4, 1'b0, base_id + 4);       // buoc 4 -> mem[1]
      wr_step(d5, 1'b0, base_id + 5);       // buoc 5 -> mem[2]
      wr_step(d6, 1'b0, base_id + 6);       // buoc 6 -> mem[3]
      wr_step(d7, 1'b0, base_id + 7);       // buoc 7 -> mem[4]
      @(negedge clk);
      i_valid = 1'b1; i_sof = 1'b0;
      i_dec_00 = d8[3]; i_dec_01 = d8[2]; i_dec_10 = d8[1]; i_dec_11 = d8[0];
      @(posedge clk); #1;
      check_smu_only(d8, 1'b1, base_id + 8);  // buoc 8 -> mem[5]
      @(negedge clk); i_valid = 1'b0; i_sof = 1'b0;
    end
  endtask

  // Truy vet 8 buoc sau khi SMU phat o_memory_done.
  // exp_out[0..7] la output_data sau moi canh len; chi buoc cuoi done = 1.
  // exp_bck[0..7] la o_bck cua SMU sau moi canh len.
  task automatic trace_frame(input [7:0] o0, input [7:0] o1, input [7:0] o2,
                             input [7:0] o3, input [7:0] o4, input [7:0] o5,
                             input [7:0] o6, input [7:0] o7,
                             input [3:0] b0, input [3:0] b1, input [3:0] b2,
                             input [3:0] b3, input [3:0] b4,
                             input integer base_id);
    begin
      @(posedge clk); #1; check_both(b0, 1'b0, o0, 1'b0, base_id + 0);
      @(posedge clk); #1; check_both(b1, 1'b0, o1, 1'b0, base_id + 1);
      @(posedge clk); #1; check_both(b2, 1'b0, o2, 1'b0, base_id + 2);
      @(posedge clk); #1; check_both(b3, 1'b0, o3, 1'b0, base_id + 3);
      @(posedge clk); #1; check_both(b4, 1'b0, o4, 1'b0, base_id + 4);
      @(posedge clk); #1; check_both(4'b0000, 1'b0, o5, 1'b0, base_id + 5);
      @(posedge clk); #1; check_both(4'b0000, 1'b0, o6, 1'b0, base_id + 6);
      @(posedge clk); #1; check_both(4'b0000, 1'b0, o7, 1'b1, base_id + 7);
      // Chu ky sau: output_done ve 0, output_data giu nguyen
      @(posedge clk); #1; check_both(4'b0000, 1'b0, o7, 1'b0, base_id + 8);
    end
  endtask

  initial begin
    repeat (2) @(posedge clk);
    @(negedge clk); rstn = 1'b1;

    // Khung 1: F3E2, i_slt_node = 01
    @(negedge clk); i_slt_node = 2'b01;
    write_frame(4'b1111, 4'b1000, 4'b1101, 4'b0001, 4'b0010, 4'b0000, 1);
    // Sau buoc 8: o_bck = mem[5] = 0000, TBU bat dau o canh len tiep theo.
    // o_bck sau moi canh len: mem[4], mem[3], mem[2], mem[1], mem[0], 0, 0, 0
    trace_frame(8'h40, 8'hA0, 8'h50, 8'hA8, 8'h54, 8'h2A, 8'h95, 8'hCA,
                4'b0010, 4'b0001, 4'b1101, 4'b1000, 4'b1111, 20);

    // Khung 2: quyet dinh = 0000, i_slt_node = 00, output = 00
    @(negedge clk); i_slt_node = 2'b00;
    write_frame(4'b0000, 4'b0000, 4'b0000, 4'b0000, 4'b0000, 4'b0000, 40);
    trace_frame(8'h40, 8'h20, 8'h10, 8'h08, 8'h04, 8'h02, 8'h01, 8'h00,
                4'b0000, 4'b0000, 4'b0000, 4'b0000, 4'b0000, 60);

    $display("So test: %0d; So loi: %0d", tests, errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
