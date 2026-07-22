module apb_assertions (
    apb_if apb
);

    // PENABLE must not be high unless PSEL is high.
    property penable_requires_psel;

        @(posedge apb.PCLK)
        disable iff (!apb.PRESETn)

        apb.PENABLE |-> apb.PSEL;

    endproperty


    assert property (penable_requires_psel)

        else $error(
            "APB assertion failed: PENABLE asserted without PSEL"
        );


    // A setup phase must be followed by an access phase.
    property setup_followed_by_access;

        @(posedge apb.PCLK)
        disable iff (!apb.PRESETn)

        (apb.PSEL && !apb.PENABLE)
        |=>
        (apb.PSEL && apb.PENABLE);

    endproperty


    assert property (setup_followed_by_access)

        else $error(
            "APB assertion failed: setup phase was not followed by access phase"
        );


    // Address and control signals must remain stable
    // while the slave inserts wait states.
    property control_stable_during_wait;

        @(posedge apb.PCLK)
        disable iff (!apb.PRESETn)

        (
            apb.PSEL &&
            apb.PENABLE &&
            !apb.PREADY
        )
        |=>
        (
            $stable(apb.PADDR)  &&
            $stable(apb.PWRITE) &&
            $stable(apb.PWDATA) &&
            apb.PSEL            &&
            apb.PENABLE
        );

    endproperty


    assert property (control_stable_during_wait)

        else $error(
            "APB assertion failed: control signals changed during wait state"
        );


    // APB control signals should not contain unknown values
    // during a transfer.
    property no_unknown_control_signals;

        @(posedge apb.PCLK)
        disable iff (!apb.PRESETn)

        apb.PSEL
        |->
        !$isunknown({
            apb.PSEL,
            apb.PENABLE,
            apb.PWRITE,
            apb.PADDR
        });

    endproperty


    assert property (no_unknown_control_signals)

        else $error(
            "APB assertion failed: unknown control signal detected"
        );

endmodule