/*
////////////////////////////////////////////////////////////////
Antirrebote para botón: sincroniza, filtra rebotes (~20 ms @ 50 MHz)
y genera un pulso de 1 ciclo de reloj al presionar el botón.
ACTIVO_BAJO = 1 para los KEY de las tarjetas DE10/DE1 (presionado = 0)
////////////////////////////////////////////////////////////////
*/
module debouncer #(parameter ANCHO_CONTADOR = 20, parameter ACTIVO_BAJO = 1)(
    input               clk,
    input               rst_n,
    input               raw_btn,
    output reg          debounced_btn
);

reg sync_0, sync_1, estado_estable;
reg [ANCHO_CONTADOR-1:0] contador;

wire btn_presionado = ACTIVO_BAJO ? ~raw_btn : raw_btn;

initial begin
    sync_0         = 1'b0;
    sync_1         = 1'b0;
    estado_estable = 1'b0;
    contador       = {ANCHO_CONTADOR{1'b0}};
    debounced_btn  = 1'b0;
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        sync_0         <= 1'b0;
        sync_1         <= 1'b0;
        estado_estable <= 1'b0;
        contador       <= {ANCHO_CONTADOR{1'b0}};
        debounced_btn  <= 1'b0;
    end
    else begin
        sync_0         <= btn_presionado;
        sync_1         <= sync_0;
        debounced_btn  <= 1'b0;

        if (sync_1 == estado_estable) begin
            contador   <= {ANCHO_CONTADOR{1'b0}};
        end
        else if (contador == {ANCHO_CONTADOR{1'b1}}) begin
            estado_estable <= sync_1;
            contador       <= {ANCHO_CONTADOR{1'b0}};
            if (sync_1)
                debounced_btn <= 1'b1;  // pulso al presionar
        end
        else begin
            contador       <= contador + 1'b1;
        end
    end
end

endmodule
