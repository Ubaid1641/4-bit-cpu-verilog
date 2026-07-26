 4-bit Educational CPU in Verilog 🖥️

> 
>
> A simulation-first, from-scratch computer system designed for one student

> and deliberately simple — no fancy patterns, no hidden abstractions.

---

## Table of Contents

1.  [What it Does](#what-it-does)
2.  [Project Structure](#project-structure) — the numbered learning sequence
3.  [Instruction Set (ISA)](#instruction-set-isa) — all 14 opcodes
4.  [Memory Map](#memory-map) — RAM + MMIO peripherals
5.  [How to Simulate](#how-to-simulate) — tested Icarus Verilog commands
6.  [Tools & Support Files](#tools--support-files)
7.  [Philosophy](#philosophy)

---

## What it Does

A tiny 4-bit CPU that executes a custom 8-bit instruction set:

- **4 general-purpose registers** (R0–R3, 4 bits each) with dual-port read.
- **ALU** with ADD / SUB / AND / OR and a registered zero flag for JZ.
- **16-word instruction ROM** + **16-word data RAM** (Harvard-style separation).
- **Stack** growing down from RAM address 0xF, with PUSH / POP / CALL / RET.
- **Memory-mapped I/O (MMIO):** write to `0xF` → LED GPIO; write to `0xE` → UART serial.
- **14 instructions** total: math, moves, branching, subroutines, and I/O.

The whole thing is wired together in [`10_cpu_top/rtl/cpu_top.v`](10_cpu_top/rtl/cpu_top.v).

---

## Project Structure

The numbered folders **01…16** are the recommended learning order — each one
builds on the modules in the previous step and is individually testable.

```
CPU_project/
├── 01_half_adder/              # Learn: what is a gate-level add?
│   ├── rtl/half_adder.v
│   └── tb/tb_half_adder.v
├── 02_full_adder/              # Learn: + carry-in cascading
│   ├── rtl/full_adder.v
│   └── tb/tb_full_adder.v
├── 03_four_bit_full_adder/     # Learn: ripple-carry (4× cascaded)
│   ├── rtl/four_bit_full_adder.v
│   └── tb/tb_4bit_full_adder.v
├── 04_four_bit_subtractor/     # Learn: two's complement = XOR + cin=1
│   ├── rtl/four_bit_subtractor.v   # (module name: adder_subtractor)
│   └── tb/tb_four_bit_subtractor.v
├── 05_alu/                     # Learn: ALU = math unit + logic mux
│   ├── rtl/alu.v
│   └── tb/tb_alu.v
├── 06_register_file/           # Learn: decoder + 4 regs + 2 muxes = RF
│   ├── rtl/decode_2to4.v, mux_4to1.v, register.v, register_file.v
│   └── tb/tb_register.v, tb_register_file.v
├── 07_program_counter/         # Learn: what does PC actually do?
│   └── rtl/program_counter.v
├── 08_instruction_memory/      # Learn: ROM = pre-loaded $initial block
│   ├── rtl/instruction_memory.v    # (loop-countdown demo program)
│   └── tb/tb_instruction_memory.v
├── 09_control_unit/            # Learn: opcode → every control signal
│   ├── rtl/control_unit.v
│   └── tb/tb_control_unit.v
├── 10_cpu_top/                 # Learn: wire it all together!
│   ├── rtl/cpu_top.v               # ← main integration module
│   ├── rtl/instruction_memory.v    # ← CPU-specific program (stack + RAM test)
│   └── tb/tb_top_cpu.v
├── 11_data_memory/             # Learn: synchronous write RAM
│   ├── rtl/data_memory.v
│   └── tb/tb_data_memory.v
├── 12_flags_register/          # Learn: JZ needs a REGISTERED zero flag
│   └── rtl/flag_registers.v        # (module name: flags_register)
├── 13_stack_pointer/           # Learn: PUSH=SP--, POP=SP++
│   ├── rtl/stack_pointer.v
│   └── tb/tb_stack_pointer.v
├── 14_mmio_decoder/            # Learn: same bus → RAM or peripheral?
│   └── rtl/mmio_decoder.v
├── 15_uart_tx/                 # Learn: serial transmit = shift reg + baud div
│   └── rtl/uart_tx.v
├── 16_gpio/                    # Learn: simplest possible MMIO peripheral
│   └── rtl/gpio.v
├── docs/                       # Diagrams / reference images
│   ├── register_file.dot
│   └── register_file.png
├── programs/                   # Assembly source files
│   ├── blink.asm
│   └── program.asm
├── tools/                      # Helper utilities
│   └── assembler.py
├── build/                      # (gitignored) shared build output dir
├── CHANGELOG.md                # Refactor log: formatting / bugs / comments
├── .gitignore
└── README.md                   # ← You are here
```

> **Industry convention used here:** inside each numbered learning folder,
> `rtl/` holds synthesizable Verilog and `tb/` holds the testbench that
> exercises it. If a learning step doesn't have its own testbench yet, the
> `tb/` subdir is simply omitted.

---

## Instruction Set (ISA)

**Instruction format (8 bits):**

```
bits:  [7 6 5 4] [3 2] [1 0]
field:   opcode   dest   src
```

- `opcode[3:0]` → goes straight to the control unit.
- `dest[1:0]` → which register (0–3) to write to (for R-type / LI).
- `src[1:0]` → second register operand OR immediate bits (for LI) OR
  jump-address low bits (for JMP / JZ / CALL).

**Full opcode table:**

| Opcode | Mnemonic | Description |
| :---:  | :---     | :---        |
| `0000` | **NOP**  | Do nothing for one cycle. |
| `0001` | **ADD**  | R[dest] ← R[dest] + R[src]  (sets zero flag) |
| `0010` | **SUB**  | R[dest] ← R[dest] − R[src]  (sets zero flag) |
| `0011` | **AND**  | R[dest] ← R[dest] & R[src]  (sets zero flag) |
| `0100` | **OR**   | R[dest] ← R[dest] \| R[src] (sets zero flag) |
| `0101` | **LI**   | R[dest] ← {2'b00, src}  → load 2-bit unsigned immediate. |
| `0110` | **LOAD** | R[dest] ← MEM[ R[src] ]  → read from RAM/GPIO address in R[src]. |
| `0111` | **STORE**| MEM[ R[src] ] ← R[dest]  → write R[dest] to address in R[src]. |
| `1000` | **JMP**  | PC ← {dest, src}  → unconditional 4-bit jump target. |
| `1001` | **JZ**   | If (zero_flag == 1) PC ← {dest, src}, else PC+1. |
| `1010` | **PUSH** | MEM[SP] ← R[src]; SP ← SP − 1  → push R[src] onto stack. |
| `1011` | **POP**  | SP ← SP + 1; R[dest] ← MEM[SP]  → pop into R[dest]. |
| `1100` | **CALL** | MEM[SP] ← PC+1; SP−−; PC ← {dest,src}  → push return addr, jump. |
| `1101` | **RET**  | SP++; PC ← MEM[SP]  → return from subroutine. |

Every signal mapping lives in [control_unit.v](09_control_unit/rtl/control_unit.v) —
case by case, no hidden microcode.

---

## Memory Map

The 4-bit data address bus (16 total addresses) is shared between RAM and
peripherals using the [MMIO decoder](14_mmio_decoder/rtl/mmio_decoder.v):

| Address | Target | Access |
| :---:   | :---   | :---   |
| `0x0`…`0xD` | **Data RAM** (14 words, also the stack storage) | Read / Write |
| `0xE`       | **UART TX** | Write-only → triggers 1 serial nibble transmission |
| `0xF`       | **GPIO (LEDs)** | Read + Write → STORE blinks LEDs, LOAD reads them back |

Stack convention: SP resets to `0xF`. First PUSH writes `MEM[0xF]` and
decrements SP to `0xE`. So stack grows **downward**, overlapping with high RAM.

---

## How to Simulate

All commands below have been tested with **Icarus Verilog 11+** + **VVP**.
Each one writes its compiled binary into the shared `build/` directory at
the repo root so no source folder gets polluted.

### Prerequisites

```bash
sudo apt-get install iverilog gtkwave          # Debian / Ubuntu
# or:  brew install icarus-verilog gtkwave      # macOS
```

### 1. Simulate the FULL CPU (most useful)

Runs the stack/memory demo program in `10_cpu_top/rtl/instruction_memory.v`:

```bash
cd /home/vboxuser/Desktop/VLSI/CPU_project

iverilog -Wall -o build/cpu_top \
    01_half_adder/rtl/half_adder.v \
    02_full_adder/rtl/full_adder.v \
    03_four_bit_full_adder/rtl/four_bit_full_adder.v \
    04_four_bit_subtractor/rtl/four_bit_subtractor.v \
    05_alu/rtl/alu.v \
    06_register_file/rtl/{decode_2to4,mux_4to1,register,register_file}.v \
    07_program_counter/rtl/program_counter.v \
    10_cpu_top/rtl/instruction_memory.v \
    09_control_unit/rtl/control_unit.v \
    11_data_memory/rtl/data_memory.v \
    12_flags_register/rtl/flag_registers.v \
    13_stack_pointer/rtl/stack_pointer.v \
    14_mmio_decoder/rtl/mmio_decoder.v \
    15_uart_tx/rtl/uart_tx.v \
    16_gpio/rtl/gpio.v \
    10_cpu_top/rtl/cpu_top.v \
    10_cpu_top/tb/tb_top_cpu.v

vvp build/cpu_top                          # run simulation
gtkwave build/cpu_with_uart.vcd &          # view waveforms
```

You should see the PC trace `0 → 1 → 2 → 3 → 4 → 5 → 6 → 7 → 8 → 9 → (halt on JMP 9)`.

### 2. Simulate an individual module (learning-step mode)

Example — just the ALU:

```bash
cd /home/vboxuser/Desktop/VLSI/CPU_project

iverilog -Wall -o build/alu \
    01_half_adder/rtl/half_adder.v \
    02_full_adder/rtl/full_adder.v \
    03_four_bit_full_adder/rtl/four_bit_full_adder.v \
    04_four_bit_subtractor/rtl/four_bit_subtractor.v \
    05_alu/rtl/alu.v \
    05_alu/tb/tb_alu.v

vvp build/alu
gtkwave build/alu.vcd &
```

Every other module follows the same pattern: `iverilog <deps in order> rtl/X.v tb/tb_X.v`.

---

## Tools & Support Files

| Path | Purpose |
| :--- | :--- |
| [tools/assembler.py](tools/assembler.py) | Tiny 2-pass assembler that turns `.asm` text into Verilog `mem[]` lines you can paste into `instruction_memory.v`. |
| [programs/blink.asm](programs/blink.asm) | Example GPIO blink program written in the custom assembly syntax. |
| [programs/program.asm](programs/program.asm) | Same program as the pre-loaded ROM in `10_cpu_top/rtl/instruction_memory.v` — useful for checking assembler output. |
| [docs/register_file.png](docs/register_file.png) | Hand-drawn diagram of how decoder + 4×register + 2×mux form the register file. |
| [CHANGELOG.md](CHANGELOG.md) | Itemized record of the code-structure refactor (formatting, bug fixes, folder restructure). |

---

## Philosophy

This project is intentionally **over-simple**. A real design would use:

- Generate blocks instead of 4 hand-instantiated full adders
- SystemVerilog interfaces, typed enums for opcodes, `package` imports
- Multi-level caches, branch predictors, pipelining

You won't find any of that here — **on purpose**. The goal is for one
student to be able to look at any file and say: *"I understand exactly what
every gate is doing, and I could have written this."*

Every learning step (01 → 16) builds on the last. Re-read them in order if
any piece feels unfamiliar. You built this line by line. You understand it.

> *Build instead of consume. Understand every component before integrating it.*
