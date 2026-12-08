class apb_coverage extends uvm_subscriber #(apb_seq_item);

    `uvm_component_utils(apb_coverage)

    // Local variables used for covergroup sampling
    bit [31:0] cov_addr;
    bit        cov_write;
    bit [31:0] cov_wdata;
    bit [31:0] cov_rdata;
    int unsigned cov_wait_cycles;
    bit        cov_slverr;

    // -----------------------------------------------
    // Covergroup
    // -----------------------------------------------
    covergroup apb_cg;

        // Read / write transfer type
        cp_write : coverpoint cov_write {
            bins read  = {0};
            bins write = {1};
        }

        // Wait-state behavior
        cp_wait_cycles : coverpoint cov_wait_cycles {
            bins no_wait    = {0};
            bins one_wait   = {1};
            bins multi_wait = {[2:10]};
        }

        // Error response behavior
        cp_slverr : coverpoint cov_slverr {
            bins no_error = {0};
            bins error    = {1};
        }

        // Address range coverage
        cp_addr : coverpoint cov_addr {
            bins valid_addr =
                {[32'h0000_0000 : 32'h0000_001C]};

            bins invalid_near =
                {[32'h0000_0020 : 32'h0000_003F]};

            bins invalid_far =
                {[32'h0000_0040 : 32'hFFFF_FFFF]};
        }

        // Cross coverage
        cross_rw_wait  : cross cp_write, cp_wait_cycles;
        cross_rw_error : cross cp_write, cp_slverr;
        cross_addr_rw  : cross cp_addr, cp_write;

    endgroup

    function new(string name = "apb_coverage",
                 uvm_component parent = null);
        super.new(name, parent);
        apb_cg = new();
    endfunction

endclass
