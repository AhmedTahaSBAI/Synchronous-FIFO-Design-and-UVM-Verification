`include "uvm_macros.svh"
import uvm_pkg::*;

// Driver : prend une transaction (fifo_item) et l'applique sur les signaux.
// Equivalent de tes lignes  wr_en <= 1;  din <= i;  dans l'ancien testbench.
class fifo_driver extends uvm_driver #(fifo_item);

    // Enregistre le composant dans la factory
    `uvm_component_utils(fifo_driver)

    // Reference vers l'interface reelle (voir la virtual interface)
    virtual fifo_if vif;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    // --- Phase de construction : on recupere la virtual interface ---
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual fifo_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "virtual interface introuvable dans la config_db")
    endfunction

    // --- Phase d'execution : la boucle principale du driver ---
    task run_phase(uvm_phase phase);
        // Etat initial : aucune requete
        vif.cb.wr_en <= 1'b0;
        vif.cb.rd_en <= 1'b0;
        vif.cb.din   <= 8'h00;

        // On attend la fin du reset (pilote par le module top)
        wait (vif.rst_n === 1'b1);

        forever begin
            seq_item_port.get_next_item(req);   // demande une transaction a la sequence
            drive_item(req);                    // l'applique sur les signaux
            seq_item_port.item_done();          // previent que c'est termine
        end
    endtask

    // Applique UNE transaction : un cycle d'horloge
    task drive_item(fifo_item item);
        @(vif.cb);                              // attend le front montant
        vif.cb.wr_en <= item.wr_en;
        vif.cb.rd_en <= item.rd_en;
        vif.cb.din   <= item.din;
        `uvm_info("DRV", item.convert2string(), UVM_HIGH)
    endtask

endclass
