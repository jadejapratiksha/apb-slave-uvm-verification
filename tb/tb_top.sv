`timescale 1ns/1ns

import uvm_pkg::*;

`include "uvm_macros.svh"
`include "apb_if.sv"
`include "apb_pkg.sv"
`include "apb_assertions.sv"


module testbench;

    import apb_pkg::*;


    logic PCLK;
    logic PRESETn;


    // APB interface instance
    apb_if apb_vif (
        .PCLK    (PCLK),
        .PRESETn (PRESETn)
    );


    // Device under test
    apb_slave dut (

        .PCLK    (PCLK),
        .PRESETn (PRESETn),

        .PSEL    (apb_vif.PSEL),
        .PENABLE (apb_vif.PENABLE),
        .PWRITE  (apb_vif.PWRITE),
        .PADDR   (apb_vif.PADDR),
        .PWDATA  (apb_vif.PWDATA),

        .PRDATA  (apb_vif.PRDATA),
        .PREADY  (apb_vif.PREADY),
        .PSLVERR (apb_vif.PSLVERR)

    );


    // Assertion instance
    apb_assertions assertions (
        .apb(apb_vif)
    );


    // Clock generation: 10 ns period
    initial begin

        PCLK = 1'b0;

        forever begin
            #5ns PCLK = ~PCLK;
        end

    end


    // Active-low reset generation
    initial begin

        PRESETn = 1'b0;

        repeat (4) begin
            @(posedge PCLK);
        end

        PRESETn = 1'b1;

    end


    // Waveform generation
    initial begin

        $dumpfile("dump.vcd");
        $dumpvars(0, testbench);

    end


    // Start UVM
    initial begin

        uvm_config_db #(virtual apb_if)::set(
            null,
            "*",
            "vif",
            apb_vif
        );

        run_test("apb_test");

    end

endmodule