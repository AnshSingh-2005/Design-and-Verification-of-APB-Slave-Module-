
class apb_monitor extends uvm_monitor;

    `uvm_component_utils(apb_monitor)

    // Virtual interface handle
    virtual apb_if vif;

    // Analysis port to broadcast observed transactions
    uvm_analysis_port #(apb_seq_item) ap;

    function new(string name = "apb_monitor", uvm_component parent = null);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    // -----------------------------------------------
    // Build phase
    // -----------------------------------------------
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif)) begin
            `uvm_fatal(get_type_name(), "Virtual interface apb_if not found in config DB")
        end
    endfunction

    // -----------------------------------------------
    // Run phase
    // -----------------------------------------------
    virtual task run_phase(uvm_phase phase);
        forever begin
            collect_transfer();
        end
    endtask

    // -----------------------------------------------
    // Collect one APB transfer
    // -----------------------------------------------
    virtual task collect_transfer();
        apb_seq_item tr;
        int unsigned wait_count;

        tr = apb_seq_item::type_id::create("tr");
        wait_count = 0;

        // -----------------------------------------------
        // Wait for SETUP phase
        // APB SETUP: PSEL=1, PENABLE=0
        // -----------------------------------------------
        @(posedge vif.PCLK);
        while (!(vif.PSEL == 1'b1 && vif.PENABLE == 1'b0)) begin
            @(posedge vif.PCLK);
        end

        // Capture transfer request information
        tr.addr = vif.PADDR;
        tr.write = vif.PWRITE;

        if (tr.write)
            tr.wdata = vif.PWDATA;
        else
            tr.wdata = '0;

        `uvm_info(get_type_name(),
            $sformatf("MONITOR: SETUP detected addr=0x%08h write=%0b wdata=0x%08h",
                tr.addr, tr.write, tr.wdata),
            UVM_MEDIUM)

        // -----------------------------------------------
        // ACCESS phase must follow
        // APB ACCESS: PSEL=1, PENABLE=1
        // -----------------------------------------------
        @(posedge vif.PCLK);

        if (!(vif.PSEL == 1'b1 && vif.PENABLE == 1'b1)) begin
            `uvm_error(get_type_name(),
                "MONITOR: Expected ACCESS phase after SETUP, but did not observe PSEL=1 and PENABLE=1")
            return;
        end

        // -----------------------------------------------
        // Count wait states while PREADY=0
        // -----------------------------------------------
        while (vif.PREADY !== 1'b1) begin
            wait_count++;
            @(posedge vif.PCLK);

            if (!(vif.PSEL == 1'b1 && vif.PENABLE == 1'b1)) begin
                `uvm_error(get_type_name(),
                    "MONITOR: Transfer left ACCESS before completion")
                return;
            end
        end

        // -----------------------------------------------
        // Completion cycle
        // Completion when PSEL=1, PENABLE=1, PREADY=1
        // -----------------------------------------------
        tr.act_wait_cycles = wait_count;
        tr.slverr = vif.PSLVERR;

        if (!tr.write)
            tr.rdata = vif.PRDATA;
        else
            tr.rdata = '0;

        // Optional debug label
        if (tr.write)
            tr.scenario_name = "monitored_write";
        else
            tr.scenario_name = "monitored_read";

        `uvm_info(get_type_name(),
            $sformatf("MONITOR: COMPLETE addr=0x%08h write=%0b wdata=0x%08h rdata=0x%08h wait_cycles=%0d slverr=%0b",
                tr.addr, tr.write, tr.wdata, tr.rdata,
                tr.act_wait_cycles, tr.slverr),
            UVM_MEDIUM)

        // Broadcast observed transaction
        ap.write(tr);

    endtask

endclass
