`timescale 1ns/1ps
// Streams skewed A/B into the array and compares C with the golden model (bit-exact).
// Vector file line = A(N*N) B(N*N) C(N*N) as hex, row-major.
module array_tb;
  localparam int N       = 4;       // must match: python3 dlfloat_ref.py <N>
  localparam int PIPE_LAT = 1;      // extra cycle from the PE multiply register
  localparam string VEC  = `VEC_FILE;

  logic clk = 0, rst, clear;
  logic [15:0] a_in [N], b_in [N], c_out [N][N];
  logic [15:0] A [N*N], B [N*N], C [N*N];
  integer fd, rc, tests, errors;

  systolic_array #(.N(N)) dut (.clk(clk), .rst(rst), .clear(clear),
                               .a_in(a_in), .b_in(b_in), .c_out(c_out));
  initial begin
    $dumpfile("waves/array_tb.vcd");
    $dumpvars(0, array_tb);
  end

  always #5 clk = ~clk;

  initial begin
    fd = $fopen(VEC, "r");
    if (fd == 0) begin $display("cannot open %s", VEC); $finish; end
    tests = 0; errors = 0;
    rst = 1; clear = 0;
    for (int i = 0; i < N; i++) begin a_in[i] = '0; b_in[i] = '0; end
    repeat (2) @(posedge clk);
    #1 rst = 0;

    while (!$feof(fd)) begin
      for (int k = 0; k < N*N; k++) rc = $fscanf(fd, "%h", A[k]);
      for (int k = 0; k < N*N; k++) rc = $fscanf(fd, "%h", B[k]);
      for (int k = 0; k < N*N; k++) rc = $fscanf(fd, "%h", C[k]);
      rc = $fscanf(fd, "\n");
      if ($feof(fd) && rc != 0) break;

      clear = 1; @(posedge clk); #1 clear = 0;
      for (int t = 0; t < 3*N - 2 + PIPE_LAT; t++) begin
        for (int i = 0; i < N; i++) begin
          a_in[i] = (t-i >= 0 && t-i < N) ? A[i*N + (t-i)] : 16'h0000;
          b_in[i] = (t-i >= 0 && t-i < N) ? B[(t-i)*N + i] : 16'h0000;
        end
        @(posedge clk); #1;
      end
      tests++;
      for (int i = 0; i < N; i++)
        for (int j = 0; j < N; j++)
          if (c_out[i][j] !== C[i*N+j]) begin
            if (errors < 10) $display("test %0d C[%0d][%0d] exp=%h got=%h", tests, i, j, C[i*N+j], c_out[i][j]);
            errors++;
          end
      for (int i = 0; i < N; i++) begin a_in[i] = '0; b_in[i] = '0; end
    end
    $display("ARRAY TEST (%s): %0d GEMMs, %0d element errors -> %s", VEC, tests, errors, errors == 0 ? "PASSED" : "FAILED");
    $finish;
  end
endmodule
