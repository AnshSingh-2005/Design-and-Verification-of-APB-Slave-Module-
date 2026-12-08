class apb_write_seq extends apb_base_seq;

    `uvm_object_utils(apb_write_seq)

    function new(string name = "apb_write_seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [31:0] addr;
        bit [31:0] data;
        int i;

        super.body();

        `uvm_info(get_type_name(),
                  "Executing APB write sequence with 3 write transactions",
                  UVM_MEDIUM)

        // Generate exactly 3 APB write transactions
        for (i = 0; i < 3; i++) begin
            addr = 32'h0000_0010 + (i * 4);
            data = 32'hA5A5_0000 + i;

            send_write(
                addr,
                data,
                0,                  // exp_wait_cycles = no wait
                1'b0,               // exp_slverr = no error
                "basic_write_seq",
                1'b0                // allow_unaligned = no
            );
        end

    endtask

endclass
