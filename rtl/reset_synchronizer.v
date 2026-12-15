module reset_synchronizer (
    input  wire clk,
    input  wire arst_n,
    output wire srst_n
);

    (* ASYNC_REG = "TRUE" *) reg reset_ff1;
    (* ASYNC_REG = "TRUE" *) reg reset_ff2;

    always @(posedge clk or negedge arst_n) begin

        if (!arst_n) begin
            reset_ff1 <= 1'b0;
            reset_ff2 <= 1'b0;
        end

        else begin
            reset_ff1 <= 1'b1;
            reset_ff2 <= reset_ff1;
        end
    end
    assign srst_n = reset_ff2;

endmodule