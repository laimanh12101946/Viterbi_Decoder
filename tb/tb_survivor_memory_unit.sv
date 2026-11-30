`timescale 1ns/1ps
// Testbench rieng cho survivor_memory_unit.
// Test truc tiep, kiem tra tu dong, khong dung SVA.
// Chi dung tin hieu co trong spec va RTL:
// clk, rstn, i_valid, i_sof, i_dec_00, i_dec_01, i_dec_10, i_dec_11,
// o_bck_dec_00, o_bck_dec_01, o_bck_dec_10, o_bck_dec_11, o_memory_done
// (noi bo: k, read_mode, mem[0..5], D, wr_enable, rd_en, rd_data).
// D = {i_dec_00, i_dec_01, i_dec_10, i_dec_11} theo spec muc IV / bang 5-5.
// Chu ky: 10 ns. Dau vao doi o canh xuong, kiem tra sau canh len 1 ns.
module tb_survivor_memory_unit;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg i_valid = 1'b0;
  reg i_sof = 1'b0;
  reg i_dec_00 = 1'b0;
  reg i_dec_01 = 1'b0;
  reg i_dec_10 = 1'b0;
  reg i_dec_11 = 1'b0;
  wire o_bck_dec_00;
  wire o_bck_dec_01;
  wire o_bck_dec_10;
  wire o_bck_dec_11;
  wire o_memory_done;

  integer tests = 0;
  integer errors = 0;

  survivor_memory_unit dut (
    .clk(clk),
    .rstn(rstn),
    .i_valid(i_valid),
    .i_sof(i_sof),
    .i_dec_00(i_dec_00),
    .i_dec_01(i_dec_01),
    .i_dec_10(i_dec_10),
    .i_dec_11(i_dec_11),
    .o_bck_dec_00(o_bck_dec_00),
    .o_bck_dec_01(o_bck_dec_01),
    .o_bck_dec_10(o_bck_dec_10),
    .o_bck_dec_11(o_bck_dec_11),
    .o_memory_done(o_memory_done)
  );

  always #5 clk = ~clk;

  task automatic check_out(input [3:0] exp_bck, input exp_done, input integer test_id);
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

  // 1 buoc ghi: dat i_dec o canh xuong, cho canh len, kiem tra o_memory_done.
  task automatic wr_step(input [3:0] d, input sof, input exp_done, input integer test_id);
    begin
      @(negedge clk);
      i_valid = 1'b1; i_sof = sof;
      i_dec_00 = d[3]; i_dec_01 = d[2]; i_dec_10 = d[1]; i_dec_11 = d[0];
      @(posedge clk); #1;
      check_out(4'b0000, exp_done, test_id);
    end
  endtask

  initial begin
    // 1. Reset: rstn = 0
    repeat (2) @(posedge clk);
    #1; check_out(4'b0000, 1'b0, 1);
    @(negedge clk); rstn = 1'b1;

    // 2. Buoc 1: i_sof = 1, khong ghi
    wr_step(4'b0000, 1'b1, 1'b0, 2);

    // 3. i_valid = 0 giua pha Ghi: k giu nguyen, khong ghi, khong done
    @(negedge clk); i_valid = 1'b0; i_sof = 1'b0;
    i_dec_00 = 1'b1; i_dec_01 = 1'b1; i_dec_10 = 1'b1; i_dec_11 = 1'b1;
    @(posedge clk); #1; check_out(4'b0000, 1'b0, 3);

    // 4. Buoc 2: k = 1, khong ghi
    wr_step(4'b0000, 1'b0, 1'b0, 4);
    // 5. Buoc 3-8: ghi D vao mem[0..5]; buoc 8 thi o_memory_done = 1
    wr_step(4'b1010, 1'b0, 1'b0, 5);   // mem[0] = 1010
    wr_step(4'b0110, 1'b0, 1'b0, 6);   // mem[1] = 0110
    wr_step(4'b1100, 1'b0, 1'b0, 7);   // mem[2] = 1100
    wr_step(4'b0011, 1'b0, 1'b0, 8);   // mem[3] = 0011
    wr_step(4'b0101, 1'b0, 1'b0, 9);   // mem[4] = 0101
    // Buoc 8: sau canh len, o_memory_done = 1 va doc ra mem[5] = 1110
    @(negedge clk);
    i_valid = 1'b1; i_sof = 1'b0;
    i_dec_00 = 1'b1; i_dec_01 = 1'b1; i_dec_10 = 1'b1; i_dec_11 = 1'b0;
    @(posedge clk); #1; check_out(4'b1110, 1'b1, 10);

    // 6. Pha Doc: k = 1..5 doc mem[4]..mem[0]; o_memory_done = 0
    @(negedge clk); i_valid = 1'b0;
    @(posedge clk); #1; check_out(4'b0101, 1'b0, 11);  // mem[4]
    @(posedge clk); #1; check_out(4'b0011, 1'b0, 12);  // mem[3]
    @(posedge clk); #1; check_out(4'b1100, 1'b0, 13);  // mem[2]
    @(posedge clk); #1; check_out(4'b0110, 1'b0, 14);  // mem[1]
    @(posedge clk); #1; check_out(4'b1010, 1'b0, 15);  // mem[0]
    // 7. Het pha Doc: k = 5 thi ve pha Ghi, dau ra ve 0
    @(posedge clk); #1; check_out(4'b0000, 1'b0, 16);

    // 8. i_sof giua khung: bat dau khung moi, khong phat o_memory_done
    wr_step(4'b0000, 1'b1, 1'b0, 17);  // buoc 1 khung moi
    wr_step(4'b0000, 1'b0, 1'b0, 18);  // buoc 2
    wr_step(4'b1111, 1'b0, 1'b0, 19);  // buoc 3, mem[0] = 1111
    wr_step(4'b0000, 1'b0, 1'b0, 20);  // buoc 4, mem[1] = 0000
    // i_sof giua khung (dang o buoc 5): k <= 1, khong done
    wr_step(4'b0000, 1'b1, 1'b0, 21);
    // Hoan thanh khung moi: buoc 2, buoc 3-8
    wr_step(4'b0000, 1'b0, 1'b0, 22);  // buoc 2
    wr_step(4'b0001, 1'b0, 1'b0, 23);  // buoc 3, mem[0] = 0001
    wr_step(4'b0010, 1'b0, 1'b0, 24);  // buoc 4, mem[1] = 0010
    wr_step(4'b0100, 1'b0, 1'b0, 25);  // buoc 5, mem[2] = 0100
    wr_step(4'b1000, 1'b0, 1'b0, 26);  // buoc 6, mem[3] = 1000
    wr_step(4'b1111, 1'b0, 1'b0, 27);  // buoc 7, mem[4] = 1111
    @(negedge clk);
    i_valid = 1'b1; i_sof = 1'b0;
    i_dec_00 = 1'b0; i_dec_01 = 1'b0; i_dec_10 = 1'b0; i_dec_11 = 1'b0;
    @(posedge clk); #1; check_out(4'b0000, 1'b1, 28);  // buoc 8, mem[5] = 0000
    // Doc lai 2 cot dau cua khung moi: mem[5] = 0000, mem[4] = 1111
    @(negedge clk); i_valid = 1'b0;
    @(posedge clk); #1; check_out(4'b1111, 1'b0, 29);  // mem[4]

    $display("So test: %0d; So loi: %0d", tests, errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
