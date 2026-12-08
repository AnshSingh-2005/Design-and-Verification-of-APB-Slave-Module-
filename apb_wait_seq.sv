class apb_wait_seq extends apb_base_seq;

    `uvm_object_utils(apb_wait_seq)

    function new(string name = "apb_wait_seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [31:0] addr;
        bit [31:0] data;
        int i;

        super.body();

        `uvm_info(get_type_name(),
                  "Executing APB wait-state sequence",
                  UVM_MEDIUM)

        // Generate 3 write transactions intended to see wait states
        for (i = 0; i < 3; i++) begin
            addr = 32'h0000_0010 + (i * 4);
            data = 32'hCAFE_0000 + i;

            send_write(
                addr,
                data,
                2,                  // exp_wait_cycles = 2
                1'b0,               // exp_slverr = no error
                "wait_state_seq",
                1'b0                // allow_unaligned = no
            );
        end

    endtask

endclass
