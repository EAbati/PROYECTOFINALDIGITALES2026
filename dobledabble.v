module dobledabble#(parameter IN_WIDTH = 17,parameter BCD_DIGITS = 5)(//los dejamos asi para los 5 bits de los decimales, tambien puede funcionar con los de los enteros
  input [BIN_WIDTH-1:0] b_in,
  output reg [BCD_DIGITS*4-1:0] bcd_out//es los digitos *4 porque cada numero se guarda en 4 bits, cada o sea 5 decimales son 20 bits
);
    integer i, j;
    reg [BCD_DIGITS*4-1:0] bcd_temp;
  
    always @(*) begin
        bcd_temp = 0;
      for (i = BIN_WIDTH-1; i >= 0; i = i-1) begin//vamos a leer de arriba a abajo
            // Correccion de cada digito BCD
        for (j = 0; j < BCD_DIGITS; j = j+1) begin//aqui guardamos de abajo hacia arriba
          if (bcd_temp[j*4 +: 4] >= 5)//
                    bcd_temp[j*4 +: 4] = bcd_temp[j*4 +: 4] + 3;
            end
            // Desplazamiento e ingreso del siguiente bit
            bcd_temp = bcd_temp << 1;
            bcd_temp[0] = bin_in[i];
        end
        bcd_out = bcd_temp;
    end
endmodule
