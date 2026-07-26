// register.v — 4-bit General-Purpose Register
// Purpose: Stores a 4-bit value on the rising clock edge when write-enable is high;
//   asynchronously resets to 0x0.
// Inputs:  clk = rising-edge clock; rst = active-high async reset;
//          we = 1-bit write-enable; data_in[3:0] = value to capture
// Outputs: data_out[3:0] = currently stored 4-bit value
// Atlas role: Four instances build the R0–R3 register bank inside register_file.
module register(
    input  wire       clk,
    input  wire       rst,
    input  wire       we,
    input  wire [3:0] data_in,
    output reg  [3:0] data_out
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        data_out <= 4'b0000;
    end
    else if (we) begin
        data_out <= data_in;
    end
end
endmodule
