// DLFloat16 (IBM): 1 sign | 6 exponent (bias 31) | 9 mantissa
//  - no subnormals: exp==0 -> zero (flush to zero)
//  - one merged NaN/Inf encoding: exp==63 && mant==511 (sticky)
//  - rounding: round-to-nearest, ties away from zero (add the guard bit)
package dlfloat_pkg;

  localparam logic [15:0] DLF_NAN  = 16'h7FFF;
  localparam logic [15:0] DLF_ZERO = 16'h0000;

  function automatic bit dlf_is_zero(input logic [15:0] x);
    return (x[14:9] == 6'd0);
  endfunction

  function automatic bit dlf_is_nan(input logic [15:0] x);
    return (x[14:0] == 15'h7FFF);
  endfunction

  // ---------------------------------------------------------------- multiply
  function automatic logic [15:0] dlf_mul(input logic [15:0] a, input logic [15:0] b);
    logic              s;
    logic [19:0]       p;
    logic [9:0]        sig;
    logic              g;
    logic [10:0]       r;
    logic [8:0]        m;
    logic signed [9:0] e;
    logic [15:0]       res;

    if (dlf_is_nan(a) || dlf_is_nan(b)) return DLF_NAN;
    if (dlf_is_zero(a) || dlf_is_zero(b)) return DLF_ZERO;

    s = a[15] ^ b[15];
    p = {1'b1, a[8:0]} * {1'b1, b[8:0]};              // [2^18, 2^20)
    e = $signed({4'b0, a[14:9]}) + $signed({4'b0, b[14:9]}) - 10'sd31;

    if (p[19]) begin sig = p[19:10]; g = p[9]; e = e + 10'sd1; end
    else       begin sig = p[18:9];  g = p[8]; end

    r = {1'b0, sig} + {10'b0, g};                      // round half up (magnitude)
    if (r[10]) begin m = 9'd0; e = e + 10'sd1; end     // mantissa carry-out
    else             m = r[8:0];

    if (e >= 10'sd64) return DLF_NAN;                  // overflow
    if (e <= 10'sd0)  return DLF_ZERO;                 // underflow -> flush
    res = {s, e[5:0], m};
    if (res[14:0] == 15'h7FFF) return DLF_NAN;
    return res;
  endfunction

  // --------------------------------------------------------------------- add
  function automatic logic [15:0] dlf_add(input logic [15:0] x, input logic [15:0] y);
    logic [15:0]       big, sml;
    logic [5:0]        d;
    logic [12:0]       sb, ss, sh;
    logic              sticky, eff_sub;
    logic [13:0]       sum, n;
    logic signed [9:0] e;
    logic [10:0]       r;
    logic [8:0]        m;
    logic [15:0]       res;
    int                p;

    if (dlf_is_nan(x) || dlf_is_nan(y)) return DLF_NAN;
    if (dlf_is_zero(x)) return dlf_is_zero(y) ? DLF_ZERO : y;
    if (dlf_is_zero(y)) return x;

    if (y[14:0] > x[14:0]) begin big = y; sml = x; end
    else                   begin big = x; sml = y; end

    d  = big[14:9] - sml[14:9];
    sb = {1'b1, big[8:0], 3'b000};                     // 3 extra bits: G R S
    ss = {1'b1, sml[8:0], 3'b000};
    if (d >= 6'd13) begin
      sh = 13'd1;                                      // everything is sticky
    end else begin
      sh     = ss >> d;
      sticky = |(ss & ((13'd1 << d) - 13'd1));
      sh[0]  = sh[0] | sticky;
    end

    eff_sub = big[15] ^ sml[15];
    sum = eff_sub ? ({1'b0, sb} - {1'b0, sh}) : ({1'b0, sb} + {1'b0, sh});
    if (sum == 14'd0) return DLF_ZERO;                 // exact cancellation

    p = 0;
    for (int i = 0; i < 14; i++) if (sum[i]) p = i;    // leading-one position

    e = $signed({4'b0, big[14:9]});
    if (p == 13) begin
      n    = {1'b0, sum[13:1]};
      n[0] = n[0] | sum[0];
      e    = e + 10'sd1;
    end else begin
      n = sum << (12 - p);
      e = e - 10'(12 - p);
    end

    r = {1'b0, n[12:3]} + {10'b0, n[2]};               // round half up (magnitude)
    if (r[10]) begin m = 9'd0; e = e + 10'sd1; end
    else             m = r[8:0];

    if (e >= 10'sd64) return DLF_NAN;
    if (e <= 10'sd0)  return DLF_ZERO;
    res = {big[15], e[5:0], m};
    if (res[14:0] == 15'h7FFF) return DLF_NAN;
    return res;
  endfunction

endpackage
