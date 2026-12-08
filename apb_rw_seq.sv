class apb_rw_seq extends apb_base_seq;

    `uvm_object_utils(apb_rw_seq)

    function new(string name = "apb_rw_seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [31:0] addr;
        bit [31:0] data;
        int i;

        super.body();

        `uvm_info(get_type_name(),
                  "Executing APB alternating read-write mixed sequence",
                  UVM_MEDIUM)

        // -----------------------------------------
        // Alternating write-read transactions
        // Pattern: W(A) R(A) W(B) R(B) W(C) R(C)
        // -----------------------------------------
        for (i = 0; i < 3; i++) begin
            addr = 32'h0000_0010 + (i * 4);
            data = 32'hA5A5_0000 + i;

            // Write to address
            send_write(
                addr,
                data,
                0,                  // exp_wait_cycles = no wait
                1'b0,               // exp_slverr = no error
                "rw_seq_write",
                1'b0                // allow_unaligned = no
            );

            // Immediately read back from same address
            send_read(
                addr,
                0,                  // exp_wait_cycles = no wait
                1'b0,               // exp_slverr = no error
                "rw_seq_read",
                1'b0                // allow_unaligned = no
            );
        end

    endtask

endclass
