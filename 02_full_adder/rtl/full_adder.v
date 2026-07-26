// full_adder.v — 1-bit Full Adder
// Purpose: Adds two 1-bit inputs plus a carry-in, producing a 1-bit sum and carry-out.
// Inputs:  a, b = 1-bit operands; cin = 1-bit carry-in from previous stage
// Outputs: s = 1-bit sum; c = 1-bit carry-out to next stage
// Atlas role: Cascaded (4x) to build the 4-bit adder/subtractor inside the ALU.
module full_adder(
    input  a,
    input  b,
    input  cin,
    output s,
    output c
);
    wire temp_sum, carry1, carry2;

    half_adder ha1(
        .A(a),
        .B(b),
        .S(temp_sum),
        .C(carry1)
    );

    half_adder ha2(
        .A(cin),
        .B(temp_sum),
        .S(s),
        .C(carry2)
    );

    assign c = carry1 | carry2;
endmodule
