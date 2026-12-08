`timescale 1ns/1ps
module systolic_array #(
    parameter int N = 2
)(
    input  logic        clk,
    input  logic        rst,
    input  logic        clear,
    input  logic [15:0] a_in [N],
    input  logic [15:0] b_in [N],
    output logic [15:0] c_out [N][N]
);
    logic [15:0] a_wire [N][N];
    logic [15:0] b_wire [N][N];

    genvar i, j;
    generate
        for (i = 0; i < N; i++) begin : ROWS
            for (j = 0; j < N; j++) begin : COLS
                logic [15:0] pe_a_in, pe_b_in;
                if (j == 0) begin : A_EDGE assign pe_a_in = a_in[i];         end
                else        begin : A_INT  assign pe_a_in = a_wire[i][j-1];  end
                if (i == 0) begin : B_EDGE assign pe_b_in = b_in[j];         end
                else        begin : B_INT  assign pe_b_in = b_wire[i-1][j];  end

                pe u_pe (
                    .clk(clk), .rst(rst), .clear(clear),
                    .a_in(pe_a_in), .b_in(pe_b_in),
                    .a_out(a_wire[i][j]), .b_out(b_wire[i][j]),
                    .acc_out(c_out[i][j])
                );
            end
        end
    endgenerate
endmodule
