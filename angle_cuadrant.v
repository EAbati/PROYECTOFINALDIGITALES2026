module angle_cuadrant #(
    parameter WIDTH = 32
)(
    input  wire signed [WIDTH-1:0] z_full,  // entrada con signo Q16.16
    output reg         [23:0]      z_90,    // no necesita estar signado ya que sera de 0 a 90 pero lo instanciamos con Q8.16
    output reg                     cos_sig, // para x
    output reg                     sen_sig  // para y
);
    reg signed [WIDTH-1:0] z_temp; // entre los -360 a 360
    reg signed [WIDTH-1:0] z_360;  // Rango 0 a 359

    localparam signed [31:0] ANG_90  = 32'h005A0000; // 90° en Q16.16
    localparam signed [31:0] ANG_180 = 32'h00B40000; // 180° en Q16.16
    localparam signed [31:0] ANG_270 = 32'h010E0000; // 270° en Q16.16
    localparam signed [31:0] ANG_360 = 32'h01680000; // 360° en Q16.16

    always @(*) begin
        // 1. Normalizar de (-inf, +inf) a [0, 359] claro con decimales
        if (z_full >= ANG_360 || z_full <= -ANG_360) // en la FPGA no tiene que usar el modulo, en codigo si
            z_temp = z_full % ANG_360; // el modulo nos da el grado entre los 360 grados
        else
            z_temp = z_full;

        if (z_temp < 0) // si es negativo lo pasa al equivalente en positivo
            z_360 = z_temp + ANG_360;
        else
            z_360 = z_temp;

        // 2. Detectar cuadrante, guardar signos y reducir al Primer Cuadrante
        if (z_360 < ANG_90) begin        // Cuadrante 1
            cos_sig = 1'b0; // +
            sen_sig = 1'b0; // +
            z_90    = z_360[23:0];
        end
        else if (z_360 < ANG_180) begin  // Cuadrante 2
            cos_sig = 1'b1; // -
            sen_sig = 1'b0; // +
            z_90    = ANG_180 - z_360;
        end
        else if (z_360 < ANG_270) begin  // Cuadrante 3
            cos_sig = 1'b1; // -
            sen_sig = 1'b1; // -
            z_90    = z_360 - ANG_180;
        end
        else begin                       // Cuadrante 4
            cos_sig = 1'b0; // +
            sen_sig = 1'b1; // -
            z_90    = ANG_360 - z_360;
        end
    end
endmodule
