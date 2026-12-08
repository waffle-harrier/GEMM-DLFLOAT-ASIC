`timescale 1ns/1ps
// Sanity-run the formal properties by simulation (random + all x with sampled y) to make sure
// the property set itself is correct before handing it to a formal tool.
module props_sim_tb;
  logic [15:0] x, y;
  dlf_props dut(.x(x), .y(y));
  integer n, fails;
  initial begin
    fails = 0;
    for (int i = 0; i < 6000000; i++) begin
      x = $urandom; y = $urandom;
      if (i % 4 == 0) begin x[14:9] = 6'd25 + ($urandom % 14); y[14:9] = x[14:9] + ($urandom % 3) - 1; end
      #1;
    end
    for (int xi = 0; xi < 65536; xi++) begin x = xi[15:0]; y = $urandom; #1; end
    $display("PROPS SIM DONE (assertion failures would have aborted)");
    $finish;
  end
endmodule
