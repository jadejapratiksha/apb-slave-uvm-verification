module apb_slave (
    input  logic        PCLK,
    input  logic        PRESETn,

    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,
    input  logic [31:0] PADDR,
    input  logic [31:0] PWDATA,

    output logic [31:0] PRDATA,
    output logic        PREADY,
    output logic        PSLVERR
);

    logic [31:0] ctrl_reg;
    logic [31:0] status_reg;
    logic [31:0] data_reg0;
    logic [31:0] data_reg1;

    localparam logic [31:0] CTRL_ADDR   = 32'h0000_0000;
    localparam logic [31:0] STATUS_ADDR = 32'h0000_0004;
    localparam logic [31:0] DATA0_ADDR  = 32'h0000_0008;
    localparam logic [31:0] DATA1_ADDR  = 32'h0000_000C;

    assign PREADY = 1'b1;

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            ctrl_reg   <= 32'h0000_0000;
            status_reg <= 32'h0000_0001;
            data_reg0  <= 32'h0000_0000;
            data_reg1  <= 32'h0000_0000;
        end
        else begin
            if (PSEL && PENABLE && PWRITE) begin
                case (PADDR)
                    CTRL_ADDR:   ctrl_reg  <= PWDATA;
                    DATA0_ADDR:  data_reg0 <= PWDATA;
                    DATA1_ADDR:  data_reg1 <= PWDATA;
                    default: begin
                    end
                endcase
            end
        end
    end

    always_comb begin
        PRDATA  = 32'h0000_0000;
        PSLVERR = 1'b0;

        if (PSEL && PENABLE) begin
            case (PADDR)
                CTRL_ADDR: begin
                    PRDATA = ctrl_reg;
                end

                STATUS_ADDR: begin
                    PRDATA = status_reg;
                end

                DATA0_ADDR: begin
                    PRDATA = data_reg0;
                end

                DATA1_ADDR: begin
                    PRDATA = data_reg1;
                end

                default: begin
                    PRDATA  = 32'hDEAD_BEEF;
                    PSLVERR = 1'b1;
                end
            endcase
        end
    end

endmodule
