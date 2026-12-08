// Combinational property checks on the DLFloat arithmetic (no reference model needed).
module dlf_props (input logic [15:0] x, input logic [15:0] y);
  import dlfloat_pkg::*;
  logic [15:0] s_xy, s_yx, p_xy, p_yx, s_x0, s_xnx, sm, pm;
  always_comb begin
    s_xy  = dlf_add(x, y);
    s_yx  = dlf_add(y, x);
    p_xy  = dlf_mul(x, y);
    p_yx  = dlf_mul(y, x);
    s_x0  = dlf_add(x, 16'h0000);
    s_xnx = dlf_add(x, {~x[15], x[14:0]});
    sm    = s_xy;
    pm    = p_xy;

    // commutativity
    assert (s_xy == s_yx);
    assert (p_xy == p_yx);
    // x + 0 = x for every non-NaN x (a zero-exponent x normalizes to +0)
    assert (dlf_is_nan(x) || s_x0 == (dlf_is_zero(x) ? 16'h0000 : x));
    // x + (-x) = 0 unless NaN
    assert (dlf_is_nan(x) || s_xnx == 16'h0000);
    // canonical outputs: never a subnormal pattern (exp==0 implies all-zero word)
    assert (sm[14:9] != 6'd0 || sm == 16'h0000);
    assert (pm[14:9] != 6'd0 || pm == 16'h0000);
    // NaN/Inf is absorbing for both operations
    assert (!(dlf_is_nan(x) || dlf_is_nan(y)) || (s_xy == DLF_NAN && p_xy == DLF_NAN));
    // product sign rule for finite non-zero results
    assert (dlf_is_zero(pm) || dlf_is_nan(pm) || pm[15] == (x[15] ^ y[15]));
    // multiplying by zero gives zero (unless NaN)
    assert (dlf_is_nan(x) || dlf_mul(x, 16'h0000) == 16'h0000);
  end
endmodule
