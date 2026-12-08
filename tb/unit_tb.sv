`timescale 1ns/1ps
// Checks dlf_mul / dlf_add against vectors from the Python golden model.
module unit_tb;
  import dlfloat_pkg::*;
  integer fd, rc, n, err_mul, err_add;
  logic [15:0] a, b, em, ea;
  initial begin
    fd = $fopen("unit_vec.txt", "r");
    if (fd == 0) begin $display("cannot open unit_vec.txt"); $finish; end
    n = 0; err_mul = 0; err_add = 0;
    while (!$feof(fd)) begin
      rc = $fscanf(fd, "%h %h %h %h\n", a, b, em, ea);
      if (rc == 4) begin
        n++;
        if (dlf_mul(a, b) !== em) begin
          if (err_mul < 10) $display("MUL MISMATCH %h*%h exp=%h got=%h", a, b, em, dlf_mul(a, b));
          err_mul++;
        end
        if (dlf_add(a, b) !== ea) begin
          if (err_add < 10) $display("ADD MISMATCH %h+%h exp=%h got=%h", a, b, ea, dlf_add(a, b));
          err_add++;
        end
      end
    end
    $display("UNIT TEST: %0d vectors, mul errors=%0d, add errors=%0d  -> %s",
             n, err_mul, err_add, (err_mul == 0 && err_add == 0) ? "PASSED" : "FAILED");
    $finish;
  end
endmodule
