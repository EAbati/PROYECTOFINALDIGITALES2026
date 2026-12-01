module mux_xy #(parameter WIDTH = 24)( // Formato Q8.16
    input  wire                    sel,      // 0 = Coseno (X), 1 = Seno (Y)
    input  wire signed [WIDTH-1:0] x_in,     // Coseno desde fsmcordic
    input  wire signed [WIDTH-1:0] y_in,     // Seno desde fsmcordic
    input  wire                    cos_sig,  // Signo de X desde angle_cuadrant
    input  wire                    sen_sig,  // Signo de Y desde angle_cuadrant
    output wire signed [WIDTH-1:0] val_out,  // Magnitud seleccionada
    output wire                    sig_out   // Signo seleccionado
);

    assign val_out = sel ? y_in    : x_in;
    assign sig_out = sel ? sen_sig : cos_sig;

endmodule
