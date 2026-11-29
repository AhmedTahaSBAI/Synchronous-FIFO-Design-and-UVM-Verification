`include "uvm_macros.svh"
import uvm_pkg::*;

// Test : cree l'environnement, lance les sequences l'une apres l'autre,
// et decide quand la simulation s'arrete.
class fifo_test extends uvm_test;

    `uvm_component_utils(fifo_test)

    fifo_env env;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = fifo_env::type_id::create("env", this);
        uvm_top.set_timeout(1ms, 1);      // garde-fou : arrete une simulation bloquee
    endfunction

    task run_phase(uvm_phase phase);
        fifo_wr_rd_seq  seq_basic;
        fifo_corner_seq seq_corner;
        fifo_rand_seq   seq_rand;

        phase.raise_objection(this);

        seq_basic  = fifo_wr_rd_seq::type_id::create("seq_basic");
        seq_corner = fifo_corner_seq::type_id::create("seq_corner");
        seq_rand   = fifo_rand_seq::type_id::create("seq_rand");

        seq_basic.start(env.agent.sequencer);    // 8 ecritures, 8 lectures
        seq_corner.start(env.agent.sequencer);   // V8 a V13
        seq_rand.start(env.agent.sequencer);     // V16 (en dernier : le FIFO peut finir non vide)

        #50;                                     // marge pour le monitor et le scoreboard

        phase.drop_objection(this);
    endtask

endclass
