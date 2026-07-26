// mux_4to1.v — 4-to-1 Multiplexer (4-bit data path)
// Purpose: Selects one of four 4-bit inputs to forward to the output.
// Inputs:  in0…in3 = four 4-bit data choices
//          select[1:0] = 2-bit select (0→in0, 1→in1, 2→in2, 3→in3)
// Outputs: out[3:0] = the selected 4-bit value
// Atlas role: Two copies read both output ports of the 4-register register file.
module mux_4to1(
    input  wire [3:0] in0,
    input  wire [3:0] in1,
    input  wire [3:0] in2,
    input  wire [3:0] in3,
    input  wire [1:0] select,
    output reg  [3:0] out
);

always @(*) begin
    out = 4'b0000;          // Default output (prevents latches)
    case (select)
        2'b00:   out = in0;
        2'b01:   out = in1;
        2'b10:   out = in2;
        2'b11:   out = in3;
        default: out = 4'b0000;
    endcase
end
endmodule
