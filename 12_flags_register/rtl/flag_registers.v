// flags_register.v — 1-bit Zero Flag Register
// Purpose: Captures the ALU's zero_flag output each cycle so the control unit
//   can evaluate conditional jumps (JZ) on the previous instruction's result.
// Inputs:  clk = rising-edge clock; rst = active-high async reset;
//          zero_in = raw zero flag from the ALU this cycle
// Outputs: zero_out = registered zero flag usable on the next cycle
// Atlas role: Bridges the gap between ALU computation (cycle N) and JZ evaluation (cycle N+1).
module flags_register(
    input  wire clk,
    input  wire rst,
    input  wire zero_in,
    output reg  zero_out
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        zero_out <= 1'b0;
    end
    else begin
        zero_out <= zero_in;
    end
end
endmodule
