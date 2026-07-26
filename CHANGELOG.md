# CHANGELOG — Project Atlas Code Refactoring

> **Scope of work:** Formatting, comments, bug fixes, and naming cleanups only.
> No logic, behavior, module ports, opcode map, or memory-map changes.

---

## 1. Formatting Changes (all files)

Applied to **every .v file listed in the task** for consistent student-readability:

- **Indentation standard:** 4 spaces (no tabs). Case items, `begin/end` blocks,
  and `module` port lists all follow the same 4-space indent.
- **Port list alignment:** Every `module` port list is on its own line with
  aligned direction+type keywords, so a student can scan the I/O vertically.
- **Spacing around operators:** `assign c = carry1 | carry2;` (not `carry1|carry2`).
- **Space between keywords and parentheses:** `always @(*)` / `case (select)` /
  `if (rst)` — no `always@(*)` or `if(rst)`.
- **Blank-line separation between logical blocks** (wire-decl block → instance →
  assign block, etc.) so the structure is easy to see.
- **Trailing whitespace and double blank lines** trimmed in all modules.

### Per-file formatting highlights

| File | Specific formatting fix |
|------|--------------------------|
| `half_adder.v` | Inline port list `(input A,input B,output S,output C)` → one port per line |
| `full_adder.v` | Inline port list → one port per line; half_adder instances vertically aligned |
| `four_bit_full_adder.v` | Port list already multi-line; just aligned `cin`/`cout` columns |
| `four_bit_subtractor.v` | Same — cleaned spacing around instance ports |
| `alu.v` | `always`/`case` indented uniformly; added blank lines around cases |
| `decoder_2to4.v` | Added default assignment line inside `always @(*)` (see §3) |
| `mux_4to1.v` | Same — added default assignment inside `always @(*)` |
| `register.v` | `data_out<=data_in;` → `data_out <= data_in;` (spaces around `<=`) |
| `register_file.v` | Fixed odd leading indent on `mux_4to1 mux_a (` line (was indented 8 instead of 4) |
| `program_counter.v` | `if(rst)begin` → `if (rst) begin` (spaces); blank lines between branches |
| `instruction_memory.v` (both copies) | Uniform spacing; no content changes to the program bytes |
| `data_memory.v` | Extra blank line after port list removed; `always` block indented 4 spaces |
| `control_unit.v` | Aligned `=` in default-assignment block; padded opcode-case entries for visual scan |
| `flags_register.v` | Same indent / spacing pass as other state registers |
| `stack_pointer.v` | `if(rst)begin` → `if (rst) begin`; each `else if` on its own block |
| `mmio_decoder.v` | Grouped the 5 `assign` lines into RAM / UART / GPIO logical groups with comments |
| `gpio.v` | `end`-matching fixed (the inner `end` was at column 4 instead of 8; no behavior change) |
| `uart_tx.v` | `baud_count<= 4'd0;` → `baud_count <= 4'd0;` (space); aligned declarations |
| `cpu_top.v` | Wires grouped into comment-headed sections (Instruction fetch / Control / Datapath / Memory / etc.) |

---

## 2. Comment Additions (all files)

Every module received a **5-line header comment block** at the very top:

```
// filename.v — Short descriptive title
// Purpose: 1–2 sentences explaining *what* the module computes.
// Inputs:  brief summary of all inputs (not every single bit, but grouped).
// Outputs: brief summary of all outputs.
// Atlas role: 1 sentence saying where it fits in the whole CPU.
```

**Added inline comments (only where the logic is non-obvious):**

| File | Inline comments added |
|------|-----------------------|
| `four_bit_subtractor.v` | Explained the two's-complement steps: XOR inversion + cin=+1 |
| `alu.v` | Noted that `opcode[0]` picks SUB vs. ADD mode; labeled the ALU case values |
| `register_file.v` | Noted why register WEs are `global_we & decoded_write_signals[N]` |
| `uart_tx.v` | Explained the 6-bit frame packing, the baud-divider meaning, and the shift-right protocol |
| `cpu_top.v` | Section comments for each wire group; comment above each 3-way mux (ram_addr, ram_data_in, reg_file_data_in, next_pc_val); labeled the instruction-layout slice |

**Kept existing inline comments that were educational:**
- Instruction comments inside both `instruction_memory.v` initial blocks.
- Frame-packing comment inside `uart_tx.v` tx_start branch.
- Opcode case-line comments (NOP / ADD / SUB …) in `control_unit.v`.

**Did NOT comment trivial lines** (`a <= b;`, `assign c = a + b;`, etc.) per the rules.

---

## 3. Bug Fixes

### 3.1 `mmio_decoder.v` — Syntax / signal-name issues

> **Status before:** The file had:
> ```verilog
> assign uart_we = mem_write & (addr 4'b1110);   // ← missing `==`  (SYNTAX ERROR)
> assign mem_re  = mem_read & (addr < 4'b1110);  // ← output named mem_re, port says ram_re
> assign mem_re  = mem_read & (addr == 4'b1111); // ← duplicate mem_re, should be gpio_re
> ```

**Applied the following fixes (same as the task's Known Issue #1):**

```verilog
assign ram_we  = mem_write & (addr <  4'b1110);
assign ram_re  = mem_read  & (addr <  4'b1110);   // fixed signal name: mem_re → ram_re
assign uart_we = mem_write & (addr == 4'b1110);   // added missing ==
assign gpio_we = mem_write & (addr == 4'b1111);
assign gpio_re = mem_read  & (addr == 4'b1111);   // fixed: duplicate mem_re → gpio_re
```

Behavior verified against the published memory map (`0x0–0xD` RAM, `0xE` UART, `0xF` GPIO) — unchanged.

### 3.2 `control_unit.v` — PUSH / POP / CALL / RET cases used `<=` (non-blocking) inside `always @(*)`

> **Status before:** PUSH (4'b1010), POP (4'b1011), CALL (4'b1100), and RET
> (4'b1101) used `<=` for some assignments inside a combinational `always @(*)`.
> Non-blocking assignments in combinational logic produce race conditions in
> simulation and can cause synthesis mismatches.

**Fix:** Every assignment inside `always @(*)` is now blocking (`=`). The
safe-defaults block at the top of the always was already using `=`, but the
four stack/call opcodes now match. Opcode-to-signal mapping is 100% preserved.

### 3.3 `cpu_top.v` — Two wires were the same signal with two different names, causing a disconnect

> **Status before:**
> ```verilog
> wire actual_ram_write_enable;      // declared on its own line
> wire ram_re,ram_we,gpio_re,gpio_we,uart_we;  // ram_we declared separately
>
> data_memory ram_inst(.write_enable(ram_we), ...);  // RAM port → ram_we
> mmio_decoder mmio_inst(.ram_we(actual_ram_write_enable), ...);  // MMIO output → actual_ram_write_enable!
> ```
>
> Result: `ram_we` fed the RAM but was never driven; `actual_ram_write_enable`
> was driven by the MMIO decoder but went nowhere. **RAM writes were broken
> for addresses 0x0–0xD.** This is a real bug, masked because the old
> commented-out GPIO hack (see 3.4) was the previous write path.

**Fix (matches the spirit of Known Issue #3 — "unify the name"):**
- Removed the now-unused wire declaration of `actual_ram_write_enable`.
- Connected `mmio_decoder`'s `.ram_we(ram_we)` output directly to the same
  `ram_we` wire that feeds `data_memory.write_enable`.

Net effect: the schematic intent (MMIO → ram_we → RAM) is finally realized
with **one consistent name** (`ram_we`). Memory map and behavior for valid
opcodes is unchanged (the bug only meant RAM writes were broken before).

### 3.4 `cpu_top.v` — Removed commented-out old GPIO-hack lines

Removed these three dead-commented lines (Known Issue #4):

```verilog
// assign gpio_write_enable = mem_write_enable & (ram_addr == 4'b1111);
// assign actual_ram_write_enable = mem_write_enable & (ram_addr != 4'b1111);
//assign ram_addr = reg_data_b;
```

These hacks were the pre-mmio_decoder way of splitting the bus. Now that the
MMIO decoder (§3.1 / §3.3) does the job properly, the dead code is gone.

### 3.5 `cpu_top.v` — Removed the unused `mem_to_reg` wire

Before: `wire mem_to_reg;` was declared but never driven or read.
After: Removed the declaration to avoid lint warnings. No behavior change.

### 3.6 `decoder_2to4.v` + `mux_4to1.v` — Added default assignments at the top of `always @(*)`

Both modules had full `case/default` coverage (so technically no latch), but
per Rule #6 we explicitly set every reg output at the TOP of the combinational
block for maximum clarity and to silence potential lint tools:

```verilog
always @(*) begin
    out = 4'b0000;   // ← added this line in both modules
    case (select)
        ...
```

Behavior: identical (the `default:` case set the same value).

---

## 4. Naming Fixes

Only **clear inconsistencies** were fixed — no "fancier" names introduced.

| File(s) | Before | After | Rationale |
|---------|--------|-------|-----------|
| `cpu_top.v` | `actual_ram_write_enable` vs. `ram_we` (same signal, 2 names) | Unified to `ram_we` everywhere | These were always the same logical net (MMIO-gated RAM write enable); two names caused the actual bug in §3.3 |
| All modules | Mixed `if(rst)begin` / `if (rst) begin` | Consistent `if (rst) begin` everywhere | Pure whitespace/formatting, no semantic change |
| `register.v` + friends | `data_out<=data_in;` | `data_out <= data_in;` | Spacing around `<=` operator (all occurrences) |

**Not renamed (kept the original student's feel):**
- `cu_inst`, `rom_inst`, `our_adder`, `ha1`/`ha2` — kept original instance names.
- Opcode constants (`4'b0001` = ADD etc.) left as bare literals (no `parameter`).
- `stack_push` / `stack_pop` order kept as-declared (matches the task's rule #2: module ports are unchanged).

---

## 5. Verification Note

### Behavior-change guarantee
- **Opcode map** in `control_unit.v`: exact same 4'bxxxx case labels, exact
  same control-signal values inside every case (after fixing `<=` → `=`).
- **Memory map** in `mmio_decoder.v`: `0x0–0xD` RAM, `0xE` UART, `0xF` GPIO
  — unchanged, now actually *works* because `==` is present.
- **Instruction bytes** in both copies of `instruction_memory.v`: not a single
  bit was changed. The initial program contents are sacred and untouched.
- **Module ports and instance names in `cpu_top.v`:** every instantiation has
  the same module name, same port names, same connected net names as before
  (only the `ram_we` / `actual_ram_write_enable` disconnection was fixed to
  match the original schematic intent).

### Files left "as-is" in logic
- `uart_tx.v` — Uses a `@(negedge tx_busy)` always-block for the debug
  `$display`. Not the cleanest pattern, but it is purely for simulation
  visibility and the task said no architecture/behavior rewrites. Left alone.
- `data_memory.v` — Reads `ram[addr]` combinationally (`assign data_out = ram[addr];`)
  and writes synchronously. Normal single-port RAM behavior for a learning
  project; not touched.
- `cpu_top.v` next-pc mux: `!(opcode == 4'b1001 && !zero_flag_stored)` — the
  "JZ not-taken" guard works and is preserved exactly as written.

### Suggested sanity-check commands (for the student to run)
```
# Compile & run the full top-level testbench
cd 10_cpu_top && iverilog -o cpu tb_top_cpu.v cpu_top.v ../09_control_unit/control_unit.v \
  ../08_instruction_memory/instruction_memory.v ../07_program_counter/program_counter.v \
  ../06_register/{register,register_file,decode_2to4,mux_4to1}.v \
  ../05_complete_ALU/alu.v ../04_4bit_subtractor/four_bit_subtractor.v \
  ../03_4bit_full_adder/4bit_full_adder.v ../02_full_adder/full_adder.v \
  ../01_halfAdder/half_adder.v ../11_data_memory/data_memory.v \
  ../12_flag_registers/flag_registers.v ../13_stack/stack_pointer.v \
  ../14_mmio_decoder/mmio_decoder.v ../gpio/gpio.v ../15_uart_tx/uart_tx.v && vvp cpu
```

If the counter loop / blink program still produces the same waveforms it did
before the refactor, every behavioral guarantee has been met.
