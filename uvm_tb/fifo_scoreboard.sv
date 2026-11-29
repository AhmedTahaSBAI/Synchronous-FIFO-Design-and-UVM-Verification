`include "uvm_macros.svh"
import uvm_pkg::*;

// Scoreboard : maintient un MODELE DE REFERENCE du FIFO (une file logicielle)
// et le compare, a chaque transaction recue du monitor, avec ce que fait le DUT.
// Remplace tes appels  check(...)  de l'ancien testbench.
class fifo_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(fifo_scoreboard)

    localparam int DEPTH = 8;

    // Cote reception du port d'analyse du monitor
    uvm_analysis_imp #(fifo_item, fifo_scoreboard) item_export;

    // --- Modele de reference ---
    bit [7:0] model_q[$];        // file logicielle : le contenu attendu du FIFO
    bit       pending_check;     // une lecture acceptee attend sa verification
    bit [7:0] expected_data;     // le mot attendu pour cette verification

    // --- Compteurs pour le bilan final ---
    int unsigned num_checks;
    int unsigned num_errors;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        item_export = new("item_export", this);
    endfunction

    // Appelee automatiquement a chaque ap.write(item) du monitor
    function void write(fifo_item item);
        bit wr_acc, rd_acc;

        // 1) Verifier le dout issu de la lecture acceptee au cycle precedent
        if (pending_check) begin
            num_checks++;
            if (item.dout !== expected_data) begin
                num_errors++;
                `uvm_error("SCB", $sformatf("dout incorrect : attendu 0x%02h, recu 0x%02h",
                                            expected_data, item.dout))
            end
            pending_check = 0;
        end

        // 2) Verifier les flags (etat avant ce front) par rapport au modele
        num_checks++;
        if (item.full !== (model_q.size() == DEPTH)) begin
            num_errors++;
            `uvm_error("SCB", $sformatf("full incorrect : modele=%0d mots, full=%0b",
                                        model_q.size(), item.full))
        end
        num_checks++;
        if (item.empty !== (model_q.size() == 0)) begin
            num_errors++;
            `uvm_error("SCB", $sformatf("empty incorrect : modele=%0d mots, empty=%0b",
                                        model_q.size(), item.empty))
        end
        if (item.full && item.empty) begin       // V15
            num_errors++;
            `uvm_error("SCB", "full et empty actifs en meme temps")
        end

        // 3) Decider avec le MODELE quelles requetes sont acceptees
        //    (les deux decisions sont prises sur l'etat avant ce front)
        wr_acc = item.wr_en && (model_q.size() < DEPTH);
        rd_acc = item.rd_en && (model_q.size() > 0);

        // 4) Mettre a jour le modele
        if (rd_acc) begin
            expected_data = model_q.pop_front();   // le plus ancien mot
            pending_check = 1;                     // a comparer au dout du cycle suivant
        end
        if (wr_acc)
            model_q.push_back(item.din);
    endfunction

    // Remise a zero du modele (a appeler lors d'un reset en cours de test)
    function void reset_model();
        model_q.delete();
        pending_check = 0;
    endfunction

    // Bilan en fin de simulation
    function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        if (num_errors == 0)
            `uvm_info("SCB", $sformatf("PASS : %0d verifications, 0 erreur", num_checks), UVM_LOW)
        else
            `uvm_error("SCB", $sformatf("FAIL : %0d erreur(s) sur %0d verifications",
                                        num_errors, num_checks))
    endfunction

endclass
