#!/usr/bin/env bash
# Usage: ./run_sim.sh [N]     (default N=4)  — needs verilator >= 5 and python3
set -e
N=${1:-4}
sed -i "s/localparam int N *= *[0-9]*;/localparam int N       = $N;/" tb/array_tb.sv
(cd py && python3 dlfloat_ref.py $N)
cp py/unit_vec.txt py/gemm_*.txt .
V="verilator --binary --timing -Wno-fatal -Wno-TIMESCALEMOD -Irtl"
$V rtl/dlfloat_pkg.sv tb/unit_tb.sv --top-module unit_tb -Mdir obj_unit >/dev/null && ./obj_unit/Vunit_tb
for v in narrow full; do
  $V -DVEC_FILE=\"gemm_$v.txt\" rtl/dlfloat_pkg.sv rtl/pe.sv rtl/systolic_array.sv tb/array_tb.sv \
     --top-module array_tb -Mdir obj_arr_$v >/dev/null && ./obj_arr_$v/Varray_tb
done
