module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter PTR_WIDTH  = 3
)(
    // Write Interface
    input  wire                  wclk,
    input  wire                  wrst_n,
    input  wire                  w_en,
    input  wire [DATA_WIDTH-1:0] data_in,
    output wire                  full,

    // Read Interface
    input  wire                  rclk,
    input  wire                  rrst_n,
    input  wire                  r_en,
    output wire [DATA_WIDTH-1:0] data_out,
    output wire                  empty
);

    // --------------------------------------------------------
    // Internal signals
    // --------------------------------------------------------

    wire [PTR_WIDTH:0] b_wptr;
    wire [PTR_WIDTH:0] b_rptr;

    wire [PTR_WIDTH:0] g_wptr;
    wire [PTR_WIDTH:0] g_rptr;

    wire [PTR_WIDTH:0] g_wptr_sync;
    wire [PTR_WIDTH:0] g_rptr_sync;

    wire wdomain_rst_n;
    wire rdomain_rst_n;


    // --------------------------------------------------------
    // Parameter validation (simulation only)
    // --------------------------------------------------------

    `ifndef SYNTHESIS
    initial begin
        if (PTR_WIDTH < 2 || DATA_WIDTH < 1) begin
            $display("ERROR: Invalid Async FIFO parameters.");
            $display("PTR_WIDTH must be >= 2.");
            $display("DATA_WIDTH must be >= 1.");
            $finish;
        end
    end
    `endif


    // --------------------------------------------------------
    // 1A. Write-domain reset synchronizer
    // --------------------------------------------------------

    reset_synchronizer u_wreset_sync (
        .clk       (wclk),
        .arst_n    (wrst_n),
        .srst_n    (wdomain_rst_n)
    );


    // --------------------------------------------------------
    // 1B. Read-domain reset synchronizer
    // --------------------------------------------------------

    reset_synchronizer u_rreset_sync (
        .clk       (rclk),
        .arst_n    (rrst_n),
        .srst_n    (rdomain_rst_n)
    );


    // --------------------------------------------------------
    // 2. Read Gray Pointer -> Write Clock Domain
    // --------------------------------------------------------

    synchronizer #(
        .WIDTH(PTR_WIDTH+1)
    ) u_sync_r2w (
        .clk   (wclk),
        .rst_n (wdomain_rst_n),
        .d_in  (g_rptr),
        .d_out (g_rptr_sync)
    );


    // --------------------------------------------------------
    // 3. Write Gray Pointer -> Read Clock Domain
    // --------------------------------------------------------

    synchronizer #(
        .WIDTH(PTR_WIDTH+1)
    ) u_sync_w2r (
        .clk   (rclk),
        .rst_n (rdomain_rst_n),
        .d_in  (g_wptr),
        .d_out (g_wptr_sync)
    );


    // --------------------------------------------------------
    // 4. Write Pointer Handler
    // --------------------------------------------------------

    wptr_handler #(
        .PTR_WIDTH(PTR_WIDTH)
    ) u_wptr_handler (
        .wclk        (wclk),
        .wrst_n      (wdomain_rst_n),
        .w_en        (w_en),
        .g_rptr_sync (g_rptr_sync),
        .b_wptr      (b_wptr),
        .g_wptr      (g_wptr),
        .full        (full)
    );


    // --------------------------------------------------------
    // 5. Read Pointer Handler
    // --------------------------------------------------------

    rptr_handler #(
        .PTR_WIDTH(PTR_WIDTH)
    ) u_rptr_handler (
        .rclk        (rclk),
        .rrst_n      (rdomain_rst_n),
        .r_en        (r_en),
        .g_wptr_sync (g_wptr_sync),
        .b_rptr      (b_rptr),
        .g_rptr      (g_rptr),
        .empty       (empty)
    );


    // --------------------------------------------------------
    // 6. FIFO Memory
    // --------------------------------------------------------

    fifo_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .PTR_WIDTH (PTR_WIDTH)
    ) u_fifo_mem (
        .wclk     (wclk),
        .w_en     (w_en),
        .b_wptr   (b_wptr),
        .data_in  (data_in),
        .full     (full),

        .rclk     (rclk),
        .r_en     (r_en),
        .b_rptr   (b_rptr),
        .empty    (empty),

        .data_out (data_out)
    );

endmodule