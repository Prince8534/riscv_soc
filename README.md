# riscv_soc

A bare-metal 32-bit RISC-V System-on-Chip (SoC) built around the **PicoRV32** (`RV32I`) processor core with a native valid/ready memory bus, 8 KB unified on-chip RAM, memory-mapped I/O peripherals (GPIO, UART TX/RX, and a 32-bit hardware timer), and a minimal cooperative two-task firmware demo simulated in Icarus Verilog.

## Key Features

- **CPU Core**: [PicoRV32](rtl/picorv32.v) (`RV32I` base integer ISA) instantiated in [`rtl/soc_top.v`](rtl/soc_top.v) with `ENABLE_IRQ = 1` (interrupt support enabled, `uart_rx_irq` wired to `irq[4]`, default `COMPRESSED_ISA = 0`, `ENABLE_MUL = 0`, `ENABLE_DIV = 0`).
- **Bus / Interconnect**: Native PicoRV32 valid/ready memory interface (`mem_valid`, `mem_instr`, `mem_ready`, `mem_addr`, `mem_wdata`, `mem_wstrb`, `mem_rdata`) with combinational address decoding and zero-wait-state completion (`mem_ready = mem_valid`).
- **Unified On-Chip Memory**: 8 KB (`2048 x 32-bit` words) RAM in [`rtl/ram.v`](rtl/ram.v) mapped at `0x0000_0000`–`0x0000_1FFF`, supporting byte-granular synchronous writes (`wstrb[3:0]`), asynchronous combinational reads, and `$readmemh("firmware/firmware.hex", mem)` initialization.
- **Integrated Peripherals**:
  - **GPIO** ([`rtl/gpio.v`](rtl/gpio.v)): 8-bit readable/writable output port (`gpio_pins[7:0]`).
  - **UART TX** ([`rtl/uart_tx.v`](rtl/uart_tx.v)): 8N1 serial transmitter configured by default for `CLK_FREQ = 10000000` Hz (10 MHz) and `BAUD = 115200` (`BIT_PERIOD = 86` clock cycles) with a status `busy` bit.
  - **UART RX** ([`rtl/uart_rx.v`](rtl/uart_rx.v)): 8N1 serial receiver (`CLK_FREQ = 10000000` Hz, `BAUD = 115200`) with a `rx_ready` flag that drives `uart_rx_irq` (`irq[4]`) and clears when accessed.
  - **Hardware Timer** ([`rtl/timer.v`](rtl/timer.v)): 32-bit free-running cycle up-counter that increments every `clk` cycle and can be read or preset via memory write.
- **Bare-Metal Firmware**: Minimal startup (`crt0.s`), linker script (`linker.ld`), and C firmware (`main.c`) implementing polling UART TX output and a cooperative two-task context switcher (`task0` / `task1` via `task_switch`).

## Architecture & Block Diagram

The top-level module [`soc_top`](rtl/soc_top.v) exposes `clk`, `resetn`, `uart_rx_pin`, `gpio_pins[7:0]`, and `uart_tx_pin`, and connects the PicoRV32 core to RAM and all peripherals through combinational address decoding and a read-data multiplexer:

```mermaid
flowchart LR
    CLK["clk / resetn"] --> CPU
    CLK --> PERIPHS

    subgraph soc_top["soc_top (rtl/soc_top.v)"]
        CPU["picorv32<br/>ENABLE_IRQ = 1<br/>RV32I"]
        DEC["Address Decoder &<br/>Read Multiplexer<br/>(mem_ready = mem_valid)"]

        CPU -- "mem_valid, mem_addr,<br/>mem_wdata, mem_wstrb" --> DEC
        DEC -- "mem_rdata, mem_ready" --> CPU

        subgraph PERIPHS["Memory & Peripherals"]
            RAM["ram_inst (ram)<br/>0x0000_0000 - 0x0000_1FFF<br/>8 KB (2048 x 32-bit)"]
            GPIO["gpio_inst (gpio)<br/>0x4000_0000"]
            UTX["uart_tx_inst (uart_tx)<br/>0x4000_0004 - 0x4000_0008"]
            TMR["timer_inst (timer)<br/>0x4000_000C"]
            URX["uart_rx_inst (uart_rx)<br/>0x4000_0010"]
        end

        DEC -- "ram_sel" --> RAM
        DEC -- "gpio_sel" --> GPIO
        DEC -- "uart_tx_sel" --> UTX
        DEC -- "timer_sel" --> TMR
        DEC -- "uart_rx_sel" --> URX

        URX -- "uart_rx_irq -> irq[4]" --> CPU
    end

    GPIO --> GPINS["gpio_pins[7:0] (out)"]
    UTX --> TXPIN["uart_tx_pin (out)"]
    RXPIN["uart_rx_pin (in)"] --> URX
```

## Repository Structure

```text
riscv_soc/
├── .gitignore                  # Ignores simulation outputs (*.vcd, *.out) and firmware binaries (*.elf, *.bin, *.hex)
├── firmware/
│   ├── bin2hex.py              # Converts firmware/firmware.bin into 32-bit little-endian hex words on stdout
│   ├── crt0.s                  # Entry point (_start), stack init (sp = 8192), calls main, and defines task_switch
│   ├── task_switch.s           # Standalone assembly copy of task_switch (callee-saved register context switch)
│   ├── linker.ld               # Links .text, .rodata, .data, and .bss into 8 KB RAM at 0x00000000
│   ├── main.c                  # Cooperative two-task scheduler ("Wrapper RTOS") printing '0'/'1' over UART TX
│   └── firmware.dis            # Disassembly listing (elf32-littleriscv) of an earlier firmware build
├── rtl/
│   ├── picorv32.v              # PicoRV32 RISC-V CPU core (upstream Claire Xenia Wolf implementation)
│   ├── soc_top.v               # Top-level SoC module: address decoding, bus mux, IRQ wiring, peripheral instances
│   ├── ram.v                   # 8 KB synchronous-write, asynchronous-read RAM preloaded from firmware/firmware.hex
│   ├── gpio.v                  # 8-bit memory-mapped GPIO output register
│   ├── uart_tx.v               # 8N1 UART transmitter (10 MHz clock, 115200 baud default)
│   ├── uart_rx.v               # 8N1 UART receiver with rx_ready status bit and IRQ output
│   └── timer.v                 # 32-bit free-running cycle counter
└── sim/
    ├── tb_soc.v                # Full SoC testbench (10 MHz clock, UART TX monitor, VCD dump to sim/soc_waveform.vcd)
    └── tb_test.v               # Minimal clock/reset sanity testbench (VCD dump to sim/waveform.vcd)
```

## Memory Map & Peripherals

Address decoding is defined in [`rtl/soc_top.v`](rtl/soc_top.v) and matched by [`firmware/linker.ld`](firmware/linker.ld) and [`firmware/main.c`](firmware/main.c):

| Subsystem / Register | Base Address | Address Range | Access | Description |
| :--- | :--- | :--- | :--- | :--- |
| **On-Chip RAM** (`ram_inst`) | `0x0000_0000` | `0x0000_0000` – `0x0000_1FFF` | R/W/X | 8 KB unified instruction & data RAM (`mem_addr[12:2]`). Stack starts at `0x0000_2000` (`8192`). |
| **GPIO Data** (`gpio_inst`) | `0x4000_0000` | `0x4000_0000` | R/W | Bits `[7:0]` drive/read `gpio_pins[7:0]`; bits `[31:8]` read as `0`. Reset value `0x00`. |
| **UART TX Data** (`uart_tx_inst`) | `0x4000_0004` | `0x4000_0004` | W (R=`0`) | Writing `wdata[7:0]` starts 8N1 serial transmission when `busy == 0`. Reads return `0x0000_0000`. |
| **UART TX Status** (`uart_tx_inst`) | `0x4000_0008` | `0x4000_0008` | R | Bit `[0]` is `busy` (`1` while transmitting, `0` when idle); bits `[31:1]` read as `0`. |
| **Timer Counter** (`timer_inst`) | `0x4000_000C` | `0x4000_000C` | R/W | 32-bit counter incrementing every `clk` cycle. Writing loads `counter <= wdata`. |
| **UART RX Data / Status** (`uart_rx_inst`) | `0x4000_0010` | `0x4000_0010` | R | Bits `[7:0]` = `rx_data`, bit `[8]` = `rx_ready` (also drives `irq[4]`). Any valid access clears `rx_ready`. |

Unmapped addresses return `0x0000_0000` on read while still asserting `mem_ready`.

## Prerequisites & Toolchain

No `Makefile` is present in the repository; the tools below are referenced directly by existing source files and generated artifacts:

- **Icarus Verilog (`iverilog` / `vvp`)**: Used to compile and run the Verilog testbenches (existing [`sim/soc_sim.out`](sim/soc_sim.out) and [`sim/tb_test.out`](sim/tb_test.out) were generated by `vvp` / Icarus Verilog `12.0 (stable)`).
- **RISC-V GNU Toolchain (`elf32-littleriscv`)**: GCC + `objcopy` targeting `rv32i` / `ilp32` (such as `riscv32-unknown-elf-gcc` or `riscv64-unknown-elf-gcc` with `-march=rv32i -mabi=ilp32`; the existing `firmware/firmware.elf` carries `GCC: (13.2.0-11ubuntu1+12) 13.2.0`).
- **Python 3**: Required to run [`firmware/bin2hex.py`](firmware/bin2hex.py) when regenerating `firmware/firmware.hex`.
- **VCD Waveform Viewer (optional)**: Any VCD viewer (such as GTKWave) to inspect `sim/soc_waveform.vcd` or `sim/waveform.vcd`.

## Getting Started (Build & Simulation)

> **Important:** Run all commands from the **repository root** (`riscv_soc/`). Both [`rtl/ram.v`](rtl/ram.v) (`$readmemh("firmware/firmware.hex", mem)`) and [`firmware/bin2hex.py`](firmware/bin2hex.py) (`open("firmware/firmware.bin", "rb")`), as well as the testbench `$dumpfile` calls, use paths relative to the repository root.

### 1. Clone the Repository

```bash
git clone https://github.com/Prince8534/riscv_soc.git
cd riscv_soc
```

### 2. Compile the Firmware

[`firmware/crt0.s`](firmware/crt0.s) already defines `task_switch` alongside `_start`, so compile `firmware/crt0.s` and `firmware/main.c` together (do not link `firmware/task_switch.s` at the same time, as it defines the same global symbol). Using a `riscv32-unknown-elf-` toolchain (or `riscv64-unknown-elf-` with the same `-march=rv32i -mabi=ilp32` flags):

```bash
riscv32-unknown-elf-gcc -march=rv32i -mabi=ilp32 -nostdlib -ffreestanding \
    -T firmware/linker.ld -o firmware/firmware.elf \
    firmware/crt0.s firmware/main.c

riscv32-unknown-elf-objcopy -O binary firmware/firmware.elf firmware/firmware.bin
python3 firmware/bin2hex.py > firmware/firmware.hex
```

### 3. Run RTL Simulation

Compile all RTL sources and the SoC testbench with Icarus Verilog, then run with `vvp`:

```bash
iverilog -o sim/soc_sim.out \
    rtl/picorv32.v rtl/soc_top.v rtl/ram.v rtl/gpio.v \
    rtl/timer.v rtl/uart_tx.v rtl/uart_rx.v sim/tb_soc.v

vvp sim/soc_sim.out
```

[`sim/tb_soc.v`](sim/tb_soc.v) drives a 10 MHz clock (`always #50 clk = ~clk;` at `1ns / 1ps` timescale), releases `resetn` at `#500`, decodes serial frames on `uart_tx_pin` (`BIT_PERIOD = 8680` ns), and prints the firmware's UART output to stdout (`Booting Wrapper RTOS...`, `[T0]0[T1]10101...`) while writing `sim/soc_waveform.vcd` until `#15000000000`.

To run the minimal clock/reset testbench [`sim/tb_test.v`](sim/tb_test.v) (`sim/waveform.vcd`):

```bash
iverilog -o sim/tb_test.out sim/tb_test.v
vvp sim/tb_test.out
```

### 4. View Waveforms

Open the generated VCD file in a waveform viewer (for example, GTKWave):

```bash
gtkwave sim/soc_waveform.vcd
```

## Author

- **Prince8534** ([Prince8534/riscv_soc](https://github.com/Prince8534/riscv_soc))
- CPU core [`rtl/picorv32.v`](rtl/picorv32.v): PicoRV32 by Claire Xenia Wolf (`Copyright (C) 2015 Claire Xenia Wolf <claire@yosyshq.com>`), licensed under the ISC-style permission notice in the file header.
