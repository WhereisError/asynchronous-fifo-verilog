module fifo_mem #(
    parameter DATA_WIDTH = 8,
    parameter PTR_WIDTH  = 3
)(
    // Write interface
    input  wire                  wclk,
    input  wire                  w_en,
    input  wire [PTR_WIDTH:0]    b_wptr,
    input  wire [DATA_WIDTH-1:0] data_in,
    input  wire                  full,

    // Read interface
    input  wire                  rclk,
    input  wire                  r_en,
    input  wire [PTR_WIDTH:0]    b_rptr,
    input  wire                  empty,
    output reg  [DATA_WIDTH-1:0] data_out
);
    // FIFO depth = 2^PTR_WIDTH
    localparam DEPTH = (1 << PTR_WIDTH);

    // Storage array
    reg [DATA_WIDTH-1:0] fifo [0:DEPTH-1];


    // --------------------------------------------------------
    // Write operation
    // --------------------------------------------------------

    always @(posedge wclk) begin
        if (w_en && !full) begin
            fifo[b_wptr[PTR_WIDTH-1:0]] <= data_in;
        end
    end

    // --------------------------------------------------------
    // Read operation
    // --------------------------------------------------------
    always @(posedge rclk) begin
        if (r_en && !empty) begin
            data_out <= fifo[b_rptr[PTR_WIDTH-1:0]];
        end
    end
endmodule