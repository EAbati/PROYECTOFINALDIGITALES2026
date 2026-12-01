module mux_xy #(
    parameter WIDTH = 24
)(
    input  wire                    sel,     // 0 = Coseno (X), 1 = Seno (Y)
    input  wire signed [WIDTH-1:0] x_out,   // coseno desde fsmcordic
    input  wire signed [WIDTH-1:0] y_out,   // seno desde fsmcordic
    input  wire                    cos_sig, // signo para x
    input  wire                    sen_sig, // signo para y
    output wire signed [WIDTH-1:0] val_out, // salida seleccionada hacia separador_decimales
    output wire                    sig_out  // signo seleccionado hacia LED
);
    assign val_out = sel ? y_out   : x_out;
    assign sig_out = sel ? sen_sig : cos_sig;
endmodule
