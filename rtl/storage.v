module storage (
    input [7:0] data_in,
    input clk, wr_valid,
    input [2:0] wr_addr , rd_addr ,
    output [7:0] data_out 
);
reg [7:0] data_mem [7:0];
assign data_out = data_mem[rd_addr];
always @(posedge clk)
begin 
    if(wr_valid)
    data_mem[wr_addr] <= data_in;
end
endmodule