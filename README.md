# Asynchronous FIFO in Verilog (Dual-Clock CDC)

A parameterized, synthesizable **Asynchronous FIFO** implemented in Verilog-2001, designed for safe **Clock Domain Crossing (CDC)** between independent write (`wclk`) and read (`rclk`) clock domains.

## Architecture

![Asynchronous FIFO Architecture](docs/async_fifo_architecture.png)

*Architecture reference: Based on the dual-clock Gray-code pointer design popularized by Clifford E. Cummings (SNUG 2002) and illustrated via VLSI Verify.*

### Key Design Features
- **Gray-Code Pointer Synchronization:** Uses `(PTR_WIDTH + 1)`-bit Gray-coded pointers (`g_wptr`, `g_rptr`) across 2-Flip-Flop CDC synchronizers (`(* ASYNC_REG = "TRUE" *)`) so at most 1 bit transitions per clock boundary crossing.
- **Extra-MSB Lap Bit Flag Logic:**
  - `empty`: Synchronized write Gray pointer equals next read Gray pointer.
  - `full`: Top two MSBs of next write Gray pointer are inverted relative to synchronized read Gray pointer, with lower bits equal.
- **Safe Reset Synchronization:** Dedicated `reset_synchronizer` per clock domain implements **asynchronous assertion, synchronous de-assertion** to prevent Recovery/Removal metastability.
- **BRAM / SRAM Inference Ready:** `fifo_mem` uses separate synchronous `wclk` and `rclk` blocks with no reset on memory cells or `data_out`, allowing direct Block RAM inference in Vivado/ASIC tools.

## Directory Structure

```text
├── docs/                  # Architecture & waveform diagrams
├── rtl/                   # Modular Verilog RTL source files
│   ├── async_fifo.v       # Top-level module
│   ├── reset_synchronizer.v
│   ├── synchronizer.v
│   ├── wptr_handler.v
│   ├── rptr_handler.v
│   └── fifo_mem.v
└── tb/
    └── tb_async_fifo.v    # Self-checking dual-clock testbench