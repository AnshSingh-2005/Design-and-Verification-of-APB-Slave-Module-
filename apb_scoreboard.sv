class apb_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(apb_scoreboard)

    // Analysis export to receive transactions from monitor
    uvm_analysis_imp #(apb_seq_item, apb_scoreboard) analysis_export;

    // Virtual interface for reset monitoring
    virtual apb_if vif;

    // Simple reference model memory
    bit [31:0] ref_mem [bit [31:0]];

    // Summary counters
    int unsigned total_txn;
    int unsigned write_ok;
    int unsigned write_err;
    int unsigned read_ok;
    int unsigned read_mismatch;
    int unsigned read_err;


    function new(string name = "apb_scoreboard", uvm_component parent = null);
        super.new(name, parent);
        analysis_export = new("analysis_export", this);
    endfunction


    // ============================================================
    // Build phase: Get virtual interface
    // ============================================================
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif)) begin
            `uvm_warning(get_type_name(), "Virtual interface apb_if not found in config DB; reset monitoring disabled")
        end
    endfunction


    // ============================================================
    // Run phase: Monitor reset and clear reference model
    // ============================================================
    virtual task run_phase(uvm_phase phase);
        bit prev_reset;

        if (vif == null)
            return;

        prev_reset = 1'b1;

        forever begin
            @(vif.PRESETn);

            // Detect reset assertion (1 -> 0 transition)
            if (prev_reset === 1'b1 && vif.PRESETn === 1'b0) begin
                `uvm_info(get_type_name(),
                          "RESET DETECTED: Clearing reference model",
                          UVM_MEDIUM)
                ref_mem.delete();
            end

            prev_reset = vif.PRESETn;
        end
    endtask


    // ============================================================
    // Receive observed transaction from monitor
    // ============================================================
    virtual function void write(apb_seq_item tr);

        total_txn++;

        `uvm_info(get_type_name(),
                  $sformatf("SCOREBOARD received transaction: %s", tr.convert2string()),
                  UVM_MEDIUM)


        // ========================================================
        // WRITE transaction handling
        // ========================================================
        if (tr.write) begin

            if (tr.slverr) begin
                write_err++;
                `uvm_warning(get_type_name(),
                             $sformatf("WRITE completed with error at addr=0x%08h data=0x%08h; reference model not updated",
                                       tr.addr, tr.wdata))
            end
            else begin
                write_ok++;
                ref_mem[tr.addr] = tr.wdata;

                `uvm_info(get_type_name(),
                          $sformatf("WRITE update: ref_mem[0x%08h] = 0x%08h",
                                    tr.addr, tr.wdata),
                          UVM_MEDIUM)
            end

        end


        // ========================================================
        // READ transaction handling
        // ========================================================
        else begin
            bit [31:0] exp_data;

            if (tr.slverr) begin
                read_err++;
                `uvm_warning(get_type_name(),
                             $sformatf("READ completed with error at addr=0x%08h observed rdata=0x%08h; comparison skipped",
                                       tr.addr, tr.rdata))
            end
            else begin
                if (ref_mem.exists(tr.addr))
                    exp_data = ref_mem[tr.addr];
                else
                    exp_data = '0;

                if (tr.rdata !== exp_data) begin
                    read_mismatch++;
                    `uvm_error(get_type_name(),
                               $sformatf("READ MISMATCH at addr=0x%08h expected=0x%08h observed=0x%08h",
                                         tr.addr, exp_data, tr.rdata))
                end
                else begin
                    read_ok++;
                    `uvm_info(get_type_name(),
                              $sformatf("READ MATCH at addr=0x%08h data=0x%08h",
                                        tr.addr, tr.rdata),
                              UVM_MEDIUM)
                end
            end
        end

    endfunction


    // ============================================================
    // End-of-test scoreboard summary
    // ============================================================
    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);

        `uvm_info(get_type_name(),
                  {"========================================",
                   "=== SCOREBOARD SUMMARY TABLE ===",
                   "========================================"},
                  UVM_LOW)

        `uvm_info(get_type_name(),
                  $sformatf("| %-20s | %10s |", "Transaction Type", "Count"),
                  UVM_LOW)

        `uvm_info(get_type_name(),
                  "|----------------------|------------|",
                  UVM_LOW)

        `uvm_info(get_type_name(),
                  $sformatf("| %-20s | %10d |", "Total Transactions", total_txn),
                  UVM_LOW)

        `uvm_info(get_type_name(),
                  $sformatf("| %-20s | %10d |", "Write OK", write_ok),
                  UVM_LOW)

        `uvm_info(get_type_name(),
                  $sformatf("| %-20s | %10d |", "Write Error", write_err),
                  UVM_LOW)

        `uvm_info(get_type_name(),
                  $sformatf("| %-20s | %10d |", "Read OK", read_ok),
                  UVM_LOW)

        `uvm_info(get_type_name(),
                  $sformatf("| %-20s | %10d |", "Read Mismatch", read_mismatch),
                  UVM_LOW)

        `uvm_info(get_type_name(),
                  $sformatf("| %-20s | %10d |", "Read Error", read_err),
                  UVM_LOW)

        `uvm_info(get_type_name(),
                  "========================================",
                  UVM_LOW)

    endfunction

endclass
