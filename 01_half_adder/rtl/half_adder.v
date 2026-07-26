// half_adder.v — 1-bit Half Adder
// Purpose: Adds two 1-bit inputs to produce a 1-bit sum and a 1-bit carry-out.
// Inputs:  A, B = 1-bit operands
// Outputs: S = 1-bit sum, C = 1-bit carry-out
// Atlas role: The smallest arithmetic building block; reused to build full adders.
module half_adder(
    input  A,
    input  B,
    output S,
    output C
);
    assign S = A ^ B;
    assign C = A & B;
endmodule
