module apb_protocol_assertions (
    input logic        PCLK,
    input logic        PRESETn,
    input logic        PSEL,
    input logic        PENABLE,
    input logic        PWRITE,
    input logic [31:0] PADDR,
    input logic [31:0] PWDATA,
    input logic [31:0] PRDATA,
    input logic        PREADY,
    input logic        PSLVERR
);

// ----------------------------------------------------
// Default clocking and reset disable
// ----------------------------------------------------
default clocking cb @(posedge PCLK); endclocking
default disable iff (!PRESETn);


// ----------------------------------------------------
// 1. SETUP must be followed by ACCESS
// SETUP = PSEL=1, PENABLE=0
// ACCESS = PSEL=1, PENABLE=1
// ----------------------------------------------------
property p_setup_followed_by_access;
    (PSEL && !PENABLE) |=> (PSEL && PENABLE);
endproperty

a_setup_followed_by_access:
    assert property (p_setup_followed_by_access)
    else $error("APB ASSERTION FAILED: SETUP was not followed by ACCESS");


// ----------------------------------------------------
// 2. PENABLE should not be asserted without PSEL
// ----------------------------------------------------
property p_penable_requires_psel;
    PENABLE |-> PSEL;
endproperty

a_penable_requires_psel:
    assert property (p_penable_requires_psel)
    else $error("APB ASSERTION FAILED: PENABLE asserted while PSEL is low");


// ----------------------------------------------------
// 3. Write transfer signals stable during wait states
// During write wait-state extension, request signals
// must remain stable
// ----------------------------------------------------
property p_write_stable_during_wait;
    (PSEL && PENABLE && !PREADY && PWRITE)
    |=> (PSEL && PENABLE &&
         $stable(PADDR) &&
         $stable(PWRITE) &&
         $stable(PWDATA));
endproperty

a_write_stable_during_wait:
    assert property (p_write_stable_during_wait)
    else $error("APB ASSERTION FAILED: Write signals changed during wait state");


// ----------------------------------------------------
// 4. Read request stable during wait states
// During read wait-state extension, request side signals
// must remain stable
// ----------------------------------------------------
property p_read_stable_during_wait;
    (PSEL && PENABLE && !PREADY && !PWRITE)
    |=> (PSEL && PENABLE &&
         $stable(PADDR) &&
         $stable(PWRITE));
endproperty

a_read_stable_during_wait:
    assert property (p_read_stable_during_wait)
    else $error("APB ASSERTION FAILED: Read request signals changed during wait state");


// ----------------------------------------------------
// 5. ACCESS must hold while waiting
// If transfer is waiting, next cycle should remain ACCESS
// ----------------------------------------------------
property p_access_holds_while_waiting;
    (PSEL && PENABLE && !PREADY) |=> (PSEL && PENABLE);
endproperty

a_access_holds_while_waiting:
    assert property (p_access_holds_while_waiting)
    else $error("APB ASSERTION FAILED: Transfer left ACCESS while still waiting");


// ----------------------------------------------------
// 6. PREADY meaningful only in ACCESS when selected
// ----------------------------------------------------
property p_ready_only_in_access;
    (PSEL && PREADY) |-> PENABLE;
endproperty

a_ready_only_in_access:
    assert property (p_ready_only_in_access)
    else $error("APB ASSERTION FAILED: PREADY observed with PSEL but without PENABLE");


// ----------------------------------------------------
// 7. PSLVERR valid only at completion
// PSLVERR should only be asserted when
// PSEL=1, PENABLE=1, PREADY=1
// ----------------------------------------------------
property p_slverr_only_at_completion;
    PSLVERR |-> (PSEL && PENABLE && PREADY);
endproperty

a_slverr_only_at_completion:
    assert property (p_slverr_only_at_completion)
    else $error("APB ASSERTION FAILED: PSLVERR asserted outside valid completion cycle");


// ----------------------------------------------------
// 8. Read completion must occur in ACCESS
// ----------------------------------------------------
property p_read_completion_shape;
    (!PWRITE && PSEL && PREADY) |-> PENABLE;
endproperty

a_read_completion_shape:
    assert property (p_read_completion_shape)
    else $error("APB ASSERTION FAILED: Read completion occurred outside ACCESS");

endmodule
