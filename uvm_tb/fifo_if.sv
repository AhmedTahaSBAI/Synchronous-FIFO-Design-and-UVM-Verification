`timescale 1ns / 1ps

// Interface : regroupe tous les fils entre le DUT et l'environnement UVM.
// clk vient de l'exterieur (module top), le reste est declare ici.
interface fifo_if (input logic clk);

    // Signaux du DUT (memes noms et largeurs que les ports de fifo)
    logic       rst_n;   // pilote par le module top (pas par le driver)
    logic       wr_en;
    logic       rd_en;
    logic [7:0] din;
    logic [7:0] dout;
    logic       full;
    logic       empty;

    // Clocking block : regle le timing entre le testbench et le DUT
    // Les directions sont du point de vue du TESTBENCH.
    clocking cb @(posedge clk);
        default input #1step output #1;

        output wr_en, rd_en, din;   // le testbench pilote ces signaux
        input  dout, full, empty;   // le testbench les lit
    endclocking

    // Clocking block du MONITOR : il ne pilote rien, il observe tout.
    // Tout est en "input", y compris les entrees du DUT.
    clocking mon_cb @(posedge clk);
        default input #1step;

        input rst_n, wr_en, rd_en, din, dout, full, empty;
    endclocking

endinterface
