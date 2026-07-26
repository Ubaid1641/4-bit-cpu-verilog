// uart_tx.v — 4-bit UART Transmitter (6-bit frame: start + 4 data + stop)
// Purpose: Sends a 4-bit nibble out over a single wire (tx_out) using a very
//   simple, reduced UART frame: [start=0][d0][d1][d2][d3][stop=1].
//   BAUD_MAX controls the bit-time divider (4 clock ticks per bit).
// Inputs:  clk, rst; tx_start = 1-cycle pulse to begin a send;
//          tx_data[3:0] = nibble to transmit
// Outputs: tx_out = serial output wire; tx_busy = high during a frame
// Atlas role: Memory-mapped output at addr 0xE — STORE to 0xE sends a nibble serially.
module uart_tx(
    input  wire       clk,
    input  wire       rst,
    input  wire       tx_start,
    input  wire [3:0] tx_data,
    output reg        tx_out,
    output reg        tx_busy
);

    reg [2:0] bit_index;
    reg [5:0] shift_reg;
    reg [3:0] baud_count;

    // Each bit lasts BAUD_MAX+1 clock cycles (divider for simulation-friendly baud rate)
    localparam BAUD_MAX = 4'd4;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            tx_out     <= 1'b1;   // Idle line is HIGH
            tx_busy    <= 1'b0;
            bit_index  <= 3'd0;
            shift_reg  <= 6'b0;
            baud_count <= 4'd0;
        end
        else if (tx_start && !tx_busy) begin
            // Latch the frame: {stop_bit, data[3], data[2], data[1], data[0], start_bit}
            shift_reg  <= {1'b1, tx_data, 1'b0};
            tx_out     <= 1'b0;   // Send start bit immediately
            tx_busy    <= 1'b1;
            bit_index  <= 3'd0;
            baud_count <= 4'd0;
        end
        else if (tx_busy) begin
            if (baud_count == BAUD_MAX) begin
                baud_count <= 4'd0;
                if (bit_index == 3'd5) begin
                    // All 6 frame bits (start + 4 data + stop) have been shifted
                    tx_busy <= 1'b0;
                    tx_out  <= 1'b1;   // Return line to idle
                end
                else begin
                    // Shift right: the LSB of shift_reg is the bit currently going out
                    bit_index <= bit_index + 3'd1;
                    shift_reg <= {1'b1, shift_reg[5:1]};
                    tx_out    <= shift_reg[1];
                end
            end
            else begin
                baud_count <= baud_count + 4'd1;
            end
        end
    end

    // Debug print: fires once per completed transmission
    always @(negedge tx_busy) begin
        if (tx_busy)
            $display("[UART TX] Sent: 4'b%b (hex: %h)", tx_data, tx_data);
    end

endmodule
