module fifo (
    input clk, rst_n,
    input [7:0] din,
    input wr_en, rd_en,
    output reg [7:0] dout,
    output full, empty
);
wire [3:0] wr_addr, rd_addr;
wire [7:0] data_out_mem ;
wire  wr_valid , rd_valid ;


assign wr_valid = wr_en & ~full;
assign rd_valid = rd_en & ~empty;

always @(posedge clk) begin
    if (rd_valid)
    dout <= data_out_mem;
end

storage storage_inst (
    .clk(clk),
    .data_in(din),
    .wr_valid(wr_valid),
    .wr_addr(wr_addr[2:0]),
    .rd_addr(rd_addr[2:0]),
    .data_out(data_out_mem)
);

address_status address_status_inst (
    .clk(clk),
    .wr_addr(wr_addr),
    .rd_addr(rd_addr),
    .rd_valid(rd_valid),
    .wr_valid(wr_valid),
    .rst_n(rst_n),
    .full(full),
    .empty(empty)
);
endmodule 