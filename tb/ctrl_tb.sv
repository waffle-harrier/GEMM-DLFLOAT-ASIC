`timescale 1ns/1ps
module ctrl_tb;
  localparam int N = 4;
  logic clk = 0, rst = 1, start = 0;
  logic clear, running, done;
  controller #(.N(N)) dut(.*);
  initial begin
    $dumpfile("waves/ctrl_tb.vcd");
    $dumpvars(0, ctrl_tb);
  end

  always #5 clk = ~clk;
  int cyc, run_cycles;
  initial begin
    repeat (2) @(posedge clk); #1 rst = 0; start = 1; @(posedge clk); #1 start = 0;
    cyc = 0; run_cycles = 0;
    while (!done && cyc < 100) begin @(posedge clk); #1; cyc++; if (running) run_cycles++; end
    $display("done after %0d cycles (expect %0d), running cycles=%0d (expect %0d)",
             cyc, 3*N-2+1+1+0, run_cycles, 3*N-2+1);
    $finish;
  end
endmodule
