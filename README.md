# DLFloat: Parametrized Systolic Array Accelerator

A parametrized $N \times N$ systolic array accelerator implemented in SystemVerilog, featuring custom 16-bit DLFloat arithmetic, pipelined Processing Elements (PEs), and an FSM-based execution controller.

The project covers the complete hardware design and verification lifecycle, from arithmetic RTL and matrix multiplication to formal property checking and ASIC physical implementation using LibreLane and the SkyWater 130nm PDK.

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [DLFloat Arithmetic](#dlfloat-arithmetic)
- [Module Breakdown](#module-breakdown)
- [Parameters](#parameters)
- [Verification](#verification)
- [Formal Verification](#formal-verification)
- [ASIC Implementation](#asic-implementation)
- [Power, Performance and Area](#power-performance-and-area)
- [Known Limitations and Future Work](#known-limitations-and-future-work)
- [Project Structure](#project-structure)

## Overview

Modern machine learning workloads rely heavily on matrix multiplication. Although conventional floating-point arithmetic offers excellent numerical flexibility, its hardware implementation can introduce significant area, power, and computational overhead.

This project explores a parametrized systolic-array architecture using custom 16-bit DLFloat arithmetic.

The architecture distributes multiply-accumulate operations across a two-dimensional grid of Processing Elements. Data propagates between neighboring PEs in a pipelined fashion, allowing multiple arithmetic operations to execute concurrently.

The design combines:

- Custom 16-bit DLFloat arithmetic implemented in SystemVerilog.
- A parametrized $N \times N$ Processing Element array with skewed dataflow.
- Pipelined multiply-accumulate computation.
- An FSM-based execution controller.
- Simulation-based functional verification.
- Formal property checking.
- ASIC synthesis, placement, routing, and physical verification.

The top-level design is implemented in `top.sv`, with the array dimension and pipeline latency controlled through parameters.

## Architecture

The design consists of four primary RTL components:

1. `dlfloat_pkg.sv` — DLFloat16 arithmetic definitions and package functionality.
2. `pe.sv` — Processing Element implementing the multiply-accumulate datapath.
3. `systolic_array.sv` — Parametrized two-dimensional PE interconnection.
4. `controller.sv` — FSM-based execution sequencing.

### Architecture Overview

<img width="1536" height="1024" alt="DLFloat16 Systolic Array Overview" src="https://github.com/user-attachments/assets/53cac966-c8d3-48fc-a4b3-738fb96e1664" />

The architecture overview illustrates the top-level integration of the FSM controller, the skewed dataflow into the $N \times N$ PE grid, and the internal DLFloat16 multiply-accumulate datapath within each Processing Element. The PE array performs distributed arithmetic while the controller coordinates initialization, computation, and completion.

## DLFloat Arithmetic

The accelerator uses a custom 16-bit DLFloat (`DLFloat16`) arithmetic implementation defined in `rtl/dlfloat_pkg.sv`. Centralizing the arithmetic representation and operations inside a dedicated package separates low-level numerical logic from the higher-level systolic-array interconnection.

The custom 16-bit DLFloat16 format is structured as follows:

| Field | Width | Details |
| :--- | :--- | :--- |
| Sign | 1 bit | Sign bit (`0` = positive, `1` = negative) |
| Exponent | 6 bits | Exponent bias of `31` |
| Mantissa | 9 bits | Fractional significand bits |
| Rounding & Specials | — | IEEE-like special value handling with round-to-nearest |

### How the Systolic Array Works

A systolic array performs computation through a regular network of interconnected Processing Elements. Each PE receives skewed input operands, performs its multiply-accumulate operation, and propagates operands to neighboring elements.

For an $N \times N$ matrix multiplication:

$$C[i][j] = \sum_{k=0}^{N-1} A[i][k]B[k][j]$$

Each PE is responsible for computing an output element or its partial accumulation.

The main architectural advantages are:

- Spatial parallelism across multiple PEs.
- Local communication between neighboring processing elements.
- Pipelined execution with skewed dataflow.
- Reduced dependence on centralized computation.
- Parametrized scaling with array dimensions.

## Module Breakdown

### `dlfloat_pkg.sv` — Arithmetic Package

Defines the DLFloat16 representation, special-case handling, rounding, and arithmetic functions used throughout the datapath.

### `pe.sv` — Processing Element

The fundamental compute unit of the systolic array. Internally, each PE pairs a 16-bit DLFloat16 multiplier with an accumulating DLFloat16 adder while forwarding input operands right and down to adjacent elements.

The PE supports pipelined execution, with latency controlled through the `PIPE_LAT` parameter at the top level.

### `systolic_array.sv` — $N \times N$ Processing Element Grid

Instantiates and interconnects the Processing Elements. The architecture uses parametrized RTL and `generate`-based hardware construction to scale the array dimension.

For an $N \times N$ configuration, the architecture contains $N^2$ Processing Elements.

### `controller.sv` — FSM Execution Controller

Implements the execution controller using a finite-state machine. The controller coordinates the computation sequence through four states:

| State | Encoding | Function |
| :--- | :--- | :--- |
| `IDLE` | `2'b00` | Waits for a computation request (`start`) |
| `CLEAR_ACC` | `2'b01` | Clears PE accumulators |
| `COMPUTE` | `2'b10` | Enables the computation sequence |
| `DONE_STATE` | `2'b11` | Signals completion |

The controller generates the following control signals:

- `clear`
- `running`
- `done`

The execution sequence is driven by the configured array feed cycles and pipeline latency.

## Parameters

The design exposes parametrization at the top-level module.

| Parameter | Default | Description |
| :--- | :--- | :--- |
| `N` | `2` | Systolic array dimension |
| `PIPE_LAT` | `1` | Configured pipeline latency |

The number of Processing Elements scales quadratically:

$$PE_{\text{count}} = N^2$$

The controller derives its feed and compute scheduling from the array dimension:

- `FEED_CYCLES = 3N - 2`
- `COMPUTE_CYCLES = FEED_CYCLES + PIPE_LAT`

The controller's total latency accounting is:

- `LATENCY = COMPUTE_CYCLES + 2`

## Verification

The RTL was subjected to extensive functional testing and waveform inspection.

### Arithmetic Verification

- 200,000 DLFloat16 unit-test vectors passed.
- 200 narrow matrix multiplication tests passed.
- 200 full matrix multiplication tests passed.

### RTL Verification

The design was evaluated through simulation and property-based verification of its arithmetic and control behavior.

The controller's properties cover:

- Reset behavior.
- Legal FSM transitions.
- Counter bounds.
- Control-signal sequencing.
- Computation latency.
- Completion signaling.

### Simulation Waveforms

#### Processing Element Datapath (`pe.sv`)

<img width="1617" height="221" alt="Screenshot 2026-12-09 020836" src="https://github.com/user-attachments/assets/c229a1e3-4e53-47a9-a169-ccdc607293dc" />

The Processing Element waveform confirms single-cycle operand forwarding (`a_in` to `a_out` and `b_in` to `b_out`), pipelined product generation (`prod_q`), accumulator reset via `clear`, and sequential accumulation on `acc_out`.

#### FSM Controller Sequencing (`controller.sv`)

<img width="1120" height="307" alt="Screenshot 2026-12-09 021032" src="https://github.com/user-attachments/assets/161f0076-9651-4593-a21a-f89ee47b5339" />

The controller waveform (configured for $N = 4$ and `PIPE_LAT = 1`, yielding `FEED_CYCLES = 10` and `COMPUTE_CYCLES = 11`) verifies legal FSM state transitions across `IDLE` (`00`), `CLEAR_ACC` (`01`), `COMPUTE` (`10`), and `DONE_STATE` (`11`), along with `clear`, `running`, `cycle_count`, and `done` sequencing.

## Formal Verification

Formal verification was performed using the OSS CAD Suite toolchain:

- Yosys
- Slang SystemVerilog frontend
- SymbiYosys (SBY)
- Z3
- Boolector

### DLFloat Arithmetic

A direct Yosys SAT proof was successfully completed.

| Metric | Result |
| :--- | :--- |
| Variables | 36,815 |
| Clauses | 102,817 |
| Runtime | 0.65 seconds |
| SAT Result | `SUCCESS` |

The solver reported:

```text
SAT proof finished - no model found: SUCCESS!
```

### Controller Verification

The controller was also subjected to bounded model checking:

- The controller's BMC run passed at depth 40.
- The DLFloat property-checking run passed at BMC depth 1.

These results demonstrate successful bounded formal checks for the specified properties and configurations; they should not be interpreted as a complete unbounded proof of the entire accelerator.

## ASIC Implementation

The RTL was taken through an ASIC physical implementation flow using LibreLane and the SkyWater 130nm open-source PDK.

The implementation flow included:

| Stage | Tool | Description |
| :--- | :--- | :--- |
| RTL Elaboration | Slang / Yosys | SystemVerilog processing |
| Synthesis | Yosys | RTL to gate-level netlist |
| Floorplanning | OpenROAD | Die and core planning |
| Placement | OpenROAD | Standard-cell placement |
| Clock Tree Synthesis | OpenROAD | Clock distribution |
| Global Routing | OpenROAD | Global interconnect routing |
| Detailed Routing | OpenROAD | Physical routing |
| DRC | Magic / KLayout | Design-rule verification |
| LVS | Netgen | Layout-versus-schematic verification |
| GDSII Export | KLayout | Final layout generation |

### Physical Design

The completed flow generated a physical layout and associated implementation reports.

- **Technology:** SkyWater 130nm
- **Flow:** LibreLane
- **PDK:** `sky130`

The implementation results are taken from `runs/RUN_2026-12-08_20-10-17/final/metrics.csv`.

<img width="1030" height="758" alt="Screenshot 2026-12-09 015254" src="https://github.com/user-attachments/assets/90a51978-ac12-4e01-a0f6-d93f93f4c6f3" />

The final routed layout shows the standard-cell core, multi-layer metal routing, and peripheral I/O pin placement (`a_in`, `b_in`, and `c_out`) across the Sky130 die.

## Power, Performance and Area

The following values are extracted from the LibreLane `final/metrics.csv`.

### Physical Implementation Metrics

| Metric | Value |
| :--- | :--- |
| Technology | Sky130 |
| Die Area | 105,561 µm² |
| Die Dimensions | 319.585 × 330.305 µm |
| Core Area | 94,728.4 µm² |
| Core Dimensions | 308.20 × 307.36 µm |
| Standard Cell Area | 55,788.5 µm² |
| Standard Cell Utilization | 58.89% |
| Standard Cell Count | 6,775 |
| Sequential Cell Count | 192 |
| Total Instance Count | 18,668 |

### Power Metrics

Nominal typical corner: `nom_tt_025C_1v80`

| Metric | Value |
| :--- | :--- |
| Internal Power | 6.812 mW |
| Switching Power | 7.753 mW |
| Leakage Power | 0.000095 mW |
| Total Power | 14.566 mW |

> These are implementation-tool power estimates, not measured silicon power.

### Timing Metrics

| Metric | TT Corner | SS Corner |
| :--- | :--- | :--- |
| Setup Worst Slack | +9.726 ns | -1.103 ns |
| Setup TNS | 0 ns | -50.948 ns |
| Hold Worst Slack | +0.338 ns | +0.964 ns |
| Hold TNS | 0 ns | 0 ns |
| Setup Violations | 0 | 109 |
| Hold Violations | 0 | 0 |

The worst aggregate setup slack across the reported corners is approximately -1.378 ns.

The design meets setup timing at the nominal typical corner but requires additional timing optimization at the slow corner.

### Routing and Physical Verification

| Metric | Result |
| :--- | :--- |
| Global Route Wirelength | 213,044 |
| Detailed Route Wirelength | 131,595 |
| Detailed Route DRC Errors | 0 |
| Antenna Violations | 0 |
| Power Grid Violations | 0 |
| Magic DRC Errors | 0 |
| KLayout DRC Errors | 0 |
| LVS Errors | 0 |
| Unmatched LVS Devices | 0 |
| Unmatched LVS Nets | 0 |
| Disconnected Pins | 0 |

The final detailed-routing iteration completed with zero routing DRC errors. Physical verification also reported zero Magic DRC errors, zero KLayout DRC errors, and zero LVS errors.

### Implementation Summary

The implementation demonstrates:

- Successful RTL synthesis.
- Successful physical placement and routing.
- Zero final detailed-routing DRC errors.
- Zero reported Magic and KLayout DRC errors.
- Zero LVS mismatches.
- Positive nominal-corner setup and hold slack.
- Remaining setup-timing violations at the slow process corner.

## Known Limitations and Future Work

Potential directions for further development include:

- **Timing optimization:** Address the negative setup slack at the slow process corner.
- **Arithmetic optimization:** Explore alternative DLFloat16 arithmetic implementations and datapath structures.
- **Pipeline exploration:** Evaluate the effect of different `PIPE_LAT` configurations on timing and area.
- **Array scaling:** Investigate larger $N \times N$ configurations and their physical-design characteristics.
- **Power optimization:** Explore clock gating and switching-activity reduction.
- **Verification expansion:** Extend formal verification to additional arithmetic corner cases and larger controller state spaces.
- **Performance characterization:** Evaluate throughput, latency, and energy per matrix multiplication across configurations.

## Project Structure

```text
dlf/
│
├── assets/
│   ├── dlfloat16_architecture_overview.webp
│   ├── pe_waveform.png
│   ├── controller_waveform.png
│   └── asic_layout.png
│
├── rtl/
│   ├── dlfloat_pkg.sv
│   ├── pe.sv
│   ├── systolic_array.sv
│   ├── controller.sv
│   └── top.sv
│
├── tb/
│   ├── Arithmetic testbenches
│   ├── Processing Element testbenches
│   └── Accelerator testbenches
│
├── formal/
│   ├── DLFloat properties
│   ├── Controller properties
│   └── SymbiYosys configurations
│
├── runs/
│   └── RUN_2026-12-08_20-10-17/
│       └── final/
│           ├── metrics.csv
│           └── Physical implementation outputs
│
└── README.md
```

## Conclusion

This project demonstrates the implementation and verification of a parametrized DLFloat16 systolic-array accelerator using SystemVerilog.

The work combines custom arithmetic RTL, spatially distributed computation, pipelined datapaths, FSM-based control, simulation-based functional testing, and formal property checking.

The design was also taken through a complete open-source ASIC physical implementation flow using LibreLane and the SkyWater 130nm PDK.

With successful functional verification, bounded formal checks, and completed physical verification, the project establishes a foundation for further exploration of reduced-precision arithmetic accelerators and their physical implementation.

**RTL → Functional Verification → Formal Verification → Synthesis → Placement → Routing → DRC/LVS → GDSII**
