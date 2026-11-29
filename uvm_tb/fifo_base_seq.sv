`include "uvm_macros.svh"
import uvm_pkg::*;

// Sequence de base : regroupe les petites taches reutilisees par les autres sequences.
// Elle n'est pas lancee directement, les autres sequences en heritent.
class fifo_base_seq extends uvm_sequence #(fifo_item);

    `uvm_object_utils(fifo_base_seq)

    function new(string name = "fifo_base_seq");
        super.new(name);
    endfunction

    // Envoie UNE transaction (un cycle d'horloge)
    task send(bit w, bit r, bit [7:0] d);
        fifo_item item;
        item = fifo_item::type_id::create("item");
        start_item(item);
        item.wr_en = w;
        item.rd_en = r;
        item.din   = d;
        finish_item(item);
    endtask

    // n ecritures consecutives, avec les valeurs first, first+1, ...
    task write_n(int n, bit [7:0] first);
        for (int i = 0; i < n; i++)
            send(1, 0, first + i[7:0]);
    endtask

    // n lectures consecutives
    task read_n(int n);
        repeat (n) send(0, 1, 8'h00);
    endtask

    // n cycles de repos (wr_en = rd_en = 0)
    task idle(int n = 2);
        repeat (n) send(0, 0, 8'h00);
    endtask

endclass
