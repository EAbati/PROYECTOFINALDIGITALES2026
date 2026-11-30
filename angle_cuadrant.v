module angle_cuadrant#(parameter WIDTH=24)(
    input reg signed [WIDTH-1:0] z_full,//entrada con signo
    output reg [6:0] z_90,//no necesita estar signado ya que sera de 0 a 90 con 7 bits ajusta
    output cos_sig,//para x
    output sen_sig//para y
);
    reg signed [WIDTH-1:0] z_temp;//entre los -360 a 360
    reg [8:0] z_360; // Rango 0 a 359 9 bits sin signar

    always @(*) begin
        // 1. Normalizar de (-inf, +inf) a [0, 359]
        z_temp = z_full % 360;//el modulo nos da el grado entre los 360 grados
        if (z_temp < 0)// si es negativo lo para al equivalente en positivo
            z_360 = z_temp + 360;
        else
            z_360 = z_temp[8:0];// al inicio era de rango amplio para que el signado quede fuera de rango, lo acortamos aqui para no llevar el signo

        // 2. Detectar cuadrante, guardar signos y reducir al Primer Cuadrante funciona como otra maquina de estados
        if (z_360 < 90) begin// Cuadrante 1
            cos_sig = 1'b0;// +
            sen_sig = 1'b0;// +
            z_90 = z_360[6:0];
        end 
        else if (z_360 < 180) begin// Cuadrante 2
            cos_sig = 1'b1;// -
            sen_sig = 1'b0;// +
            z_90 = 9'd180-z_360;
        end 
        else if (z_360 < 270) begin// Cuadrante 3
            cos_sig = 1'b1;// -
            sen_sig = 1'b1;// -
            z_90 = z_360 - 9'd180;
        end 
        else begin// Cuadrante 4
            cos_sig = 1'b0;// +
            sen_sig = 1'b1;// -
            z_90 = 9'd360-z_360;
        end
    end

endmodule