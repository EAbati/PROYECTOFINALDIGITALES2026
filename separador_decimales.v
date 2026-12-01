module separador_decimales #(
    parameter WIDTH = 24
)(
    input  wire signed [WIDTH-1:0] val_out,   // Entrada ya multiplexada (X o Y)
    output reg         [7:0]       integer_out,
    output reg         [16:0]      decimal_out, // 17 bits para 5 decimales (0..99999)
    output wire                    is_zero
);
    reg [WIDTH-1:0] val_mag;
    reg [15:0]      fraction;
    reg [32:0]      product;
    reg [16:0]      scaled_tmp;

    always @(*) begin
        // Asegurar magnitud positiva por si hubiera residuo de -1 LSB en 0°/90°
        val_mag  = val_out[WIDTH-1] ? (~val_out + {{(WIDTH-1){1'b0}}, 1'b1}) : val_out;
        fraction = val_mag[15:0];

        // Convertir fracción a cinco decimales con redondeo (+32768 = 0.5 LSB)
        product    = (fraction * 17'd100000) + 33'd32768;
        scaled_tmp = product[32:16]; // Equivalente a product >> 16

        // Ajuste de acarreo si el redondeo llega a 100000 (ej. 0.999995 -> 1.00000)
        if (scaled_tmp >= 17'd100000) begin
            integer_out = val_mag[WIDTH-1:16] + 8'd1;
            decimal_out = 17'd0;
        end else begin
            integer_out = val_mag[WIDTH-1:16];
            decimal_out = scaled_tmp;
        end
    end

    assign is_zero = (integer_out == 8'd0) && (decimal_out == 17'd0);

endmodule
