
class apb_agent extends uvm_agent;

    `uvm_component_utils(apb_agent)

    // Components inside the agent
    apb_sequencer sequencer;
    apb_driver    driver;
    apb_monitor   monitor;

    function new(string name = "apb_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // ------------------------------------------------
    // Build phase
    // ------------------------------------------------
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        // Always create all APB agent components
        sequencer = apb_sequencer::type_id::create("sequencer", this);
        driver    = apb_driver::type_id::create("driver", this);
        monitor   = apb_monitor::type_id::create("monitor", this);

    endfunction

    // ------------------------------------------------
    // Connect phase
    // ------------------------------------------------
    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        // Connect sequencer to driver
        driver.seq_item_port.connect(sequencer.seq_item_export);

    endfunction

endclass
