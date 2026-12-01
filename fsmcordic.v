module fsmcordic #(
    parameter WIDTH = 24
)(
    input  wire                    clk,
    input  wire                    rst,
    input  wire                    enable,
    input  wire signed [WIDTH-1:0] z_90,
    output reg  signed [WIDTH-1:0] x_out,
    output reg  signed [WIDTH-1:0] y_out,
    output reg                     done
);
    localparam IDLE     = 2'b00;
    localparam EVALUATE = 2'b01;
    localparam DONE     = 2'b10;

    reg [1:0] state;
    reg signed [WIDTH-1:0] z;
    reg signed [WIDTH-1:0] x;
    reg signed [WIDTH-1:0] y;
    reg signed [WIDTH-1:0] y_i1;
    reg signed [WIDTH-1:0] x_i1;
    reg signed [WIDTH-1:0] z_i1;
    wire signed [WIDTH-1:0] arctan;
    reg [3:0] i;
    reg d_sig;

    ROM arctancalc (
        .read_addr(i),
        .read_data(arctan)
    );

    always @(*) begin
        d_sig = z[WIDTH-1];
        if (d_sig) begin
            x_i1 = x + (y >>> i);
            y_i1 = y - (x >>> i);
            z_i1 = z + arctan;
        end
        else begin
            x_i1 = x - (y >>> i);
            y_i1 = y + (x >>> i);
            z_i1 = z - arctan;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
            z     <= 0;
            x     <= 24'h009B75;
            y     <= 0;
            x_out <= 0;
            y_out <= 0;
            done  <= 0;
            i     <= 0;
        end
        else begin
            case (state)
                IDLE: begin
                    z     <= z_90;
                    x     <= 24'h009B75;
                    y     <= 0;
                    x_out <= 0;
                    y_out <= 0;
                    done  <= 0;
                    i     <= 0;
                    if (enable) begin
                        state <= EVALUATE;
                    end
                end

                EVALUATE: begin
                    i <= i + 4'd1;
                    x <= x_i1;
                    y <= y_i1;
                    z <= z_i1;
                    if (i == 4'd15) begin
                        state <= DONE;
                    end
                end

                DONE: begin
                    x_out <= x;
                    y_out <= y;
                    done  <= 1;
                    if (enable) begin
                        z     <= z_90;
                        x     <= 24'h009B75;
                        y     <= 0;
                        x_out <= 0;
                        y_out <= 0;
                        done  <= 0;
                        i     <= 0;
                        state <= EVALUATE;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
