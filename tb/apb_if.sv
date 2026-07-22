interface apb_if (
    input logic PCLK,
    input logic PRESETn
);

    // Signals driven by the APB master/UVM driver
    logic        PSEL;
    logic        PENABLE;
    logic        PWRITE;
    logic [31:0] PADDR;
    logic [31:0] PWDATA;

    // Signals driven by the APB slave/DUT
    logic [31:0] PRDATA;
    logic        PREADY;
    logic        PSLVERR;

    // Driver clocking block
    //
    // The driver uses this block to drive APB inputs and
    // sample the response signals from the DUT.
    clocking driver_cb @(posedge PCLK);
        default input #1step output #1step;

        output PSEL;
        output PENABLE;
        output PWRITE;
        output PADDR;
        output PWDATA;

        input  PRDATA;
        input  PREADY;
        input  PSLVERR;
    endclocking

    // Monitor clocking block
    //
    // The monitor only observes signals. It never drives them.
    clocking monitor_cb @(posedge PCLK);
        default input #1step output #1step;

        input PSEL;
        input PENABLE;
        input PWRITE;
        input PADDR;
        input PWDATA;
        input PRDATA;
        input PREADY;
        input PSLVERR;
    endclocking

    // Modport used by the UVM driver
    modport DRIVER (
        clocking driver_cb,
        input PRESETn
    );

    // Modport used by the UVM monitor
    modport MONITOR (
        clocking monitor_cb,
        input PRESETn
    );

endinterface