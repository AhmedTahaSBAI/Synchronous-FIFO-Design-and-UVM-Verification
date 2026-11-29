`include "uvm_macros.svh"
import uvm_pkg::*;

// Monitor : observe les signaux a chaque front d'horloge, sans rien piloter,
// et publie une transaction (fifo_item) decrivant ce qu'il a vu.
class fifo_monitor extends uvm_monitor;

    `uvm_component_utils(fifo_monitor)

    // Reference vers l'interface reelle (comme pour le driver)
    virtual fifo_if vif;

    // Port de diffusion : envoie chaque transaction observee a tous ceux qui ecoutent
    uvm_analysis_port #(fifo_item) ap;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ap = new("ap", this);   // un port se cree avec new, pas avec la factory
        if (!uvm_config_db#(virtual fifo_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "virtual interface introuvable dans la config_db")
    endfunction

    task run_phase(uvm_phase phase);
        fifo_item item;
        forever begin
            @(vif.mon_cb);                          // un echantillon par front montant

            if (vif.mon_cb.rst_n === 1'b1) begin    // on ignore les cycles de reset
                item = fifo_item::type_id::create("item");
                item.wr_en = vif.mon_cb.wr_en;
                item.rd_en = vif.mon_cb.rd_en;
                item.din   = vif.mon_cb.din;
                item.dout  = vif.mon_cb.dout;
                item.full  = vif.mon_cb.full;
                item.empty = vif.mon_cb.empty;

                `uvm_info("MON", item.convert2string(), UVM_HIGH)
                ap.write(item);                     // diffuse la transaction
            end
        end
    endtask

endclass
