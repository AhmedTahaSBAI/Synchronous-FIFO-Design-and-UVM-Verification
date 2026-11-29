# Synchronous FIFO: Design and UVM Verification

An 8-word × 8-bit synchronous FIFO, designed in Verilog and verified with a self-checking UVM testbench (driver, monitor, sequencer, agent, scoreboard with a reference model, functional coverage). The project follows three stages: **specification and verification plan**, **design and RTL implementation**, and **UVM verification**.

**Tools:** Verilog, SystemVerilog, UVM 1.2, Vivado Simulator (xsim) 2025.2.1

## Contents

1. [Specification](#1-specification)
2. [Architecture and design decisions](#2-architecture-and-design-decisions)
3. [Verification plan](#3-verification-plan)
4. [UVM environment](#4-uvm-environment)
5. [How to run](#5-how-to-run)
6. [Results](#6-results)
7. [Limitations and next steps](#7-limitations-and-next-steps)
8. [Repository structure](#8-repository-structure)

---

## 1. Specification

| Parameter | Value |
|---|---|
| Data width | 8 bits |
| Depth | 8 words |
| Clock | Single clock |
| Reset | Active-low, synchronous (`rst_n`) |

### Interface

| Signal | Direction | Width | Description |
|---|---|---|---|
| `clk` | In | 1 | Clock |
| `rst_n` | In | 1 | Synchronous reset, active low |
| `wr_en` | In | 1 | Write request |
| `rd_en` | In | 1 | Read request |
| `din` | In | 8 | Input data |
| `dout` | Out | 8 | Output data |
| `full` | Out | 1 | FIFO is full |
| `empty` | Out | 1 | FIFO is empty |

### Functional requirements

- After reset, the FIFO is empty.
- When `wr_en = 1` and the FIFO is not full, `din` is stored.
- When `rd_en = 1` and the FIFO is not empty, the oldest stored word is read.
- The order of valid writes is preserved.
- The FIFO stores at most 8 words.
- A write while `full = 1` does not add data.
- A read while `empty = 1` does not remove valid data.
- Read and write may occur in the same clock cycle.
- `full` indicates 8 valid words, and `empty` indicates 0 valid words.
- `full` and `empty` are never asserted at the same time.

---

## 2. Architecture and design decisions

The design uses **addressable storage with moving pointers**: words stay in their slot, and two pointers track where to write next and where the oldest word is.

```mermaid
flowchart LR
    wr_en --> WG["Write gating<br/>wr_valid = wr_en AND NOT full"]
    rd_en --> RG["Read gating<br/>rd_valid = rd_en AND NOT empty"]
    din --> MEM
    WG -->|write enable| MEM["Storage array<br/>8 x 8 bits"]
    WG -->|increment| WP["Write pointer<br/>4 bits"]
    RG -->|increment| RP["Read pointer<br/>4 bits"]
    WP -->|"wr_ptr[2:0]"| MEM
    RP -->|"rd_ptr[2:0]"| MEM
    MEM --> OR["Output register<br/>loaded on rd_valid"]
    OR --> dout
    WP --> ST["Status logic"]
    RP --> ST
    ST -->|full| WG
    ST -->|empty| RG
    ST --> full_o["full"]
    ST --> empty_o["empty"]
```

### Internal blocks

| Block | Role | Requirement it serves |
|---|---|---|
| Storage array | 8 addressable words of 8 bits, one write port with enable, one combinational read port | Store at most 8 words |
| Write pointer | 4-bit register: the lower 3 bits address the slot, the MSB flips on each wrap | Preserve write order |
| Read pointer | Same structure, points to the oldest valid word | Read the oldest word |
| Write / read gating | `wr_valid = wr_en & ~full`, `rd_valid = rd_en & ~empty` | Ignore illegal requests |
| Status logic | Compares the two pointers to produce `full` and `empty` | Flags, never both asserted |
| Output register | Holds `dout`, loaded on an accepted read | Defined, stable output |

### Design decisions

| Decision | Choice | Alternative | Reason |
|---|---|---|---|
| Storage organization | Fixed array, moving pointers | Shifting data | A write changes one slot and a read moves nothing, so the control stays simple |
| Full / empty detection | Pointers with an extra wrap bit: empty when all 4 bits are equal, full when the lower 3 bits are equal and the MSBs differ | Word counter, or a "last operation" flag | Both flags come from one comparison of the same two registers, and they cannot be true together |
| `dout` | Registered, valid one cycle after an accepted read, holds its value otherwise | Combinational output at `rd_ptr` | Clean timing, at the cost of one cycle of read latency |
| Simultaneous read and write at full | Write blocked, read accepted | Allow the write | The spec forbids a write while `full = 1`, and using the registered flag keeps the logic simple |
| Simultaneous read and write at empty | Write accepted, read blocked | None reasonable | The spec forbids a read while `empty = 1` |
| Illegal requests | Silently ignored | Overflow / underflow flags | The interface has no such ports |
| Reset | Pointers only | Clear the whole memory | Saves area, and old content is unreachable once the pointers are reset |

### RTL modules

| Module | File | Content |
|---|---|---|
| `fifo` | `rtl/fifo.v` | Top level: gating, output register, instances of the two modules below |
| `storage` | `rtl/storage.v` | Memory array, synchronous write, combinational read |
| `address_status` | `rtl/address_status.v` | Write and read pointers, `full` and `empty` flags |

---

## 3. Verification plan

Each requirement maps to at least one test. Data values are distinct so that an ordering error is visible. `dout` is a don't-care right after reset.

| ID | Feature | Test scenario | Expected result | Pass / fail criterion |
|---|---|---|---|---|
| V1 | Empty after reset | Hold `rst_n = 0` for 2 edges, then release | `empty = 1`, `full = 0` | Pass if both match after reset |
| V2 | Reset clears content | Write 3 words, reset for 1 edge, release, then read | `empty = 1`, `full = 0`, and the read has no effect | Pass if flags match and `empty` stays 1 after the read |
| V3 | Single write | From empty, write `0xA5` | `empty = 0`, `full = 0` | Pass if `empty` falls after the write |
| V4 | Single read | Read once after V3 | `dout = 0xA5` one cycle later, `empty = 1` | Pass if `dout` and `empty` match |
| V5 | Order preserved | Write `0x01`..`0x08`, then read 8 times | `dout` sequence is `0x01`..`0x08` | Pass if all 8 values match in order |
| V6 | Capacity and `full` | From empty, write 8 words, checking flags each cycle | `full` rises exactly after the 8th write | Pass if `full` is 0 for writes 1 to 7 and 1 after the 8th |
| V7 | `empty` flag | Read 8 words, checking flags each cycle | `empty` rises exactly after the 8th read | Pass if `empty` is 0 for reads 1 to 7 and 1 after the 8th |
| V8 | Write while full ignored | Fill, then write `0xFF` for 3 cycles, then drain | `full` stays 1, the original 8 words come out | Pass if `0xFF` never appears in the output |
| V9 | Read while empty ignored | From empty, read for 3 cycles, then write `0x3C` and read | `empty` stays 1 during the reads, the later read returns `0x3C` | Pass if pointers are not corrupted |
| V10 | Simultaneous read and write, mid-level | Store 4 words, one cycle with both requests, then drain | The oldest word is read, occupancy stays at 4, the drain keeps the order | Pass if order and flags are correct |
| V11 | Simultaneous at empty | From empty, both requests in one cycle | Write accepted, read ignored, the next read returns the written word | Pass if `empty` falls and the word is returned |
| V12 | Simultaneous at full | Fill, then both requests in one cycle | Read accepted, write ignored, `full` falls, the new word never appears | Pass if 7 words remain and the written word is absent |
| V13 | Pointer wrap-around | Fill 8, read 4, write 4, read 8 | The output follows the global write order | Pass if order and flags are correct throughout |
| V14 | Full vs empty at the same address | Compare the flags at full and at empty | The flags differ despite equal slot addresses | Pass if both flags are correct in both states |
| V15 | `full` and `empty` never both 1 | Monitored on every cycle | `full AND empty = 0` always | Fail on the first cycle where both are 1 |
| V16 | Random traffic | Constrained-random requests and data, compared with a software queue | Flags and read data match the model on every cycle | Pass if there are zero mismatches |

---

## 4. UVM environment

The first testbench was a single Verilog module with one `initial` block. It was rebuilt as a UVM environment where each job has its own component.

```mermaid
flowchart LR
    SEQ["Sequences<br/>basic, corner, random"] --> SQR[Sequencer]
    SQR --> DRV[Driver]
    DRV -->|"clocking block cb"| IF["fifo_if<br/>interface"]
    IF <--> DUT["DUT: fifo"]
    IF -->|"clocking block mon_cb"| MON[Monitor]
    MON -->|analysis port| SCB["Scoreboard<br/>reference model"]
    MON -->|analysis port| COV["Coverage<br/>covergroup"]
```

| Component | File | Role |
|---|---|---|
| Interface | `fifo_if.sv` | Groups the DUT signals, with two clocking blocks: `cb` for the driver and `mon_cb` (all inputs) for the monitor, which remove the race between the testbench and the DUT at the clock edge |
| Transaction | `fifo_item.sv` | One clock cycle of activity: `wr_en`, `rd_en`, `din`, plus the observed `dout`, `full`, `empty` |
| Driver | `fifo_driver.sv` | Applies a transaction to the signals through a virtual interface, one per cycle |
| Monitor | `fifo_monitor.sv` | Observes the signals, builds a transaction per cycle, and broadcasts it through an analysis port |
| Sequences | `fifo_base_seq.sv`, `fifo_wr_rd_seq.sv`, `fifo_corner_seq.sv`, `fifo_rand_seq.sv` | The scenarios (see below) |
| Scoreboard | `fifo_scoreboard.sv` | Keeps a software queue as a reference model and checks `dout` (one cycle after an accepted read), `full`, `empty` and their exclusivity on every cycle |
| Coverage | `fifo_coverage.sv` | Covergroup on the operations and the fill level, plus counters for the corner cases |
| Agent | `fifo_agent.sv` | Groups the sequencer, driver and monitor |
| Environment | `fifo_env.sv` | Contains the agent, scoreboard and coverage, and connects the monitor to the last two |
| Test | `fifo_test.sv` | Runs the three sequences in order, and sets a watchdog timeout |
| Package | `fifo_pkg.sv` | Includes all the classes in dependency order |
| Top | `tb_top.sv` | Clock, reset, DUT, interface, and `run_test("fifo_test")` |

### Sequences

| Sequence | Scenario |
|---|---|
| `fifo_wr_rd_seq` | 8 writes, then 8 reads |
| `fifo_corner_seq` | Directed corner cases: read at empty (V9), write at full (V8), simultaneous operations at empty (V11), mid-level (V10) and full (V12), pointer wrap-around (V13) |
| `fifo_rand_seq` | Random traffic in alternating write-heavy and read-heavy phases, so the FIFO regularly reaches both full and empty |

### Scoreboard timing

The monitor samples all signals just before each clock edge. In one transaction, the requests (`wr_en`, `rd_en`, `din`) are the ones the DUT sees at that edge, `full` and `empty` describe the state before the edge, and `dout` is the result of the read accepted at the previous edge. The reference model applies the same acceptance rules (write if not full, read if not empty, both decided on the state before the edge) and compares `dout` in the next transaction.

---

## 5. How to run

The repository is not a Vivado project: create one and add the files.

**1. Add the sources**

- Design sources: `rtl/fifo.v`, `rtl/storage.v`, `rtl/address_status.v`
- Simulation sources (set `sim_1`): `uvm_tb/fifo_if.sv`, `uvm_tb/fifo_pkg.sv`, `uvm_tb/tb_top.sv`, and all the other `.sv` class files of `uvm_tb/`

Untick "Copy sources into project", so that edits to the repository files are the ones simulated.

**2. Mark the class files as headers.** They are compiled through `fifo_pkg.sv`, so they must not be compiled on their own:

```tcl
set_property file_type {Verilog Header} [get_files {fifo_item.sv fifo_driver.sv fifo_monitor.sv fifo_base_seq.sv fifo_wr_rd_seq.sv fifo_corner_seq.sv fifo_rand_seq.sv fifo_scoreboard.sv fifo_coverage.sv fifo_agent.sv fifo_env.sv fifo_test.sv}]
```

If the package cannot find them, add their folder to the include path:

```tcl
set_property include_dirs [list "<path-to-repo>/uvm_tb"] [get_filesets sim_1]
```

**3. Set the simulation top and enable UVM**

```tcl
set_property top tb_top [get_filesets sim_1]
set_property -name {xsim.compile.xvlog.more_options}   -value {-L uvm} -objects [get_filesets sim_1]
set_property -name {xsim.elaborate.xelab.more_options} -value {-L uvm} -objects [get_filesets sim_1]
```

The compile order must be `fifo_if.sv`, then `fifo_pkg.sv`, then `tb_top.sv`. `tb_top.sv` imports `fifo_pkg`, which is what makes Vivado include the package in the compile order.

**4. Enable code coverage (optional)**

```tcl
set_property -name {xsim.elaborate.coverage.type} -value {sbct}     -objects [get_filesets sim_1]
set_property -name {xsim.elaborate.coverage.dir}  -value {cov_db}   -objects [get_filesets sim_1]
set_property -name {xsim.elaborate.coverage.name} -value {fifo_cov} -objects [get_filesets sim_1]
```

**5. Run from a clean state**

```tcl
close_sim -force
reset_simulation -simset sim_1 -mode behavioral
launch_simulation
run all
```

The test ends by itself, and a 1 ms watchdog in `fifo_test.sv` stops a hung run.

**6. Export the coverage reports**

```tcl
write_xsim_coverage
export_xsim_coverage -cov_db_name fifo_cov -cov_db_dir cov_db -output_dir cov_report -open_html true
```

---

## 6. Results

### Simulation log

Printed at the end of the full run (the test ends at 19135 ns):

```text
UVM_INFO ... @ 19135000: reporter [TEST_DONE] 'run' phase is ready to proceed to the 'extract' phase
UVM_INFO ../../../../../uvm_tb/fifo_coverage.sv(82) @ 19135000: uvm_test_top.env.coverage [COV] Covergroup : 100.0 %
UVM_INFO ../../../../../uvm_tb/fifo_coverage.sv(83) @ 19135000: uvm_test_top.env.coverage [COV] ecriture au plein (V8, V12)  : 544
UVM_INFO ../../../../../uvm_tb/fifo_coverage.sv(84) @ 19135000: uvm_test_top.env.coverage [COV] lecture au vide   (V9, V11)  : 501
UVM_INFO ../../../../../uvm_tb/fifo_coverage.sv(85) @ 19135000: uvm_test_top.env.coverage [COV] simultane au vide     (V11)  : 107
UVM_INFO ../../../../../uvm_tb/fifo_coverage.sv(86) @ 19135000: uvm_test_top.env.coverage [COV] simultane intermediaire (V10): 88
UVM_INFO ../../../../../uvm_tb/fifo_coverage.sv(87) @ 19135000: uvm_test_top.env.coverage [COV] simultane au plein    (V12)  : 98
UVM_INFO ../../../../../uvm_tb/fifo_coverage.sv(89) @ 19135000: uvm_test_top.env.coverage [COV] ecritures acceptees au total : 434 (tours : 54)
UVM_INFO ../../../../../uvm_tb/fifo_scoreboard.sv(91) @ 19135000: uvm_test_top.env.scoreboard [SCB] PASS : 4258 verifications, 0 erreur

--- UVM Report Summary ---
** Report counts by severity
UVM_INFO :   12
UVM_WARNING :    0
UVM_ERROR :    0
UVM_FATAL :    0
```

The full log is in [`logs/simulate.log`](logs/simulate.log).

**[ADD LOG, OPTIONAL: a second block with the compile or elaboration output, or delete this line.]**

### Waveforms

![Fill and drain](images/waveform_fill_drain.png)

*Caption: the FIFO fills to 8 words (`full` rises after the 8th write), then drains in order, with `dout` valid one cycle after each accepted read.*

### Functional coverage

The coverage component samples the fill level and the requested operations on every cycle. The cross of write, read and fill level (empty, mid, full) has 12 bins, and the coverage component reports 100% of its bins in the full run. The counters in the log show that each corner case was reached many times.

![Fill and drain](images/functionalCoverage.png)


### Code coverage

Statement and branch coverage are both 100% on the three RTL modules (`fifo`, `storage`, `address_status`), and condition coverage is 100% on `address_status`.


![Fill and drain](images/codeCoverage.png)

> The global summary of the simulator averages every elaborated module, including the testbench, the UVM library and Vivado's own `glbl` module, so its branch and toggle scores are lower and do not describe the FIFO. Toggle coverage is not used as evidence here, because the tool reported no toggle points in `address_status`.

---

## 7. Limitations and next steps

- **Reset in the middle of a test (V2) is not covered.** The reset only happens at the start (the branch `if (!rst_n)` is true only for the two initial reset cycles). The scoreboard has a `reset_model()` function that is not connected yet.
- **No fault injection yet.** Breaking the RTL on purpose, for example by removing `~full` from `wr_valid`, and confirming that the scoreboard reports errors would show that the checker can fail. A passing run only means that nothing wrong was seen.
- **No SVA assertions.** An assertion in `fifo_if.sv` for V15 (`full` and `empty` never both 1) would add an independent check on the real signals.
- `dout` is undefined between reset and the first accepted read, so it is never checked there.
- Single clock domain, and no overflow or underflow flags, as the interface does not include them.

---

## 8. Repository structure

```text
.
├── rtl/
│   ├── fifo.v
│   ├── storage.v
│   └── address_status.v
├── tb_verilog/
│   └── testbench.v            first, basic Verilog testbench
├── uvm_tb/
│   ├── fifo_if.sv
│   ├── fifo_item.sv
│   ├── fifo_driver.sv
│   ├── fifo_monitor.sv
│   ├── fifo_base_seq.sv
│   ├── fifo_wr_rd_seq.sv
│   ├── fifo_corner_seq.sv
│   ├── fifo_rand_seq.sv
│   ├── fifo_scoreboard.sv
│   ├── fifo_coverage.sv
│   ├── fifo_agent.sv
│   ├── fifo_env.sv
│   ├── fifo_test.sv
│   ├── fifo_pkg.sv
│   └── tb_top.sv
├── images/                    screenshots used in this README
├── logs/
│   └── simulate.log
└── README.md
```

