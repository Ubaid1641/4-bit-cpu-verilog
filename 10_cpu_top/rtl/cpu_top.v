// cpu_top.v — Top-Level CPU Integration / All-Module Wrapper
// Purpose: Instantiates every Project Atlas sub-module and wires them together
//   into one working 4-bit CPU. The instruction fetch → decode → execute flow
//   is visible directly in the port maps below.
// Inputs:  clk = main clock; rst = active-high async reset
// Outputs: (All internal nets; probes from testbenches watch everything here)
// Atlas role: The final "puzzle board" where every learning module comes together.
module cpu_top(
    input  wire clk,
    input  wire rst
);

    // ---- Instruction fetch ----
    wire [3:0] pc_out;
    wire [7:0] instruction;
    wire [3:0] opcode;
    wire [1:0] dest_reg;
    wire [1:0] src_reg;

    // ---- Control unit outputs ----
    wire       reg_write_enable;
    wire       mem_write_enable;
    wire [1:0] alu_ctrl;
    wire [1:0] pc_source_cu;
    wire       stack_push;
    wire       stack_pop;

    // ---- Datapath: register file + ALU + flags ----
    wire [3:0] reg_data_a;
    wire [3:0] reg_data_b;
    wire [3:0] alu_result;
    wire       zero_flag_raw;
    wire       zero_flag_stored;

    // ---- Memory / MMIO / peripherals ----
    wire       gpio_write_enable;
    wire       ram_we, ram_re, gpio_re, uart_we;
    wire       tx_busy;
    wire [3:0] ram_addr;
    wire [3:0] ram_data_in;
    wire [3:0] ram_data_out;
    wire [3:0] reg_file_data_in;
    wire [3:0] gpio_leds;

    // ---- Stack pointer & next-PC ----
    wire [3:0] sp;
    wire [3:0] next_pc_val;

    // --- Instruction word layout: [opcode 4b | dest 2b | src 2b] ---
    assign opcode   = instruction[7:4];
    assign dest_reg = instruction[3:2];
    assign src_reg  = instruction[1:0];

    // --- Memory read request: LOAD (0110) or POP (1011) trigger a RAM read ---
    wire is_read_op = (opcode == 4'b0110) || (opcode == 4'b1011);

    // ========================= MODULE INSTANTIATIONS =========================

    program_counter pc_inst(
        .clk(clk), .rst(rst),
        .next_pc(next_pc_val),
        .pc(pc_out)
    );

    instruction_memory rom_inst(
        .addr(pc_out),
        .instruction(instruction)
    );

    control_unit cu_inst(
        .opcode(opcode),
        .reg_write_enable(reg_write_enable),
        .mem_write_enable(mem_write_enable),
        .alu_ctrl(alu_ctrl),
        .pc_source(pc_source_cu),
        .stack_pop(stack_pop),
        .stack_push(stack_push)
    );

    register_file reg_file_inst(
        .clk(clk), .rst(rst),
        .write_enable_global(reg_write_enable),
        .write_addr(dest_reg),
        .data_in(reg_file_data_in),
        .read_addr_a(dest_reg),
        .data_out_a(reg_data_a),
        .read_addr_b(src_reg),
        .data_out_b(reg_data_b)
    );

    alu alu_inst(
        .a(reg_data_a),
        .b(reg_data_b),
        .opcode(alu_ctrl),
        .result(alu_result),
        .zero_flag(zero_flag_raw)
    );

    flags_register flags_inst(
        .clk(clk), .rst(rst),
        .zero_in(zero_flag_raw),
        .zero_out(zero_flag_stored)
    );

    gpio gpio_inst(
        .clk(clk),
        .rst(rst),
        .write_enable(gpio_write_enable),
        .data_in(ram_data_in),
        .leds(gpio_leds)
    );

    // --- RAM address mux: stack ops go through SP; normal ops use src reg ---
    assign ram_addr = stack_push ? sp : stack_pop ? (sp + 4'b0001) : reg_data_b;

    // --- RAM write-data mux: CALL writes (PC+1) return addr; PUSH writes src reg ---
    assign ram_data_in = (opcode == 4'b1100) ? (pc_out + 4'b0001) :
                         stack_push            ? reg_data_b :
                                                 reg_data_a;

    data_memory ram_inst(
        .clk(clk),
        .write_enable(ram_we),
        .addr(ram_addr),
        .data_in(ram_data_in),
        .data_out(ram_data_out)
    );

    stack_pointer sp_inst(
        .clk(clk),
        .rst(rst),
        .push(stack_push),
        .pop(stack_pop),
        .sp(sp)
    );

    mmio_decoder mmio_inst(
        .addr(ram_addr),
        .mem_write(mem_write_enable),
        .mem_read(is_read_op),
        .ram_we(ram_we),
        .ram_re(ram_re),
        .gpio_we(gpio_write_enable),
        .gpio_re(gpio_re),
        .uart_we(uart_we)
    );

    uart_tx uart_inst(
        .clk(clk),
        .rst(rst),
        .tx_start(uart_we),
        .tx_data(ram_data_in),
        .tx_out(),
        .tx_busy(tx_busy)
    );

    // --- Register-file write-data mux: LI -> {2'b00, src}; LOAD/POP -> RAM or GPIO; else ALU ---
    assign reg_file_data_in = (opcode == 4'b0101) ? {2'b00, src_reg} :
                              (opcode == 4'b0110 || opcode == 4'b1011) ?
                                  (ram_addr == 4'b1111 ? gpio_leds : ram_data_out) :
                              alu_result;

    // --- Jump target is encoded directly in the low 4 bits of the instruction ---
    wire [3:0] jump_addr = {dest_reg, src_reg};

    // --- Next-PC mux: RET loads from RAM; JMP/JZ load jump_addr (JZ guarded by zero flag); else PC+1 ---
    assign next_pc_val = (pc_source_cu == 2'b10) ? ram_data_out :
                         (pc_source_cu == 2'b01 && !(opcode == 4'b1001 && !zero_flag_stored)) ? jump_addr :
                         (pc_out + 4'b0001);

endmodule
