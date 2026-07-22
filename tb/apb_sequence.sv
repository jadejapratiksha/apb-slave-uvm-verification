class apb_sequence extends uvm_sequence #(apb_transaction);

    `uvm_object_utils(apb_sequence)

    function new(string name = "apb_sequence");
        super.new(name);
    endfunction


    task send_transfer(
        logic [31:0] transfer_addr,
        logic        transfer_write,
        logic [31:0] transfer_data
    );

        apb_transaction tr;

        tr = apb_transaction::type_id::create("tr");

        start_item(tr);

        // Directed transaction values
        tr.addr       = transfer_addr;
        tr.write      = transfer_write;
        tr.write_data = transfer_data;

        finish_item(tr);

        `uvm_info(
            "APB_SEQ",
            $sformatf(
                "Generated transaction: addr=0x%08h write=%0b write_data=0x%08h",
                tr.addr,
                tr.write,
                tr.write_data
            ),
            UVM_MEDIUM
        )

    endtask


    virtual task body();

        // -------------------------------------------------
        // CTRL register at 0x00: read/write
        // -------------------------------------------------
        send_transfer(
            32'h0000_0000,
            1'b1,
            32'h1111_1111
        );

        send_transfer(
            32'h0000_0000,
            1'b0,
            32'h0000_0000
        );


        // -------------------------------------------------
        // STATUS register at 0x04: read-only
        //
        // This write must be ignored by the DUT.
        // The following read must still return 0x00000001.
        // -------------------------------------------------
        send_transfer(
            32'h0000_0004,
            1'b1,
            32'h2222_2222
        );

        send_transfer(
            32'h0000_0004,
            1'b0,
            32'h0000_0000
        );


        // -------------------------------------------------
        // DATA0 register at 0x08: read/write
        // -------------------------------------------------
        send_transfer(
            32'h0000_0008,
            1'b1,
            32'h3333_3333
        );

        send_transfer(
            32'h0000_0008,
            1'b0,
            32'h0000_0000
        );


        // -------------------------------------------------
        // DATA1 register at 0x0C: read/write
        // -------------------------------------------------
        send_transfer(
            32'h0000_000C,
            1'b1,
            32'h4444_4444
        );

        send_transfer(
            32'h0000_000C,
            1'b0,
            32'h0000_0000
        );


        // -------------------------------------------------
        // Invalid read
        //
        // Expected:
        // PSLVERR = 1
        // PRDATA  = 0xDEADBEEF
        // -------------------------------------------------
        send_transfer(
            32'h0000_0010,
            1'b0,
            32'h0000_0000
        );


        // -------------------------------------------------
        // Invalid write
        //
        // Expected:
        // PSLVERR = 1
        // -------------------------------------------------
        send_transfer(
            32'h0000_0014,
            1'b1,
            32'hAAAA_5555
        );

    endtask

endclass