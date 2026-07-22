# APB Slave UVM Verification Environment

A SystemVerilog/UVM testbench for an AMBA APB3-compliant slave peripheral, including the RTL design, a full UVM verification environment, protocol assertions, functional coverage, and a self-checking scoreboard.

## Overview

This project implements and verifies a simple memory-mapped APB3 slave with four 32-bit registers. It demonstrates a complete, small-scale UVM environment: driver, monitor, sequencer, agent, scoreboard, and coverage model, wired together in a standard `uvm_env`/`uvm_test` structure and checked against concurrent SVA protocol assertions.

## Features

- APB3-compliant slave RTL (`rtl/apb_slave.sv`) with read/write registers, a read-only status register, and error response (`PSLVERR`) for invalid addresses
- Full UVM 1.2 testbench: transaction, sequence, sequencer, driver, monitor, agent, scoreboard, coverage subscriber, env, and test
- Concurrent SVA protocol assertions checked every clock (`tb/apb_assertions.sv`)
- Functional coverage model with address, operation, and cross-coverage bins
- Self-checking scoreboard that tracks expected register state and reports pass/fail counts
- Waveform dump (`dump.vcd`) and example VCD screenshots in `results/`

## Repository Structure

```
apb_slave_uvm/
├── rtl/
│   └── apb_slave.sv          # DUT: APB3 slave register block
├── tb/
│   ├── apb_if.sv              # APB interface with driver/monitor clocking blocks
│   ├── apb_pkg.sv             # UVM package, includes all TB classes
│   ├── apb_transaction.sv     # Sequence item (addr, write, write_data, read_data, slave_error)
│   ├── apb_sequence.sv        # Directed sequence covering all registers + error cases
│   ├── apb_sequencer.sv       # UVM sequencer
│   ├── apb_driver.sv          # Drives APB setup/access phases onto the interface
│   ├── apb_monitor.sv         # Passively samples completed APB transfers
│   ├── apb_agent.sv           # Wraps sequencer + driver + monitor
│   ├── apb_scoreboard.sv      # Self-checking expected-vs-actual register model
│   ├── apb_coverage.sv        # Functional coverage (address/operation/cross bins)
│   ├── apb_env.sv             # Top-level UVM environment
│   ├── apb_test.sv            # UVM test: starts the sequence, raises/drops objection
│   ├── apb_assertions.sv      # SVA protocol checkers bound to the interface
│   ├── tb_top.sv               # Top-level testbench module (clock, reset, DUT, UVM start)
│   ├── filelist.f             # Compile file list
│   └── run.do                 # ModelSim/QuestaSim run script
├── sim/
│   ├── filelist.f             # Compile file list (mirrors tb/filelist.f)
│   └── run.do                 # ModelSim/QuestaSim run script
├── docs/
│   ├── apb_slave_spec.md      # DUT specification: register map, functional requirements
│   └── verification_plan.md   # Verification strategy, test list, coverage goals
├── results/
│   ├── apb_slave_waveforms.png
│   └── apb_slave_waveform_2.png
└── README.md
```

## Design Under Test

The DUT is a 4-register APB3 slave:

| Address | Register     | Access | Reset Value  |
|---------|--------------|--------|--------------|
| 0x00    | `CTRL_REG`   | RW     | `0x00000000` |
| 0x04    | `STATUS_REG` | RO     | `0x00000001` |
| 0x08    | `DATA_REG0`  | RW     | `0x00000000` |
| 0x0C    | `DATA_REG1`  | RW     | `0x00000000` |

- Writes to `STATUS_REG` are accepted on the bus (no error) but silently ignored by the DUT.
- Accesses to any other address return `PRDATA = 0xDEADBEEF` and assert `PSLVERR = 1`; writes to invalid addresses are dropped.
- `PREADY` is tied high — the DUT never inserts wait states.

Full functional requirements are in `docs/apb_slave_spec.md`.

## Testbench Architecture

```
apb_test
 └── apb_env
      ├── apb_agent
      │    ├── apb_sequencer  ← apb_sequence (directed transactions)
      │    ├── apb_driver     → drives tb/apb_if.sv (driver_cb)
      │    └── apb_monitor    ← samples tb/apb_if.sv (monitor_cb)
      ├── apb_scoreboard      ← analysis port from monitor
      └── apb_coverage        ← analysis port from monitor

apb_assertions (bound to apb_if in tb_top.sv, runs independently every clock)
```

- **Driver** drives the APB setup phase, then the access phase, and waits for `PREADY` before capturing the response.
- **Monitor** passively observes the bus and publishes a transaction to its analysis port only when a transfer completes (`PSEL && PENABLE && PREADY`).
- **Scoreboard** maintains its own model of the four registers, predicts expected read data, and flags any read/write/error mismatch. It also verifies that invalid addresses always report `PSLVERR = 1` and read back `0xDEADBEEF`.
- **Coverage** samples address, read/write operation, error status, and their cross for every observed transaction.
- **Assertions** independently check APB protocol rules: `PENABLE` never asserts without `PSEL`, a setup phase is always followed by an access phase, control signals stay stable during wait states, and no control signal is unknown (`X`/`Z`) during a transfer.

The default sequence (`apb_sequence`) directs one write + one read to each register, a write to the read-only `STATUS_REG` (must be ignored), and one invalid read and one invalid write to confirm error handling.

## Running the Simulation

The environment targets a Questa/ModelSim-style flow (`vlib` / `vlog` / `vsim`).

```bash
cd sim
vsim -do run.do
```

`run.do` compiles the files listed in `filelist.f` (`apb_if.sv`, `apb_slave.sv`, `tb_top.sv` — which in turn includes `apb_pkg.sv` and `apb_assertions.sv`), elaborates `tb_top`, and runs `apb_test` to completion.

To run interactively with waveforms in the GUI instead of batch mode, drop the final `quit` from `run.do` or launch `vsim` without `-c` and use `add wave -r /*` before `run -all`.

A VCD dump (`dump.vcd`) is generated automatically by `tb_top.sv` and can be opened in any waveform viewer (e.g., EPWave, GTKWave). Example captures are in `results/`.

> Requires a UVM-1.2-compatible simulator (Questa/ModelSim, VCS, or Xcelium) with the UVM library available on the compile path.

## Expected Results

On a clean run, the scoreboard reports:

```
APB_SCOREBOARD: FINAL RESULTS: PASSED=<n> FAILED=0
APB_SCOREBOARD: APB TEST PASSED
```

and the coverage subscriber reports final functional coverage for the address/operation cross bins. All four SVA properties in `apb_assertions.sv` should pass with zero failures.

## Status

This is a self-contained example/reference verification environment (directed-sequence based, no constrained-random layer yet). See `docs/verification_plan.md` for the verification strategy and possible extensions (e.g., constrained-random sequences, back-pressure/wait-state testing, formal coverage closure).
