`include "uvm_macros.svh"
import uvm_pkg::*;

// Couverture fonctionnelle : mesure quelles SITUATIONS du plan de verification
// ont reellement ete atteintes. Ecoute le port d'analyse du monitor.
class fifo_coverage extends uvm_subscriber #(fifo_item);

    `uvm_component_utils(fifo_coverage)

    localparam int DEPTH = 8;

    // Valeurs lues par le covergroup (copies de la transaction courante)
    bit          c_wr, c_rd;
    int unsigned c_occ;     // nombre de mots AVANT ce cycle
    int unsigned c_laps;    // nombre de tours complets deja faits par le pointeur d'ecriture

    // Compteur interne d'occupation (meme logique que le modele du scoreboard)
    int unsigned occ;
    int unsigned total_wr;  // ecritures acceptees depuis le debut

    // Compteurs manuels des cas limites (affiches en fin de simulation)
    int unsigned n_wr_full;       // ecriture demandee alors que plein  (V8, V12)
    int unsigned n_rd_empty;      // lecture demandee alors que vide    (V9, V11)
    int unsigned n_both_empty;    // simultane au vide                  (V11)
    int unsigned n_both_mid;      // simultane au niveau intermediaire  (V10)
    int unsigned n_both_full;     // simultane au plein                 (V12)

    covergroup cg;
        cp_wr  : coverpoint c_wr;
        cp_rd  : coverpoint c_rd;
        cp_occ : coverpoint c_occ {
            bins empty = {0};
            bins mid   = {[1:DEPTH-1]};
            bins full  = {DEPTH};
        }
        cp_laps : coverpoint c_laps {
            bins first  = {0};
            bins second = {1};
            bins more   = {[2:$]};
        }
        // Toutes les combinaisons (ecriture, lecture, niveau) : contient V8 a V12
        ops_x_occ : cross cp_wr, cp_rd, cp_occ;
    endgroup

    function new(string name, uvm_component parent);
        super.new(name, parent);
        cg = new();
    endfunction

    // Appelee a chaque transaction publiee par le monitor
    function void write(fifo_item t);
        bit wr_acc, rd_acc;

        // 1) Echantillonner la situation AVANT la mise a jour
        c_wr   = t.wr_en;
        c_rd   = t.rd_en;
        c_occ  = occ;
        c_laps = total_wr / DEPTH;
        cg.sample();

        // 2) Compteurs des cas limites
        if (t.wr_en && occ == DEPTH) n_wr_full++;
        if (t.rd_en && occ == 0)     n_rd_empty++;
        if (t.wr_en && t.rd_en) begin
            if (occ == 0)          n_both_empty++;
            else if (occ == DEPTH) n_both_full++;
            else                   n_both_mid++;
        end

        // 3) Mettre a jour l'occupation (memes regles que le scoreboard)
        wr_acc = t.wr_en && (occ < DEPTH);
        rd_acc = t.rd_en && (occ > 0);
        if (wr_acc) begin
            occ++;
            total_wr++;
        end
        if (rd_acc) occ--;
    endfunction

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("COV", $sformatf("Covergroup : %0.1f %%", cg.get_inst_coverage()), UVM_LOW)
        `uvm_info("COV", $sformatf("ecriture au plein (V8, V12)  : %0d", n_wr_full),    UVM_LOW)
        `uvm_info("COV", $sformatf("lecture au vide   (V9, V11)  : %0d", n_rd_empty),   UVM_LOW)
        `uvm_info("COV", $sformatf("simultane au vide     (V11)  : %0d", n_both_empty), UVM_LOW)
        `uvm_info("COV", $sformatf("simultane intermediaire (V10): %0d", n_both_mid),   UVM_LOW)
        `uvm_info("COV", $sformatf("simultane au plein    (V12)  : %0d", n_both_full),  UVM_LOW)
        `uvm_info("COV", $sformatf("ecritures acceptees au total : %0d (tours : %0d)",
                                   total_wr, total_wr / DEPTH), UVM_LOW)
    endfunction

endclass
