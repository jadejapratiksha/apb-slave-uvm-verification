class apb_coverage extends uvm_subscriber #(
    apb_transaction
);

    `uvm_component_utils(apb_coverage)

    apb_transaction sampled_tr;


    covergroup apb_cg;

        option.per_instance = 1;

        address_cp: coverpoint sampled_tr.addr {

            bins register_0 = {32'h0000_0000};
            bins register_1 = {32'h0000_0004};
            bins register_2 = {32'h0000_0008};
            bins register_3 = {32'h0000_000C};

            bins invalid_address = default;

        }

        operation_cp: coverpoint sampled_tr.write {

            bins read_operation  = {1'b0};
            bins write_operation = {1'b1};

        }

        error_cp: coverpoint sampled_tr.slave_error {

            bins no_error = {1'b0};
            bins error    = {1'b1};

        }

        address_operation_cross:
            cross address_cp, operation_cp;

    endgroup


    function new(
        string name = "apb_coverage",
        uvm_component parent = null
    );

        super.new(name, parent);

        apb_cg = new();

    endfunction


    function void write(apb_transaction t);

    sampled_tr = t;

    apb_cg.sample();

    `uvm_info(
        "APB_COVERAGE",
        $sformatf(
            "Current functional coverage = %0.2f%%",
            apb_cg.get_inst_coverage()
        ),
        UVM_LOW
    )

	endfunction


    function void report_phase(uvm_phase phase);

        super.report_phase(phase);

        `uvm_info(
            "APB_COVERAGE",
            $sformatf(
                "Final functional coverage = %0.2f%%",
                apb_cg.get_inst_coverage()
            ),
            UVM_NONE
        )

    endfunction

endclass