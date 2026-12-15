module wptr_handler #(
    parameter PTR_WIDTH = 3
)(
    input  wire               wclk,
    input  wire               wrst_n,
    input  wire               w_en,
    input  wire [PTR_WIDTH:0] g_rptr_sync,

    output reg  [PTR_WIDTH:0] b_wptr,
    output reg  [PTR_WIDTH:0] g_wptr,
    output reg                full
);

    // Next binary write pointer
    wire [PTR_WIDTH:0] b_wptr_next;

    // Next Gray write pointer
    wire [PTR_WIDTH:0] g_wptr_next;

    // Next full condition
    wire wfull;


    // Binary pointer increments only when write is permitted
    assign b_wptr_next = b_wptr + (w_en & ~full);


    // Binary-to-Gray conversion
    assign g_wptr_next = (b_wptr_next >> 1) ^ b_wptr_next;


    // Full detection:
    // Invert the two MSBs of synchronized read Gray pointer.
    assign wfull =
        (g_wptr_next ==
        {~g_rptr_sync[PTR_WIDTH:PTR_WIDTH-1],
          g_rptr_sync[PTR_WIDTH-2:0]});


    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            b_wptr <= {(PTR_WIDTH+1){1'b0}};
            g_wptr <= {(PTR_WIDTH+1){1'b0}};
            full   <= 1'b0;
        end
        else begin
            b_wptr <= b_wptr_next;
            g_wptr <= g_wptr_next;
            full   <= wfull;

        end
    end
endmodule