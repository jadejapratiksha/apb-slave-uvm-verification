class apb_scoreboard extends uvm_component;

    `uvm_component_utils(apb_scoreboard)

    uvm_analysis_imp #(apb_transaction, apb_scoreboard) analysis_export;

    // Expected register values
    logic [31:0] expected_ctrl_reg;
    logic [31:0] expected_status_reg;
    logic [31:0] expected_data_reg0;
    logic [31:0] expected_data_reg1;

    int passed_count;
    int failed_count;


    localparam logic [31:0] CTRL_ADDR   = 32'h0000_0000;
    localparam logic [31:0] STATUS_ADDR = 32'h0000_0004;
    localparam logic [31:0] DATA0_ADDR  = 32'h0000_0008;
    localparam logic [31:0] DATA1_ADDR  = 32'h0000_000C;


    function new(
        string name = "apb_scoreboard",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction


    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        analysis_export = new("analysis_export", this);

        // Match the DUT reset values
        expected_ctrl_reg   = 32'h0000_0000;
        expected_status_reg = 32'h0000_0001;
        expected_data_reg0  = 32'h0000_0000;
        expected_data_reg1  = 32'h0000_0000;

        passed_count = 0;
        failed_count = 0;

    endfunction


    function bit is_valid_address(logic [31:0] addr);

        return addr inside {
            CTRL_ADDR,
            STATUS_ADDR,
            DATA0_ADDR,
            DATA1_ADDR
        };

    endfunction


    function void write(apb_transaction t);

        logic [31:0] expected_read_data;


        // =================================================
        // Invalid address
        // =================================================
        if (!is_valid_address(t.addr)) begin

            if (t.slave_error !== 1'b1) begin

                failed_count++;

                `uvm_error(
                    "APB_SCOREBOARD",
                    $sformatf(
                        "INVALID ADDRESS FAIL: address=0x%08h expected PSLVERR=1 actual PSLVERR=%0b",
                        t.addr,
                        t.slave_error
                    )
                )

            end
            else if (!t.write &&
                     t.read_data !== 32'hDEAD_BEEF) begin

                failed_count++;

                `uvm_error(
                    "APB_SCOREBOARD",
                    $sformatf(
                        "INVALID READ FAIL: address=0x%08h expected PRDATA=0xDEADBEEF actual PRDATA=0x%08h",
                        t.addr,
                        t.read_data
                    )
                )

            end
            else begin

                passed_count++;

                if (t.write) begin

                    `uvm_info(
                        "APB_SCOREBOARD",
                        $sformatf(
                            "INVALID WRITE PASS: address=0x%08h PSLVERR=%0b",
                            t.addr,
                            t.slave_error
                        ),
                        UVM_MEDIUM
                    )

                end
                else begin

                    `uvm_info(
                        "APB_SCOREBOARD",
                        $sformatf(
                            "INVALID READ PASS: address=0x%08h PRDATA=0x%08h PSLVERR=%0b",
                            t.addr,
                            t.read_data,
                            t.slave_error
                        ),
                        UVM_MEDIUM
                    )

                end

            end

            return;

        end


        // =================================================
        // Valid address must not assert PSLVERR
        // =================================================
        if (t.slave_error !== 1'b0) begin

            failed_count++;

            `uvm_error(
                "APB_SCOREBOARD",
                $sformatf(
                    "VALID ADDRESS ERROR: address=0x%08h unexpected PSLVERR=%0b",
                    t.addr,
                    t.slave_error
                )
            )

            return;

        end


        // =================================================
        // Valid write transaction
        // =================================================
        if (t.write) begin

            case (t.addr)

                CTRL_ADDR: begin

                    expected_ctrl_reg = t.write_data;
                    passed_count++;

                    `uvm_info(
                        "APB_SCOREBOARD",
                        $sformatf(
                            "CTRL WRITE PASS: address=0x%08h data=0x%08h",
                            t.addr,
                            t.write_data
                        ),
                        UVM_MEDIUM
                    )

                end


                STATUS_ADDR: begin

                    // Read-only register:
                    // ignore the write and preserve value 1.
                    expected_status_reg = 32'h0000_0001;
                    passed_count++;

                    `uvm_info(
                        "APB_SCOREBOARD",
                        $sformatf(
                            "STATUS WRITE IGNORED AS EXPECTED: attempted_data=0x%08h",
                            t.write_data
                        ),
                        UVM_MEDIUM
                    )

                end


                DATA0_ADDR: begin

                    expected_data_reg0 = t.write_data;
                    passed_count++;

                    `uvm_info(
                        "APB_SCOREBOARD",
                        $sformatf(
                            "DATA0 WRITE PASS: address=0x%08h data=0x%08h",
                            t.addr,
                            t.write_data
                        ),
                        UVM_MEDIUM
                    )

                end


                DATA1_ADDR: begin

                    expected_data_reg1 = t.write_data;
                    passed_count++;

                    `uvm_info(
                        "APB_SCOREBOARD",
                        $sformatf(
                            "DATA1 WRITE PASS: address=0x%08h data=0x%08h",
                            t.addr,
                            t.write_data
                        ),
                        UVM_MEDIUM
                    )

                end

            endcase

        end


        // =================================================
        // Valid read transaction
        // =================================================
        else begin

            case (t.addr)

                CTRL_ADDR:
                    expected_read_data = expected_ctrl_reg;

                STATUS_ADDR:
                    expected_read_data = expected_status_reg;

                DATA0_ADDR:
                    expected_read_data = expected_data_reg0;

                DATA1_ADDR:
                    expected_read_data = expected_data_reg1;

                default:
                    expected_read_data = 32'hDEAD_BEEF;

            endcase


            if (t.read_data === expected_read_data) begin

                passed_count++;

                `uvm_info(
                    "APB_SCOREBOARD",
                    $sformatf(
                        "READ PASS: address=0x%08h expected=0x%08h actual=0x%08h",
                        t.addr,
                        expected_read_data,
                        t.read_data
                    ),
                    UVM_MEDIUM
                )

            end
            else begin

                failed_count++;

                `uvm_error(
                    "APB_SCOREBOARD",
                    $sformatf(
                        "READ FAIL: address=0x%08h expected=0x%08h actual=0x%08h PSLVERR=%0b",
                        t.addr,
                        expected_read_data,
                        t.read_data,
                        t.slave_error
                    )
                )

            end

        end

    endfunction


    function void report_phase(uvm_phase phase);

        super.report_phase(phase);

        `uvm_info(
            "APB_SCOREBOARD",
            $sformatf(
                "FINAL RESULTS: PASSED=%0d FAILED=%0d",
                passed_count,
                failed_count
            ),
            UVM_NONE
        )


        if (failed_count == 0) begin

            `uvm_info(
                "APB_SCOREBOARD",
                "APB TEST PASSED",
                UVM_NONE
            )

        end
        else begin

            `uvm_error(
                "APB_SCOREBOARD",
                "APB TEST FAILED"
            )

        end

    endfunction

endclass