class apb_monitor extends uvm_monitor;

    `uvm_component_utils(apb_monitor)

    virtual apb_if vif;

    uvm_analysis_port #(apb_transaction) analysis_port;

    function new(
        string name = "apb_monitor",
        uvm_component parent = null
    );
        super.new(name, parent);
        analysis_port = new("analysis_port", this);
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
                "APB_MONITOR",
                "Virtual interface was not found"
            )

        end

    endfunction


    task run_phase(uvm_phase phase);

        apb_transaction tr;

        forever begin

            @(vif.monitor_cb);

            // Capture only a completed APB access
            if (
                vif.PRESETn === 1'b1 &&
                vif.monitor_cb.PSEL === 1'b1 &&
                vif.monitor_cb.PENABLE === 1'b1 &&
                vif.monitor_cb.PREADY === 1'b1
            ) begin

                tr = apb_transaction::type_id::create("tr");

                tr.addr        = vif.monitor_cb.PADDR;
                tr.write       = vif.monitor_cb.PWRITE;
                tr.write_data  = vif.monitor_cb.PWDATA;
                tr.read_data   = vif.monitor_cb.PRDATA;
                tr.slave_error = vif.monitor_cb.PSLVERR;

                `uvm_info(
                    "APB_MONITOR",
                    $sformatf(
                        "Observed transfer: addr=0x%08h write=%0b write_data=0x%08h read_data=0x%08h error=%0b",
                        tr.addr,
                        tr.write,
                        tr.write_data,
                        tr.read_data,
                        tr.slave_error
                    ),
                    UVM_MEDIUM
                )

                analysis_port.write(tr);

            end

        end

    endtask

endclass