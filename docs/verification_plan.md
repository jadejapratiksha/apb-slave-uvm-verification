# APB Slave Verification Plan

## 1. Objective

Verify that the APB3 slave (`rtl/apb_slave.sv`) meets the functional requirements in `docs/apb_slave_spec.md`: correct register read/write behavior, correct reset values, read-only enforcement on `STATUS_REG`, and correct error response (`PSLVERR` + `0xDEADBEEF`) for invalid addresses.

## 2. Verification Environment

UVM 1.2 testbench, described in `README.md`, consisting of:

* `apb_transaction` — sequence item: `addr`, `write`, `write_data` (stimulus) and `read_data`, `slave_error` (observed response)
* `apb_sequence` — directed sequence driving the transaction list in section 4
* `apb_sequencer` / `apb_driver` / `apb_monitor` — standard UVM agent wired to `tb/apb_if.sv`
* `apb_scoreboard` — reference model of the four registers; predicts expected `PRDATA`/`PSLVERR` and flags mismatches
* `apb_coverage` — functional coverage subscriber sampling every observed transaction
* `apb_assertions` — concurrent SVA checking APB protocol timing, independent of the scoreboard

DUT and testbench are connected in `tb/tb_top.sv`, which generates `PCLK` (10 ns period), applies `PRESETn` for 4 clock cycles, dumps `dump.vcd`, and starts `apb_test`.

## 3. Verification Strategy

* **Directed testing**: `apb_sequence` exercises every register with a write followed by a read, plus one write to the read-only register and one access each to an invalid write and read address. This is sufficient to cover the DUT's small, fully enumerable address space.
* **Reference-model checking**: the scoreboard tracks expected register contents independently of the DUT and compares against every observed transaction, rather than checking only final state.
* **Protocol checking**: SVA assertions run concurrently with the scoreboard and catch APB protocol violations (e.g., `PENABLE` without `PSEL`) that a data-only scoreboard would not catch.
* **Functional coverage**: closes the loop by confirming the directed sequence actually reaches every register, every operation type, and every address/operation combination.

## 4. Test List

| # | Scenario | Stimulus | Expected Result |
|---|----------|----------|------------------|
| 1 | Reset values | Apply reset, then read all four registers | `CTRL_REG=0x0`, `STATUS_REG=0x1`, `DATA_REG0=0x0`, `DATA_REG1=0x0` |
| 2 | CTRL_REG write/read | Write `0x11111111` to `0x00`, then read `0x00` | Read returns `0x11111111`, `PSLVERR=0` |
| 3 | STATUS_REG write ignored | Write `0x22222222` to `0x04`, then read `0x04` | Write accepted on bus (`PSLVERR=0`) but read still returns `0x00000001` |
| 4 | DATA_REG0 write/read | Write `0x33333333` to `0x08`, then read `0x08` | Read returns `0x33333333`, `PSLVERR=0` |
| 5 | DATA_REG1 write/read | Write `0x44444444` to `0x0C`, then read `0x0C` | Read returns `0x44444444`, `PSLVERR=0` |
| 6 | Invalid address read | Read `0x10` | `PRDATA=0xDEADBEEF`, `PSLVERR=1` |
| 7 | Invalid address write | Write `0xAAAA5555` to `0x14` | `PSLVERR=1`, write has no effect on any register |
| 8 | Protocol: PENABLE without PSEL | Checked continuously by SVA on every transfer | Never observed (assertion `penable_requires_psel`) |
| 9 | Protocol: setup → access | Checked continuously by SVA on every transfer | Every setup phase is followed by an access phase (`setup_followed_by_access`) |
| 10 | Protocol: signal stability during wait | Checked continuously by SVA | `PADDR`/`PWRITE`/`PWDATA` stable while `PREADY=0` (`control_stable_during_wait`) — not exercised by this DUT since `PREADY` is tied high, but the checker remains active for future wait-state support |
| 11 | Protocol: no unknown signals | Checked continuously by SVA | No `X`/`Z` on control signals during an active transfer (`no_unknown_control_signals`) |

Tests 1–7 are implemented as a single directed sequence (`apb_sequence::body`) run by `apb_test`. Tests 8–11 run as always-on assertions for the full simulation, independent of which sequence is active.

## 5. Functional Coverage Model

Defined in `apb_coverage.sv`:

* `address_cp` — bins for each of the four valid register addresses, plus a default bin for any invalid address
* `operation_cp` — read vs. write
* `error_cp` — `PSLVERR` asserted vs. not asserted
* `address_operation_cross` — cross of `address_cp` × `operation_cp`, confirming every register is exercised by both a read and a write

**Goal:** 100% of the defined bins hit (all four registers × both operations, plus the invalid-address bin) — equivalent to the ">95% functional coverage" goal stated in the spec, since this address space is small enough to fully enumerate.

## 6. Pass/Fail Criteria

A run is considered passing when all of the following hold:

1. `apb_scoreboard` reports `FAILED=0` in its `report_phase` summary.
2. No `uvm_error` or `uvm_fatal` messages are produced during the run.
3. All four SVA properties in `apb_assertions.sv` report zero failures.
4. `apb_coverage` reports 100% of the defined covergroup bins hit.

## 7. Known Limitations / Future Work

* Stimulus is currently directed only; a constrained-random layer (removing the `send_transfer` directed calls in favor of randomized `apb_transaction` items constrained by `valid_address_c`) would improve confidence for reuse against larger address maps.
* `PREADY` is tied high in the current RTL, so the wait-state assertion (`control_stable_during_wait`) is never actually triggered. If wait-state support is added to the DUT, back-to-back and randomized wait-state scenarios should be added to the sequence.
* No back-to-back (pipelined) transaction testing — each transaction currently returns to IDLE between transfers.
* No reset-during-transaction (mid-transfer reset) testing.
* No explicit test of simultaneous/rapid PSEL toggling or spurious PENABLE glitches beyond what the assertions catch passively.
