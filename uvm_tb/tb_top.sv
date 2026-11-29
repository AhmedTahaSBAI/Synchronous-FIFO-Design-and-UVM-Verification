`timescale 1ns / 1ps
`include "uvm_macros.svh"
import uvm_pkg::*;
import fifo_pkg::*;

// Module top : la partie STATIQUE du testbench.
// Il cree l'horloge, le reset, l'interface et le DUT, puis demarre UVM.
module tb_top;

    logic clk;

    // L'interface (les fils), avec l'horloge en parametre
    fifo_if intf (clk);

    // Le DUT, branche sur les signaux de l'interface
    fifo dut (
        .clk   (clk),
        .rst_n (intf.rst_n),
        .din   (intf.din),
        .wr_en (intf.wr_en),
        .rd_en (intf.rd_en),
        .dout  (intf.dout),
        .full  (intf.full),
        .empty (intf.empty)
    );

    // Horloge : periode de 10 ns, premier front montant a t = 5 ns
    initial clk = 0;
    always #5 clk = ~clk;

    // Reset actif bas : maintenu sur 2 fronts montants (5 et 15 ns),
    // relache a t = 20 ns (front descendant, donc sans course avec le DUT)
    initial begin
        intf.rst_n = 0;
        intf.wr_en = 0;     // valeurs initiales, pour eviter des x au demarrage
        intf.rd_en = 0;
        intf.din   = 8'h00;
        #20 intf.rst_n = 1;
    end

    // Demarrage d'UVM
    initial begin
        // Depose la reference vers l'interface pour driver et monitor
        uvm_config_db#(virtual fifo_if)::set(null, "*", "vif", intf);
        // Cree le test par son nom (via la factory) et lance les phases
        run_test("fifo_test");
    end

endmodule
