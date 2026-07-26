// gpio.v — 4-bit GPIO Output Port (LEDs)
// Purpose: Memory-mapped output register at address 0xF. Captures data_in when
//   write_enable is pulsed on the correct MMIO address; drives leds continuously.
// Inputs:  clk = rising-edge clock; rst = active-high async reset;
//          write_enable = WE strobe from mmio_decoder's gpio_we line
//          data_in[3:0] = 4-bit value from the CPU's store data path
// Outputs: leds[3:0] = registered 4-bit output (board LEDs / sim probe)
// Atlas role: The simplest I/O peripheral — STORE to addr 0xF blinks the LEDs.
module gpio(
    input  wire       clk,
    input  wire       rst,
    input  wire       write_enable,
    input  wire [3:0] data_in,
    output reg  [3:0] leds
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            leds <= 4'b0000;
        end
        else if (write_enable) begin
            leds <= data_in;
        end
    end
endmodule
