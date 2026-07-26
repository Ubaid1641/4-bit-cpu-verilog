// register_file.v — 4-word × 4-bit Dual-Port Register File
// Purpose: Holds 4 registers (R0–R3), each 4 bits wide. Supports simultaneous
//   writes (1 port) and reads (2 independent ports) driven by 2-bit addresses.
// Inputs:  clk, rst; write_enable_global, write_addr[1:0], data_in[3:0];
//          read_addr_a[1:0], read_addr_b[1:0]
// Outputs: data_out_a[3:0], data_out_b[3:0] = values read from registers
// Atlas role: The CPU's working storage; feeds the ALU operands and captures results.
module register_file(
    input  wire       clk,
    input  wire       rst,

    input  wire       write_enable_global,
    input  wire [1:0] write_addr,
    input  wire [3:0] data_in,

    input  wire [1:0] read_addr_a,
    output wire [3:0] data_out_a,

    input  wire [1:0] read_addr_b,
    output wire [3:0] data_out_b
);
    wire [3:0] reg_out_0, reg_out_1, reg_out_2, reg_out_3;
    wire [3:0] decoded_write_signals;

    decoder_2to4 decoder_inst(
        .select(write_addr),
        .out(decoded_write_signals)
    );

    // Each register only captures data when both global WE and its decoded line are high
    register reg0(.clk(clk), .rst(rst), .we(write_enable_global & decoded_write_signals[0]), .data_in(data_in), .data_out(reg_out_0));
    register reg1(.clk(clk), .rst(rst), .we(write_enable_global & decoded_write_signals[1]), .data_in(data_in), .data_out(reg_out_1));
    register reg2(.clk(clk), .rst(rst), .we(write_enable_global & decoded_write_signals[2]), .data_in(data_in), .data_out(reg_out_2));
    register reg3(.clk(clk), .rst(rst), .we(write_enable_global & decoded_write_signals[3]), .data_in(data_in), .data_out(reg_out_3));

    mux_4to1 mux_a(
        .in0(reg_out_0), .in1(reg_out_1), .in2(reg_out_2), .in3(reg_out_3),
        .select(read_addr_a),
        .out(data_out_a)
    );

    mux_4to1 mux_b(
        .in0(reg_out_0), .in1(reg_out_1), .in2(reg_out_2), .in3(reg_out_3),
        .select(read_addr_b),
        .out(data_out_b)
    );
endmodule
