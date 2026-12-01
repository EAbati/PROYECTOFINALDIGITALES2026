module dobledabble #(
    parameter IN_WIDTH   = 17, // lo dejamos asi para los 17 bits de los 5 decimales
    parameter BCD_DIGITS = 5   // 5 digitos decimales
)(
    input  wire [IN_WIDTH-1:0]     b_in,
    output reg  [BCD_DIGITS*4-1:0] bcd_out // es los digitos *4 porque cada numero se guarda en 4 bits, o sea 5 decimales son 20 bits
);
    integer i, j;
    reg [BCD_DIGITS*4-1:0] bcd_temp;

    always @(*) begin
        bcd_temp = {(BCD_DIGITS*4){1'b0}};
        for (i = IN_WIDTH - 1; i >= 0; i = i - 1) begin // vamos a leer de arriba a abajo
            // Correccion de cada digito BCD
            for (j = 0; j < BCD_DIGITS; j = j + 1) begin // aqui guardamos de abajo hacia arriba
                if (bcd_temp[j*4 +: 4] >= 4'd5) begin
                    bcd_temp[j*4 +: 4] = bcd_temp[j*4 +: 4] + 4'd3;
                end
            end
            // Desplazamiento e ingreso del siguiente bit
            bcd_temp    = bcd_temp << 1;
            bcd_temp[0] = b_in[i];
        end
        bcd_out = bcd_temp;
    end
endmodule
