`include "uvm_macros.svh"
import uvm_pkg::*;

// Sequence : decide QUELLES transactions envoyer, et dans quel ordre.
// Reproduit ton ancien test : 8 ecritures, puis 8 lectures.
class fifo_wr_rd_seq extends fifo_base_seq;

    // Enregistre la classe dans la factory (c'est un objet, pas un composant)
    `uvm_object_utils(fifo_wr_rd_seq)

    function new(string name = "fifo_wr_rd_seq");
        super.new(name);
    endfunction



    // Le corps de la sequence : ce qui s'execute quand on la lance
    task body();
        // 8 ecritures, valeurs distinctes et non nulles (0x01 a 0x08)
        for (int i = 1; i <= 8; i++)
            send(1, 0, i);

        // 8 lectures
        for (int i = 1; i <= 8; i++)
            send(0, 1, 8'h00);

        // Transactions "repos" : le driver garde la derniere valeur,
        // donc on remet wr_en et rd_en a 0 (et on laisse dout se stabiliser)
        send(0, 0, 8'h00);
        send(0, 0, 8'h00);
    endtask

endclass
