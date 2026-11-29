// Package : regroupe toutes les classes UVM dans un seul fichier a compiler.
// L'ordre des include est l'ordre de dependance : chaque classe doit etre
// definie avant celles qui l'utilisent.
package fifo_pkg;

    `include "uvm_macros.svh"
    import uvm_pkg::*;

    `include "fifo_item.sv"
    `include "fifo_driver.sv"
    `include "fifo_monitor.sv"
    `include "fifo_base_seq.sv"
    `include "fifo_wr_rd_seq.sv"
    `include "fifo_corner_seq.sv"
    `include "fifo_rand_seq.sv"
    `include "fifo_scoreboard.sv"
    `include "fifo_coverage.sv"
    `include "fifo_agent.sv"
    `include "fifo_env.sv"
    `include "fifo_test.sv"

endpackage
