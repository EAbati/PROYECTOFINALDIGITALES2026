module fsmcordic #(
    parameter WIDTH = 24
)(
    input  wire                    clk,
    input  wire                    rst,
    input  wire                    enable,
    input  wire signed [WIDTH-1:0] z_90,  // angulo, del z_90 se pasara a uno signado con punto fijo a Q8.16
    output reg  signed [WIDTH-1:0] x_out, // coseno del angulo tambien Q8.16
    output reg  signed [WIDTH-1:0] y_out, // seno del angulo tambien Q8.16
    output reg                     done   // para prender un led cuando ya termino los calculos
);
    localparam IDLE     = 2'b00;
    localparam EVALUATE = 2'b01;
    localparam DONE     = 2'b10;

    reg [1:0] state;
    reg signed [WIDTH-1:0] z;      // angulo residual para iterar
    reg signed [WIDTH-1:0] x;      // coseno del angulo para iterar
    reg signed [WIDTH-1:0] y;      // seno del angulo para iterar
    reg signed [WIDTH-1:0] y_i1;   // siguiente iteracion
    reg signed [WIDTH-1:0] x_i1;
    reg signed [WIDTH-1:0] z_i1;   // no lo necesita a fuerzas pero hara el codigo mas manejable
    wire signed [WIDTH-1:0] arctan; // angulo desde la ROM
    reg [3:0] i;                   // iteracion (0 a 15)
    reg d_sig;                     // suma o resta

    ROM arctancalc (
        .read_addr(i),
        .read_data(arctan)
    );

    always @(*) begin // esto se calcula continuamente fuera de los ciclos de reloj
        d_sig = z[WIDTH-1];
        if (d_sig) begin // cambiamos el simbolo segun si el angulo se paso
            x_i1 = x + (y >>> i); // como la proxima iteracion depende X de Y, y Y de X primero pasamos todo a una variable temporal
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
            x     <= 24'h009B75; // se le agrega la constante para que quede de la longitud correcta, calculada segun el numero de iteraciones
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
                    x     <= 24'h009B75; // todo igual que el rst
                    y     <= 0;
                    x_out <= 0;
                    y_out <= 0;
                    done  <= 0;
                    i     <= 0;
                    if (enable) begin
                        state <= EVALUATE;
                    end
                end

                // Ahorita suponemos que el angulo esta entre los 90° por lo que no haremos + ni - ya que ya paso por el modulo que lo pasa a 90°
                EVALUATE: begin
                    i <= i + 4'd1;
                    x <= x_i1; // y despues de calcular todo lo pasamos a los valores reales que se iteraran despues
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
                        x     <= 24'h009B75; // todo igual que el rst para relanzar calculo
                        y     <= 0;
                        x_out <= 0;
                        y_out <= 0;
                        done  <= 0;
                        i     <= 0;
                        state <= EVALUATE;
                    end
                end

                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end
endmodule
