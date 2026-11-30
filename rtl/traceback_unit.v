module traceback_unit (
    input wire clk,
    input wire rstn,

    input wire i_memory_done,
    input wire [1:0] i_slt_node,

    input wire i_bck_dec_00,
    input wire i_bck_dec_01,
    input wire i_bck_dec_10,
    input wire i_bck_dec_11,

    output wire [7:0] output_data,
    output reg output_done
);

    reg [8:0] sh; // lưu các bit thông tin đã khôi phục + bit Sentinel
    reg [1:0] cur; // trạng thái hiện tại để truy vết
    reg run; // cờ báo tbu đang truy vết


    // Chọn trạng thái hiện tại để truy vết
    wire [1:0] target = i_memory_done ? i_slt_node : cur;


    // Chọn bit quyết định sống sot của trạng thái hiện tại target
    // (dung chi so thay cho case: target chi co 4 gia tri 00-11 nen case thua
    //  nhanh All-False khong bao gio xay ra; anh xa giong het case cu)
    wire [3:0] bck_word = {i_bck_dec_11, i_bck_dec_10, i_bck_dec_01, i_bck_dec_00};
    wire d = bck_word[target];


    wire bit_in = target[1]; // bit thông tin khôi phục
    wire [1:0] next_node = {target[0], d}; // trạng thái liền trước

    always @(posedge clk) begin
        if (i_memory_done | run) begin
            cur <= next_node;
        end
    end

    // Control logic 
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            sh <= 9'b0;
            run <= 1'b0;
            output_done <= 1'b0;
        end
        else begin
            output_done <= 1'b0;

            if (i_memory_done) begin
                sh <= {bit_in, 1'b1, 7'b0};
                run <= 1'b1;
                output_done <= 1'b0;
            end
            else if (run) begin
                sh <= {bit_in, sh[8:1]};

                if (sh[1] == 1'b1) begin
                    run <= 1'b0;
                    output_done <= 1'b1;
                end
                else begin
                    run <= 1'b1;
                end
            end
        end
    end


    assign output_data = sh[8:1];

endmodule