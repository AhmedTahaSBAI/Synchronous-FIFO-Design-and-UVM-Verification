module address_status (
    input clk, rst_n,
    output reg [3:0] wr_addr , rd_addr ,
    input wr_valid, rd_valid,
    output full, empty
);
assign full  = (wr_addr[3] != rd_addr[3]) && (wr_addr[2:0] == rd_addr[2:0]);
assign empty = (wr_addr == rd_addr);

always @(posedge clk) begin
    if (!rst_n) begin
        wr_addr <= 4'b0000;
        rd_addr <= 4'b0000;
    end
    else begin
        if (wr_valid) begin
            wr_addr <= wr_addr + 1;
        end
        if (rd_valid) begin
            rd_addr <= rd_addr + 1;
        end
    end
end
endmodule