`include "uvm_macros.svh"
import uvm_pkg::*;

// Scenarios dirigés des cas limites du plan de verification : V8 a V13.
// Chaque scenario laisse le FIFO vide a la fin, pour que le suivant parte d'un etat connu.
class fifo_corner_seq extends fifo_base_seq;

    `uvm_object_utils(fifo_corner_seq)

    function new(string name = "fifo_corner_seq");
        super.new(name);
    endfunction

    task body();

        // V9 : lecture alors que le FIFO est vide -> sans effet
        read_n(3);
        write_n(1, 8'h3C);          // les pointeurs ne doivent pas etre corrompus
        read_n(1);                  // doit rendre 0x3C
        idle(2);

        // V8 : ecriture alors que le FIFO est plein -> ignoree
        write_n(8, 8'h11);          // remplit : 0x11 a 0x18
        repeat (3) send(1, 0, 8'hFF);   // 0xFF ne doit jamais ressortir
        read_n(8);
        idle(2);

        // V11 : lecture et ecriture simultanees, FIFO vide
        send(1, 1, 8'h77);          // ecriture acceptee, lecture bloquee
        read_n(1);                  // doit rendre 0x77
        idle(2);

        // V10 : lecture et ecriture simultanees, niveau intermediaire
        write_n(4, 8'h01);          // 0x01 a 0x04
        send(1, 1, 8'h05);          // lit 0x01, ecrit 0x05 : 4 mots restent
        read_n(4);                  // doit rendre 0x02 a 0x05
        idle(2);

        // V12 : lecture et ecriture simultanees, FIFO plein
        write_n(8, 8'hA1);          // 0xA1 a 0xA8
        send(1, 1, 8'hEE);          // lecture acceptee, ecriture ignoree
        read_n(7);                  // doit rendre 0xA2 a 0xA8, jamais 0xEE
        idle(2);

        // V13 : deuxieme tour des pointeurs, avec des donnees encore stockees
        write_n(8, 8'h01);          // 0x01 a 0x08
        read_n(4);                  // 4 mots restent
        write_n(4, 8'h09);          // 0x09 a 0x0C : le pointeur d'ecriture fait le tour
        read_n(8);                  // doit rendre 0x05 a 0x0C
        idle(2);

    endtask

endclass
