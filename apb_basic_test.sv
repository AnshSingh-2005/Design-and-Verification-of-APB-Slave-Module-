class apb_sequence extends uvm_sequence #(apb_transaction);

    `uvm_object_utils(apb_sequence)

    apb_transaction req;

    function new(string name = "apb_sequence");
        super.new(name);
    endfunction

    virtual task body();

        req = apb_transaction::type_id::create("req");

        start_item(req);
        req.PWRITE = 1'b1;
        req.PADDR  = 8'h00;
        req.PWDATA = 32'h12345678;
        finish_item(req);

        start_item(req);
        req.PWRITE = 1'b1;
        req.PADDR  = 8'h04;
        req.PWDATA = 32'hABCDEF01;
        finish_item(req);

        start_item(req);
        req.PWRITE = 1'b1;
        req.PADDR  = 8'h08;
        req.PWDATA = 32'hDEADBEEF;
        finish_item(req);

        start_item(req);
        req.PWRITE = 1'b0;
        req.PADDR  = 8'h00;
        finish_item(req);

        start_item(req);
        req.PWRITE = 1'b0;
        req.PADDR  = 8'h04;
        finish_item(req);

        start_item(req);
        req.PWRITE = 1'b0;
        req.PADDR  = 8'h08;
        finish_item(req);

    endtask

endclass
