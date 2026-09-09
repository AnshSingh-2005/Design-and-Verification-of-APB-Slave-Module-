module apb_slave #(
    parameter ADDR_WIDTH = 8,
    parameter DATA_WIDTH = 32
) (
    input  logic                  PCLK,
    input  logic                  PRESETn,
    input  logic                  PSEL,
    input  logic                  PENABLE,
    input  logic                  PWRITE,
    input  logic [ADDR_WIDTH-1:0] PADDR,
    input  logic [DATA_WIDTH-1:0] PWDATA,

    output logic [DATA_WIDTH-1:0] PRDATA,
    output logic                  PREADY,
    output logic                  PSLVERR
);

    localparam logic [ADDR_WIDTH-1:0] ADDR_REG0 = 8'h00;
    localparam logic [ADDR_WIDTH-1:0] ADDR_REG1 = 8'h04;
    localparam logic [ADDR_WIDTH-1:0] ADDR_REG2 = 8'h08;
    localparam logic [ADDR_WIDTH-1:0] ADDR_REG3 = 8'h0C;

    logic [DATA_WIDTH-1:0] reg0;
    logic [DATA_WIDTH-1:0] reg1;
    logic [DATA_WIDTH-1:0] reg2;
    logic [DATA_WIDTH-1:0] reg3;

    logic setup_phase;
    logic access_phase;
    logic valid_addr;
    logic write_enable;
    logic read_enable;

    assign setup_phase  = PSEL && !PENABLE;
    assign access_phase = PSEL && PENABLE;

    always_comb begin
        case (PADDR)
            ADDR_REG0: valid_addr = 1'b1;
            ADDR_REG1: valid_addr = 1'b1;
            ADDR_REG2: valid_addr = 1'b1;
            ADDR_REG3: valid_addr = 1'b1;
            default:   valid_addr = 1'b0;
        endcase
    end

    assign write_enable = access_phase && PWRITE && valid_addr;
    assign read_enable  = access_phase && !PWRITE && valid_addr;

    always_comb begin
        PREADY  = 1'b0;
        PSLVERR = 1'b0;

        if (access_phase) begin
            PREADY = 1'b1;

            if (!valid_addr)
                PSLVERR = 1'b1;
        end
    end

    always_comb begin
        PRDATA = '0;

        if (read_enable) begin
            case (PADDR)
                ADDR_REG0: PRDATA = reg0;
                ADDR_REG1: PRDATA = reg1;
                ADDR_REG2: PRDATA = reg2;
                ADDR_REG3: PRDATA = reg3;
                default:   PRDATA = '0;
            endcase
        end
    end

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            reg0 <= '0;
            reg1 <= '0;
            reg2 <= '0;
            reg3 <= '0;
        end
        else begin
            if (write_enable) begin
                case (PADDR)
                    ADDR_REG0: reg0 <= PWDATA;
                    ADDR_REG1: reg1 <= PWDATA;
                    ADDR_REG2: reg2 <= PWDATA;
                    ADDR_REG3: reg3 <= PWDATA;
                    default: begin
                        reg0 <= reg0;
                        reg1 <= reg1;
                        reg2 <= reg2;
                        reg3 <= reg3;
                    end
                endcase
            end
        end
    end

endmodule
