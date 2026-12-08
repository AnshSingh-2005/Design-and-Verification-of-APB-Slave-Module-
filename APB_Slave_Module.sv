module apb3_rtl_dut #(
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32,
    parameter int WAIT_CYCLES = 0
)(
    input  logic                  PCLK,
    input  logic                  PRESETn,
    input  logic [ADDR_WIDTH-1:0] PADDR,
    input  logic                  PSEL,
    input  logic                  PENABLE,
    input  logic                  PWRITE,
    input  logic [DATA_WIDTH-1:0] PWDATA,
    output logic [DATA_WIDTH-1:0] PRDATA,
    output logic                  PREADY,
    output logic                  PSLVERR
);

    localparam int REG_COUNT = 8;
    localparam int REG_ADDR_BITS = 3;
    localparam int STRB_ADDR_BITS = (DATA_WIDTH <= 8) ? 0 : $clog2(DATA_WIDTH/8);
    localparam int WAIT_CNT_WIDTH = (WAIT_CYCLES <= 1) ? 1 : $clog2(WAIT_CYCLES+1);

    typedef enum logic [1:0] {
        ST_IDLE,
        ST_SETUP,
        ST_ACCESS
    } apb_state_e;

    logic [DATA_WIDTH-1:0] regfile [0:REG_COUNT-1];

    apb_state_e             state_q, state_d;
    logic [ADDR_WIDTH-1:0]   paddr_q, paddr_d;
    logic                   pwrite_q, pwrite_d;
    logic [DATA_WIDTH-1:0]  pwdata_q, pwdata_d;
    logic [WAIT_CNT_WIDTH-1:0] wait_cnt_q, wait_cnt_d;

    logic                   do_write_commit;
    logic                   addr_valid;
    logic [REG_ADDR_BITS-1:0] reg_index;

    integer i;


    // ============================================================
    // Sequential block
    // ============================================================
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            state_q     <= ST_IDLE;
            paddr_q     <= '0;
            pwrite_q    <= 1'b0;
            pwdata_q    <= '0;
            wait_cnt_q <= '0;

            for (i = 0; i < REG_COUNT; i = i + 1)
                regfile[i] <= '0;
        end
        else begin
            state_q     <= state_d;
            paddr_q     <= paddr_d;
            pwrite_q    <= pwrite_d;
            pwdata_q    <= pwdata_d;
            wait_cnt_q <= wait_cnt_d;

            if (do_write_commit)
                regfile[reg_index] <= pwdata_q;
        end
    end


    // ============================================================
    // Address decode
    // ============================================================
    generate
        if (STRB_ADDR_BITS > 0) begin : gen_addr_check
            always_comb begin
                addr_valid = (paddr_q[STRB_ADDR_BITS-1:0] == '0) &&
                             (paddr_q[ADDR_WIDTH-1:STRB_ADDR_BITS] < REG_COUNT);
            end
        end
        else begin : gen_addr_no_high
            always_comb begin
                addr_valid = (paddr_q < REG_COUNT);
            end
        end
    endgenerate


    // ============================================================
    // Register index decode
    // ============================================================
    always_comb begin
        reg_index = paddr_q[STRB_ADDR_BITS+REG_ADDR_BITS-1 : STRB_ADDR_BITS];
    end


    // ============================================================
    // FSM + datapath next-value logic
    // Strict state ownership:
    //   IDLE   -> only detect entry to SETUP
    //   SETUP  -> capture request, wait for ACCESS
    //   ACCESS -> handle wait/completion
    // ============================================================
    always_comb begin

        // defaults
        state_d         = state_q;
        paddr_d         = paddr_q;
        pwrite_d        = pwrite_q;
        pwdata_d        = pwdata_q;
        wait_cnt_d      = wait_cnt_q;
        do_write_commit = 1'b0;

        PREADY = 1'b0;
        PSLVERR = 1'b0;
        PRDATA = '0;

        unique case (state_q)

            // ====================================================
            // IDLE
            // ====================================================
            ST_IDLE: begin
                PREADY = 1'b0;

                if (PSEL && !PENABLE) begin
                    state_d = ST_SETUP;
                end
            end


            // ====================================================
            // SETUP
            // ====================================================
            ST_SETUP: begin
                PREADY = 1'b0;

                // SETUP state owns request capture
                paddr_d    = PADDR;
                pwrite_d   = PWRITE;
                pwdata_d   = PWDATA;
                wait_cnt_d = WAIT_CNT_WIDTH'(WAIT_CYCLES);

                if (!PSEL) begin
                    state_d = ST_IDLE;
                end
                else if (!PENABLE) begin
                    state_d = ST_SETUP;
                end
                else begin
                    state_d = ST_ACCESS;
                end
            end


            // ====================================================
            // ACCESS
            // ====================================================
            ST_ACCESS: begin
                if (!PSEL) begin
                    PREADY = 1'b0;
                    state_d = ST_IDLE;
                end
                else if (!PENABLE) begin
                    // Back-to-back next SETUP
                    PREADY = 1'b0;
                    state_d = ST_SETUP;
                end
                else begin
                    // Valid read data during ACCESS
                    if (!pwrite_q && addr_valid)
                        PRDATA = regfile[reg_index];

                    // Wait-state handling
                    if (wait_cnt_q != '0) begin
                        PREADY = 1'b0;
                        wait_cnt_d = wait_cnt_q - 1'b1;
                        state_d = ST_ACCESS;
                    end
                    else begin
                        // Completion cycle
                        PREADY = 1'b1;
                        PSLVERR = !addr_valid;

                        if (addr_valid && pwrite_q)
                            do_write_commit = 1'b1;

                        state_d = ST_IDLE;
                    end
                end
            end


            default: begin
                state_d = ST_IDLE;
            end

        endcase
    end

endmodule
