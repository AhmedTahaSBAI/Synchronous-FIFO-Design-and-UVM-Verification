`timescale 1ns / 1ps

module testbench;
    reg clk, rst_n;
    reg [7:0] din;
    reg wr_en, rd_en; 
    wire full, empty ;
    wire [7:0] dout;

    integer errors = 0;
    integer i = 0 ;
    fifo dut (
        .clk(clk),
        .rst_n(rst_n),
        .din(din),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .dout(dout),
        .full(full),
        .empty(empty)
    );

    always #5 clk = ~clk;

    task check(input [31:0] actual, input [31:0] expected, input [127:0] test_name);
        begin
            if (actual !== expected) begin
                $display("FAIL [%s]: expected %d, got %d", test_name, expected, actual);
                errors = errors + 1;
            end else begin
                $display("PASS [%s]: %d", test_name, actual);
            end
        end
    endtask

    initial begin
        clk = 0;
        rst_n = 0;
        din = 0;
        wr_en = 0;
        rd_en = 0;
        #20 rst_n = 1;

        // Test writing to FIFO
        for ( i = 0; i < 8; i =i +1) begin
            @(posedge clk);
            din <= i;
            wr_en <= 1;
            @(posedge clk);
            wr_en <= 0;
        end

        // Test reading from FIFO
        for ( i = 0; i < 8; i=i+1) begin
            @(posedge clk);
            rd_en <= 1;
            @(posedge clk);
            rd_en <= 0;
            #1;
            check(dout, i, "Read");
        end

        $finish;
    end

endmodule