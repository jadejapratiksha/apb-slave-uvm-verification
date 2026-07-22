class apb_driver extends uvm_driver #(apb_transaction);

    `uvm_component_utils(apb_driver)

    virtual apb_if vif;

    function new(
        string name = "apb_driver",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction


    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db #(virtual apb_if)::get(
                this,
                "",
                "vif",
                vif
            )) begin

            `uvm_fatal(
                "APB_DRIVER",
                "Virtual interface was not found"
            )

        end

    endfunction


    task run_phase(uvm_phase phase);

        apb_transaction tr;

        reset_signals();

        forever begin

            seq_item_port.get_next_item(tr);

            drive_transfer(tr);

            seq_item_port.item_done();

        end

    endtask


    task reset_signals();

        vif.driver_cb.PSEL    <= 1'b0;
        vif.driver_cb.PENABLE <= 1'b0;
        vif.driver_cb.PWRITE  <= 1'b0;
        vif.driver_cb.PADDR   <= 32'h0000_0000;
        vif.driver_cb.PWDATA  <= 32'h0000_0000;

        wait (vif.PRESETn == 1'b1);

    endtask


    task drive_transfer(apb_transaction tr);

        // -----------------------------------
        // APB SETUP PHASE
        // -----------------------------------

        @(vif.driver_cb);

        vif.driver_cb.PSEL    <= 1'b1;
        vif.driver_cb.PENABLE <= 1'b0;
        vif.driver_cb.PWRITE  <= tr.write;
        vif.driver_cb.PADDR   <= tr.addr;
        vif.driver_cb.PWDATA  <= tr.write_data;

        // -----------------------------------
        // APB ACCESS PHASE
        // -----------------------------------

        @(vif.driver_cb);

        vif.driver_cb.PENABLE <= 1'b1;

        do begin
            @(vif.driver_cb);
        end
        while (vif.driver_cb.PREADY !== 1'b1);

        // Capture the DUT response
        tr.read_data   = vif.driver_cb.PRDATA;
        tr.slave_error = vif.driver_cb.PSLVERR;

        `uvm_info(
            "APB_DRIVER",
            $sformatf(
                "Transfer complete: addr=0x%08h write=%0b write_data=0x%08h read_data=0x%08h error=%0b",
                tr.addr,
                tr.write,
                tr.write_data,
                tr.read_data,
                tr.slave_error
            ),
            UVM_MEDIUM
        )

        // -----------------------------------
        // RETURN TO IDLE
        // -----------------------------------

        vif.driver_cb.PSEL    <= 1'b0;
        vif.driver_cb.PENABLE <= 1'b0;
        vif.driver_cb.PWRITE  <= 1'b0;
        vif.driver_cb.PADDR   <= 32'h0000_0000;
        vif.driver_cb.PWDATA  <= 32'h0000_0000;

    endtask

endclass