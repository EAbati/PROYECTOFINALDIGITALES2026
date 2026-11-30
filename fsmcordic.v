module fsmcordic#(parameter WIDTH=24)(
    input clk,
    input rst,
    input enable,
    input signed [WIDTH-1:0] z_in,//angulo, del z_90 se pasara a uno signado con punto fijo a Q8.16
    output reg signed [WIDTH-1:0] x_out,//coseno del angulo tambien Q8.16
    output reg signed [WIDTH-1:0] y_out,//seno del angulo tambien Q8.16
    output reg done// para prender un led cuando ya termino los calculos
);
    localparam IDLE=2'b00;
    localparam EVALUATE=2'b01;
    localparam DONE=2'b10;
    reg[1:0]state;
    reg signed [WIDTH-1:0] z;//coseno del angulo para iterar
    reg signed [WIDTH-1:0] x;//coseno del angulo para iterar
    reg signed [WIDTH-1:0] y;//seno del angulo para iterar
    reg signed [WIDTH-1:0] y_i1;//siguiente iteracion
    reg signed [WIDTH-1:0] x_i1;
    reg [WIDTH-1:0]arctan;//angulo
    reg [4:0]i;//iteracion
    //reg minuscos;//para guardar el negativo segun el cuadrante
    // reg minussen;
    reg d_sig;//suma o resta

    ROM arctancalc(
        .clk(clk),
        .i(read_addr),
        .arctan(read_data),
    );

    always @(posedge clk,posedge rst) begin
        if (rst) begin
            state<=IDLE;
            z<=z_in;
            x<=24'h009B75;//se le agrega la constante para que quede de la longitud corecta, calculada segun el numero de iteraciones
            y<=0;
            d_sig<=0;
            x_i1<=0;
            y_i1<=0;
            x_out<=0;
            y_out<=0;
            done<=0;
        end
        else begin
            case (state)
                IDLE: begin
                    z<=z_in;
                    x<=24'h009B75;//todo igual que el rst
                    d_sig<=0;
                    x_i1<=0;
                    y_i1<=0;
                    x_out<=0;
                    y_out<=0;
                    done<=0;
                    if (enable) begin
                        state<=EVALUATE;
                    end
                end
// Ahorita suponemos que el angulo esta entre los 90° por lo que no haremos + ni - ya que ya paso por el modulo que lo pasa a 90°
                EVALUATE: begin
                    if (d_sig) begin//cambiamos el simbolo segun si el angulo se paso
                        x_i1<=x+(y >>> i);//como la proxima iteracion depende X de Y, y Y de X primero pasamos todo a una variable temporal
                        y_i1<=y-(x >>> i);
                        z<=z+arctan;
                    end
                    else begin                            
                        x_i1<=x-(y_iter >>> i);
                        y_i1<=y+(x_iter >>> i);
                        z=z-arctan;//como z solo depende de si misma no se necesita la variable temporal
                    end
                    i<=i+1;
                    x<=x_i1;//y despues de calcular todo lo pasamos a los valores reales que se iteraran despues
                    y<=y_i1;
                    if (i=15) begin                        
                        state<=DONE;
                    end
                end
                DONE: begin
                    x_out<=x;
                    y_out<=y;
                    done<=1;
                end
                default:begin
                    state<=IDLE;
                end
            endcase
        end
    end
endmodule
