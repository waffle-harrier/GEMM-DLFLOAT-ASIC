`timescale 1ns/1ps
// DLFloat16 MAC PE.  Stage 1: multiply (rounded to DLFloat16) -> prod_q
//                    Stage 2: accumulate prod_q into acc_out (1 FP add per cycle)
// a_out/b_out forwarding is unchanged (1 cycle per PE), so the array skew is unchanged.
// The only timing change: results are valid PIPE_LAT = 1 cycle later.
// Bubbles must be fed as 16'h0000 (zero); acc + 0 = acc.
module pe
  import dlfloat_pkg::*;
(
    input  logic        clk,
    input  logic        rst,
    input  logic        clear,
    input  logic [15:0] a_in,
    input  logic [15:0] b_in,
    output logic [15:0] a_out,
    output logic [15:0] b_out,
    output logic [15:0] acc_out
);
    logic [15:0] prod_q;

    always_ff @(posedge clk) begin
        if (rst) begin
            a_out   <= '0;
            b_out   <= '0;
            prod_q  <= '0;
            acc_out <= '0;
        end else begin
            a_out <= a_in;
            b_out <= b_in;
            if (clear) begin
                prod_q  <= '0;
                acc_out <= '0;
            end else begin
                prod_q  <= dlf_mul(a_in, b_in);
                acc_out <= dlf_add(acc_out, prod_q);
            end
        end
    end
endmodule
