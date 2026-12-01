module separador_decimales #(
    parameter WIDTH = 24
)(
    input  wire signed [WIDTH-1:0] val_out,     // salida ya multiplexada (X o Y)
    output reg         [7:0]       integer_out, // parte entera directa para HEX5
    output reg         [16:0]      decimal_out, // son 1 bit mas grande para que quepan todos los numeros de 5 decimales
    output wire                    is_zero      // bandera para apagar LED negativo en 0.00000
);
    reg [WIDTH-1:0] val_mag;  // magnitud positiva por si hubiera residuo de -1 LSB en 0°/90°
    reg [15:0]      fraction; // operadores para convertir el numero del fraccionario a decimal entero
    reg [32:0]      product;  // necesitan que quepa todo el numero de la operacion por eso tan grandes

    always @(*) begin
        // Asegurar magnitud positiva
        val_mag  = val_out[WIDTH-1] ? (~val_out + {{(WIDTH-1){1'b0}}, 1'b1}) : val_out;

        // Separar parte entera y fraccionaria
        integer_out = val_mag[WIDTH-1:16];
        fraction    = val_mag[15:0];

        // Convertir fraccion a cinco decimales
        product     = fraction * 17'd100000;
        decimal_out = product[32:16]; // equivalente a product >> 16
    end

    assign is_zero = (integer_out == 8'd0) && (decimal_out == 17'd0);
endmodule
