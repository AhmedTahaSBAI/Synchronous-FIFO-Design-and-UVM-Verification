`include "uvm_macros.svh"
import uvm_pkg::*;

// Environnement : contient l'agent, le scoreboard et la couverture, et les relie entre eux.
class fifo_env extends uvm_env;

    `uvm_component_utils(fifo_env)

    fifo_agent      agent;
    fifo_scoreboard scoreboard;
    fifo_coverage   coverage;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    // Construction : l'environnement cree ses enfants, avec "this" comme parent
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        agent      = fifo_agent::type_id::create("agent", this);
        scoreboard = fifo_scoreboard::type_id::create("scoreboard", this);
        coverage   = fifo_coverage::type_id::create("coverage", this);
    endfunction

    // Connexion : le port du monitor alimente le scoreboard ET la couverture
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        agent.monitor.ap.connect(scoreboard.item_export);
        agent.monitor.ap.connect(coverage.analysis_export);
    endfunction

endclass
