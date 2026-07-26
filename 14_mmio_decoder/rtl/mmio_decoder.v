// mmio_decoder.v — 4-bit Address / Memory-Mapped I/O Decoder
// Purpose: Splits a single bus-level mem_read / mem_write into separate
//   per-peripheral read & write enables based on the 4-bit address.
//   Memory map: 0x0–0xD = RAM, 0xE = UART TX, 0xF = GPIO (LEDs).
// Inputs:  addr[3:0] = bus address from cpu_top; mem_write, mem_read = bus-level strobes
// Outputs: ram_we, ram_re   — RAM read/write (addr < 0xE)
//          gpio_we, gpio_re — GPIO peripheral (addr == 0xF)
//          uart_we          — UART TX trigger (addr == 0xE, writes only)
// Atlas role: Glue logic that lets STORE 0xF hit the LEDs while STORE 0x3 hits RAM.
module mmio_decoder(
    input  wire [3:0] addr,
    input  wire       mem_write,
    input  wire       mem_read,
    output wire       ram_we,
    output wire       ram_re,
    output wire       gpio_we,
    output wire       gpio_re,
    output wire       uart_we
);
    // RAM covers addresses 0x0 through 0xD inclusive
    assign ram_we  = mem_write & (addr <  4'b1110);
    assign ram_re  = mem_read  & (addr <  4'b1110);

    // UART TX is write-only at address 0xE
    assign uart_we = mem_write & (addr == 4'b1110);

    // GPIO (LEDs) lives at address 0xF
    assign gpio_we = mem_write & (addr == 4'b1111);
    assign gpio_re = mem_read  & (addr == 4'b1111);
endmodule
