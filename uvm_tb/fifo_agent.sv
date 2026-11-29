`include "uvm_macros.svh"
import uvm_pkg::*;

// Agent : regroupe sequencer + driver + monitor, tout ce qui parle au DUT.
class fifo_agent extends uvm_agent;

    `uvm_component_utils(fifo_agent)

    uvm_sequencer #(fifo_item) sequencer;   // classe fournie par UVM, utilisee telle quelle
    fifo_driver                driver;
    fifo_monitor               monitor;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    // Construction : l'agent cree ses enfants, avec "this" comme parent
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        monitor = fifo_monitor::type_id::create("monitor", this);

        // Mode actif (par defaut) : l'agent pilote aussi le DUT.
        // En mode passif, il ne fait qu'observer : pas de sequencer ni de driver.
        if (get_is_active() == UVM_ACTIVE) begin
            sequencer = uvm_sequencer#(fifo_item)::type_id::create("sequencer", this);
            driver    = fifo_driver::type_id::create("driver", this);
        end
    endfunction

    // Connexion : relie le driver au sequencer (une fois tout le monde construit)
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        if (get_is_active() == UVM_ACTIVE)
            driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction

endclass
