`timescale 1ns / 1ps

module tb_async_fifo;

    reg        wclk, rclk;
    reg        wrst_n, rrst_n;
    reg        w_en, r_en;
    reg  [7:0] data_in;
    wire [7:0] data_out;
    wire       full, empty;

    integer errors;
    integer j, k;

    async_fifo #(
        .DATA_WIDTH(8),
        .PTR_WIDTH (3)
    ) dut (
        .wclk     (wclk),
        .wrst_n   (wrst_n),
        .w_en     (w_en),
        .data_in  (data_in),
        .full     (full),
        .rclk     (rclk),
        .rrst_n   (rrst_n),
        .r_en     (r_en),
        .data_out (data_out),
        .empty    (empty)
    );

    // Independent asynchronous clocks: wclk = 100 MHz (10ns), rclk = 71.4 MHz (14ns)
    initial begin
        wclk = 1'b0;
        forever #5 wclk = ~wclk;
    end

    initial begin
        rclk = 1'b0;
        forever #7 rclk = ~rclk;
    end

    // Write 1 byte safely on negedge wclk
    task automatic write_word(input [7:0] value);
        begin
            @(negedge wclk);
            if (full !== 1'b0) begin
                $display("ERROR: FIFO full before write at %0t ns", $time);
                errors = errors + 1;
            end
            data_in = value;
            w_en    = 1'b1;
            @(posedge wclk);
            #1;
            w_en    = 1'b0;
            data_in = 8'h00;
        end
    endtask

    // Read 1 byte safely and verify against expected value
    task automatic read_word(input [7:0] expected);
        begin
            wait (empty == 1'b0);
            @(negedge rclk);
            r_en = 1'b1;
            @(posedge rclk);
            #1;
            r_en = 1'b0;
            if (data_out !== expected) begin
                $display("ERROR @ %0t ns | Expected=%h, Got=%h", $time, expected, data_out);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_async_fifo);

        errors  = 0;
        w_en    = 1'b0;
        r_en    = 1'b0;
        data_in = 8'h00;
        wrst_n  = 1'b0;
        rrst_n  = 1'b0;

        // 1. Reset & synchronizer release
        repeat (5) @(negedge wclk);
        #1;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat (5) @(posedge wclk);
        repeat (5) @(posedge rclk);
        #1;
        if (empty !== 1'b1 || full !== 1'b0) begin
            $display("ERROR: Reset failed!");
            errors = errors + 1;
        end

        // 2. Basic write & read
        write_word(8'h11); write_word(8'h22); write_word(8'h33); write_word(8'h44);
        read_word(8'h11);  read_word(8'h22);  read_word(8'h33);  read_word(8'h44);
        wait (empty == 1'b1);

        // 3. Full detection (8 entries)
        write_word(8'h10); write_word(8'h20); write_word(8'h30); write_word(8'h40);
        write_word(8'h50); write_word(8'h60); write_word(8'h70); write_word(8'h80);
        #1;
        if (full !== 1'b1) begin
            $display("ERROR: FULL not asserted!");
            errors = errors + 1;
        end

        // 4. Overflow protection (must ignore write when full)
        @(negedge wclk);
        w_en    = 1'b1;
        data_in = 8'hFF;
        @(posedge wclk);
        #1;
        w_en    = 1'b0;
        data_in = 8'h00;
        if (full !== 1'b1) begin
            $display("ERROR: FULL dropped during blocked write!");
            errors = errors + 1;
        end

        // 5. Drain FIFO & verify overflow did not corrupt slot 0
        read_word(8'h10); read_word(8'h20); read_word(8'h30); read_word(8'h40);
        read_word(8'h50); read_word(8'h60); read_word(8'h70); read_word(8'h80);
        wait (empty == 1'b1);

        // 6. Underflow protection (must ignore read when empty)
        @(negedge rclk);
        r_en = 1'b1;
        @(posedge rclk);
        #1;
        r_en = 1'b0;
        if (empty !== 1'b1) begin
            $display("ERROR: EMPTY dropped during blocked read!");
            errors = errors + 1;
        end

        // 7. Pointer wrap-around across lap bit
        write_word(8'hA1); write_word(8'hA2); write_word(8'hA3); write_word(8'hA4);
        write_word(8'hA5); write_word(8'hA6); write_word(8'hA7); write_word(8'hA8);
        if (full !== 1'b1) begin
            $display("ERROR: FULL not asserted after wrap-around!");
            errors = errors + 1;
        end
        read_word(8'hA1); read_word(8'hA2); read_word(8'hA3); read_word(8'hA4);
        read_word(8'hA5); read_word(8'hA6); read_word(8'hA7); read_word(8'hA8);
        wait (empty == 1'b1);

        // 8. Concurrent simultaneous read & write across async clocks
        fork
            begin
                for (j = 0; j < 20; j = j + 1) begin
                    while (full !== 1'b0) @(negedge wclk);
                    write_word(8'h40 + j[7:0]);
                end
            end
            begin
                for (k = 0; k < 20; k = k + 1) begin
                    read_word(8'h40 + k[7:0]);
                end
            end
        join
        wait (empty == 1'b1);

        #20;
        if (errors == 0)
            $display("PASS: ALL ASYNC FIFO TESTS PASSED (0 ERRORS)!");
        else
            $display("FAIL: TOTAL ERRORS = %0d", errors);

        $finish;
    end

    // Simulation watchdog
    initial begin
        #200000;
        $display("ERROR: Simulation timeout!");
        $finish;
    end

endmodule