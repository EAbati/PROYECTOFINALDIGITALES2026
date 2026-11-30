module separador_decimales#(parameter WIDTH=24)(
    input signed [WIDTH-1:0] x_out,
    input signed [WIDTH-1:0] y_out,
    output reg [7:0] x_integer,
    output reg [16:0] x_decimal,// son 1 bit mas grande para que quepan todos los numeros de 5 decimales
    output reg [7:0] y_integer,
    output reg [16:0] y_decimal// son 1 bit mas grande para que quepan todos los numeros de 5 decimales
);
    reg [15:0]x_fraction;// son operadores para convertir el numero del fraccionario a decimal entero (el puro valor por si solo esta mal)
    reg [15:0]y_fraction;
    reg [32:0] x_product;//necesitan que quepa todo el numero de la operacion por eso tan grandes
    reg [32:0] y_product;
    always @(*) begin
        // Separar parte entera y fraccionaria
        x_integer = x_out[WIDTH-1:16];
        x_fraction = x_out[15:0];
        y_integer = y_out[WIDTH-1:16];
        y_fraction = y_out[15:0];

        // Convertir fraccion a cinco decimales
        x_product = x_fraction * 100000;
        y_product = y_fraction * 100000;
        x_decimal = x_product >> 16;
        y_decimal = y_product >> 16;
    end
    
endmodule