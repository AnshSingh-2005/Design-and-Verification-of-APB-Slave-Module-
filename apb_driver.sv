
class apb_driver extends uvm_driver #(apb_seq_item);

    `uvm_component_utils(apb_driver)

    virtual apb_if vif;

    function new(string name = "apb_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif)) begin
            `uvm_fatal("APB_DRV", "Virtual interface apb_if not found in config DB")
        end
    endfunction

    task run_phase(uvm_phase phase);
        apb_seq_item tr;

        drive_idle();

        wait_for_reset_release();

        forever begin
            seq_item_port.get_next_item(tr);

            `uvm_info("apb_driver",
                $sformatf("Driver received transaction: %s", tr.convert2string()),
                UVM_MEDIUM)

            if (tr.write)
                drive_write(tr);
            else
                drive_read(tr);

            seq_item_port.item_done();

            `uvm_info("apb_driver",
                $sformatf("Driver completed transaction: txn_id=%0d", tr.txn_id),
                UVM_MEDIUM)
        end
    endtask


    task drive_idle();
        vif.PSEL    <= 1'b0;
        vif.PENABLE <= 1'b0;
        vif.PADDR   <= '0;
        vif.PWRITE  <= 1'b0;
        vif.PWDATA  <= '0;
    endtask


    task wait_for_reset_release();
        wait(vif.PRESETn == 1'b1);
        @(posedge vif.PCLK);
    endtask


    task drive_write(apb_seq_item tr);
        int unsigned wait_count = 0;

        // -------------------------
        // SETUP phase
        // -------------------------
        @(posedge vif.PCLK);

        if (vif.PRESETn !== 1'b1) begin
            drive_idle();
            wait_for_reset_release();
            `uvm_warning("apb_driver",
                $sformatf("WRITE aborted by reset before SETUP completion: addr=0x%08h",
                tr.addr))
            return;
        end

        vif.PADDR   <= tr.addr;
        vif.PWRITE  <= 1'b1;
        vif.PWDATA  <= tr.wdata;
        vif.PSEL    <= 1'b1;
        vif.PENABLE <= 1'b0;

        `uvm_info("apb_driver",
            $sformatf("WRITE SETUP: addr=0x%08h wdata=0x%08h", tr.addr, tr.wdata),
            UVM_HIGH)

        // -------------------------
        // ACCESS phase
        // -------------------------
        @(posedge vif.PCLK);

        if (vif.PRESETn !== 1'b1) begin
            drive_idle();
            wait_for_reset_release();
            `uvm_warning("apb_driver",
                $sformatf("WRITE aborted by reset before ACCESS start: addr=0x%08h",
                tr.addr))
            return;
        end

        vif.PENABLE <= 1'b1;

        `uvm_info("apb_driver",
            "WRITE ACCESS phase started",
            UVM_HIGH)

        forever begin
            @(posedge vif.PCLK);

            if (vif.PRESETn !== 1'b1) begin
                drive_idle();
                wait_for_reset_release();
                `uvm_warning("apb_driver",
                    $sformatf("WRITE aborted by reset during ACCESS: addr=0x%08h wait=%0d",
                    tr.addr, wait_count))
                return;
            end

            if (vif.PREADY === 1'b1)
                break;

            wait_count++;

            vif.PADDR   <= tr.addr;
            vif.PWRITE  <= 1'b1;
            vif.PWDATA  <= tr.wdata;
            vif.PSEL    <= 1'b1;
            vif.PENABLE <= 1'b1;
        end

        tr.act_wait_cycles = wait_count;
        tr.slverr          = vif.PSLVERR;

        `uvm_info("apb_driver",
            $sformatf("WRITE COMPLETE: addr=0x%08h wdata=0x%08h wait=%0d slverr=%0b",
            tr.addr, tr.wdata, tr.act_wait_cycles, tr.slverr),
            UVM_MEDIUM)

        @(posedge vif.PCLK);
        drive_idle();

    endtask


    task drive_read(apb_seq_item tr);
        int unsigned wait_count = 0;

        // -------------------------
        // SETUP phase
        // -------------------------
        @(posedge vif.PCLK);

        if (vif.PRESETn !== 1'b1) begin
            drive_idle();
            wait_for_reset_release();
            `uvm_warning("apb_driver",
                $sformatf("READ aborted by reset before SETUP completion: addr=0x%08h",
                tr.addr))
            return;
        end

        vif.PADDR   <= tr.addr;
        vif.PWRITE  <= 1'b0;
        vif.PWDATA  <= '0;
        vif.PSEL    <= 1'b1;
        vif.PENABLE <= 1'b0;

        `uvm_info("apb_driver",
            $sformatf("READ SETUP: addr=0x%08h", tr.addr),
            UVM_HIGH)

        // -------------------------
        // ACCESS phase
        // -------------------------
        @(posedge vif.PCLK);

        if (vif.PRESETn !== 1'b1) begin
            drive_idle();
            wait_for_reset_release();
            `uvm_warning("apb_driver",
                $sformatf("READ aborted by reset before ACCESS start: addr=0x%08h",
                tr.addr))
            return;
        end

        vif.PENABLE <= 1'b1;

        `uvm_info("apb_driver",
            "READ ACCESS phase started",
            UVM_HIGH)

        forever begin
            @(posedge vif.PCLK);

            if (vif.PRESETn !== 1'b1) begin
                drive_idle();
                wait_for_reset_release();
                `uvm_warning("apb_driver",
                    $sformatf("READ aborted by reset during ACCESS: addr=0x%08h wait=%0d",
                    tr.addr, wait_count))
                return;
            end

            if (vif.PREADY === 1'b1)
                break;

            wait_count++;

            vif.PADDR   <= tr.addr;
            vif.PWRITE  <= 1'b0;
            vif.PWDATA  <= '0;
            vif.PSEL    <= 1'b1;
            vif.PENABLE <= 1'b1;
        end

        tr.act_wait_cycles = wait_count;
        tr.rdata           = vif.PRDATA;
        tr.slverr          = vif.PSLVERR;

        `uvm_info("apb_driver",
            $sformatf("READ COMPLETE: addr=0x%08h rdata=0x%08h wait=%0d slverr=%0b",
            tr.addr, tr.rdata, tr.act_wait_cycles, tr.slverr),
            UVM_MEDIUM)

        @(posedge vif.PCLK);
        drive_idle();

    endtask

endclass
