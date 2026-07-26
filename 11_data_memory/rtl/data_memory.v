// data_memory.v — 16-word × 4-bit Synchronous RAM / Data Memory
// Purpose: Stores general data. Also doubles as stack storage (SP grows down
//   from 0xF) and is memory-mapped so that top addresses hit peripherals.
// Inputs:  clk = rising-edge write clock; write_enable = synchronous WE;
//          addr[3:0] = 4-bit address; data_in[3:0] = value to store
// Outputs: data_out[3:0] = value at addr (combinational read)
// Atlas role: RAM + stack backing store; top 2 addresses route to UART/GPIO via mmio_decoder.
module data_memory(
    input  wire       clk,
    input  wire       write_enable,
    input  wire [3:0] addr,
    input  wire [3:0] data_in,
    output wire [3:0] data_out
);
    reg [3:0] ram [0:15];

    initial begin
        ram[0] = 4'b1111;
        ram[1] = 4'b1010;
        ram[2] = 4'b0101;
    end

    always @(posedge clk) begin
        if (write_enable) begin
            ram[addr] <= data_in;
        end
    end

    assign data_out = ram[addr];
endmodule
