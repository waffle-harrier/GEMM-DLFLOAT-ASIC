`timescale 1ns/1ps
module top #(
    parameter int N = 2
)(
    input  logic        clk,
    input  logic        rst,
    input  logic        clear,
    input  logic [15:0] a_in [N],
    input  logic [15:0] b_in [N],
    output logic [15:0] c_out [N][N]
);
    systolic_array #(.N(N)) u_array (
        .clk(clk), .rst(rst), .clear(clear),
        .a_in(a_in), .b_in(b_in), .c_out(c_out)
    );
endmodule
