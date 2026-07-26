// stack_pointer.v — 4-bit Stack Pointer Register
// Purpose: Tracks the current top-of-stack address inside RAM.
//   Reset value 0xF means the first PUSH goes to 0xF then SP decrements to 0xE.
//   On PUSH: SP--    On POP: SP++
// Inputs:  clk = rising-edge clock; rst = active-high async reset;
//          push, pop = one-hot controls from the control unit
// Outputs: sp[3:0] = current stack pointer (address in RAM)
// Atlas role: Enables PUSH/POP/CALL/RET stack operations in the instruction set.
module stack_pointer(
    input  wire       clk,
    input  wire       rst,
    input  wire       push,
    input  wire       pop,
    output reg  [3:0] sp
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        sp <= 4'b1111;
    end
    else if (push == 1'b1) begin
        sp <= sp - 1;
    end
    else if (pop == 1'b1) begin
        sp <= sp + 1;
    end
end

endmodule
