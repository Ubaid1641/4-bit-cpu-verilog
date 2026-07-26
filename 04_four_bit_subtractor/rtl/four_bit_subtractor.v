// four_bit_subtractor.v — 4-bit Adder/Subtractor
// Purpose: Adds or subtracts two 4-bit numbers based on a `sub` control signal.
//   sub=0: result = a + b    sub=1: result = a - b (uses two's complement)
// Inputs:  a[3:0], b[3:0] = 4-bit operands; sub = 1-bit mode select
// Outputs: sum[3:0] = 4-bit result; cout = 1-bit carry/borrow flag
// Atlas role: Performs ADD (opcode 0001) and SUB (opcode 0010) inside the ALU.
module adder_subtractor(
    input  [3:0] a,
    input  [3:0] b,
    input        sub,
    output [3:0] sum,
    output       cout
);

    wire [3:0] b_modified;

    // XOR with `sub` conditionally inverts b: sub=1 → ~b  (two's complement step 1)
    assign b_modified = b ^ {4{sub}};

    // Feed `sub` as cin: sub=1 adds +1 to ~b, completing two's complement (step 2)
    four_bit_full_adder our_adder(
        .a(a),
        .b(b_modified),
        .cin(sub),
        .sum(sum),
        .cout(cout)
    );
endmodule
