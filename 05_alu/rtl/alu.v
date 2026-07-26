// alu.v — 4-bit Arithmetic Logic Unit
// Purpose: Computes one of four operations (ADD, SUB, AND, OR) on two 4-bit inputs
//   and drives the zero flag when the result is 0x0.
// Inputs:  a[3:0], b[3:0] = 4-bit operands from register file
//          opcode[1:0] = 2-bit op select (00=ADD, 01=SUB, 10=AND, 11=OR)
// Outputs: result[3:0] = 4-bit computed value; zero_flag = result==4'b0000
// Atlas role: The execution heart of the CPU; driven by alu_ctrl from the control unit.
module alu(
    input  [3:0] a,
    input  [3:0] b,
    input  [1:0] opcode,
    output reg [3:0] result,
    output     zero_flag
);
    wire [3:0] math_result;
    wire       math_cout;

    // Subtraction shares the same hardware as addition; opcode's LSB selects the mode
    wire sub_ctrl = opcode[0];

    adder_subtractor math_unit(
        .a(a),
        .b(b),
        .sub(sub_ctrl),
        .sum(math_result),
        .cout(math_cout)
    );

    always @(*) begin
        case (opcode)
            2'b00:   result = math_result;   // ADD
            2'b01:   result = math_result;   // SUB  (math_unit is in subtract mode)
            2'b10:   result = a & b;         // AND
            2'b11:   result = a | b;         // OR
            default: result = 4'b0000;
        endcase
    end

    assign zero_flag = (result == 4'b0000);
endmodule
