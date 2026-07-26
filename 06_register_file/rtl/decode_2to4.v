// decoder_2to4.v — 2-to-4 Binary Decoder
// Purpose: Takes a 2-bit select input and activates exactly one of four outputs
//   (one-hot encoding). Default output is 4'b0000 for safety.
// Inputs:  select[1:0] = 2-bit binary address (0…3)
// Outputs: out[3:0] = 4-bit one-hot output (bit N is high when select==N)
// Atlas role: Drives write-enables of the 4 registers inside the register file.
module decoder_2to4(
    input  wire [1:0] select,
    output reg  [3:0] out
);

always @(*) begin
    out = 4'b0000;          // Default: all outputs low (prevents unintended latches)
    case (select)
        2'b00:   out = 4'b0001;
        2'b01:   out = 4'b0010;
        2'b10:   out = 4'b0100;
        2'b11:   out = 4'b1000;
        default: out = 4'b0000;
    endcase
end
endmodule
