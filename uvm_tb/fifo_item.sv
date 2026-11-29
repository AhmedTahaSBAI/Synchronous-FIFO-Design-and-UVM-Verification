`include "uvm_macros.svh"
import uvm_pkg::*;

// Transaction : decrit UN cycle d'activite sur le FIFO.
class fifo_item extends uvm_sequence_item;

    // --- Stimulus : ce que le driver va appliquer au DUT ---
    rand bit       wr_en;
    rand bit       rd_en;
    rand bit [7:0] din;

    // --- Observation : rempli par le monitor (pas aleatoire) ---
    bit [7:0] dout;
    bit       full;
    bit       empty;

    // Enregistre la classe dans la factory
    `uvm_object_utils(fifo_item)

    function new(string name = "fifo_item");
        super.new(name);
    endfunction

    // Texte lisible pour les messages et les logs
    function string convert2string();
        return $sformatf("wr_en=%0b rd_en=%0b din=0x%02h | dout=0x%02h full=%0b empty=%0b",
                         wr_en, rd_en, din, dout, full, empty);
    endfunction

endclass
