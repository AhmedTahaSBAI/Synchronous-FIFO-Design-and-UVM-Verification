`include "uvm_macros.svh"
import uvm_pkg::*;

// Trafic aleatoire (V16). Le scoreboard verifie chaque cycle sans connaitre le scenario.
// On alterne des phases riches en ecritures et des phases riches en lectures,
// pour que le FIFO atteigne regulierement l'etat plein ET l'etat vide.
class fifo_rand_seq extends fifo_base_seq;

    `uvm_object_utils(fifo_rand_seq)

    int unsigned num_phases      = 6;
    int unsigned items_per_phase = 300;

    function new(string name = "fifo_rand_seq");
        super.new(name);
    endfunction

    task body();
        fifo_item item;
        int wr_pct, rd_pct;

        for (int ph = 0; ph < num_phases; ph++) begin
            // phases paires : beaucoup d'ecritures, phases impaires : beaucoup de lectures
            wr_pct = (ph % 2 == 0) ? 80 : 20;
            rd_pct = 100 - wr_pct;

            repeat (items_per_phase) begin
                item = fifo_item::type_id::create("item");
                start_item(item);
                item.wr_en = ($urandom_range(99) < wr_pct);
                item.rd_en = ($urandom_range(99) < rd_pct);
                // randomize(din) : seul din est tire au hasard, wr_en et rd_en restent fixes
                if (!item.randomize(din))
                    `uvm_error("RAND", "randomize() a echoue")
                finish_item(item);
            end
        end

        idle(2);
    endtask

endclass
