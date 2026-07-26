// program_counter.v — 4-bit Program Counter
// Purpose: Holds the 4-bit address of the currently executing instruction and
//   advances to next_pc on each clock edge; asynchronously resets to 0x0.
// Inputs:  clk = rising-edge clock; rst = active-high async reset;
//          next_pc[3:0] = address to load next cycle
// Outputs: pc[3:0] = current instruction address sent to instruction_memory
// Atlas role: Sequences instruction fetch; steered by pc_source from the control unit.
module program_counter(
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] next_pc,
    output reg  [3:0] pc
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        pc <= 4'b0000;
    end
    else begin
        pc <= next_pc;
    end
end
endmodule
