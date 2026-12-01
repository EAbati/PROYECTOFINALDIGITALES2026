module Cordic #(
    parameter IN_WIDTH   = 32, // Entrada angular Q16.16 (16 enteros con signo, 16 decimales)
    parameter CALC_WIDTH = 24, // Datapath CORDIC Q8.16 (8 enteros con signo, 16 decimales)
    parameter DEC_DIGITS = 5,  // 5 dígitos decimales en displays (HEX4..HEX0)
    parameter DEC_WIDTH  = 17  // 17 bits para que quepan todos los números de 5 decimales (0..99998)
)(
    input  wire        MAX10_CLK1_50, // Reloj de 50 MHz de la DE10-Lite
    input  wire [9:0]  SW,            // SW[7:0]=magnitud (0..255°), SW[8]=Mux X/Y, SW[9]=signo ángulo (-)
    input  wire [1:0]  KEY,           // KEY[0]=rst, KEY[1]=enable (activos en bajo en tarjeta)
    output wire [9:0]  LEDR,          // LEDR[0]=signo resultado (-), LEDR[1]=X/Y, LEDR[9]=done
    output wire [7:0]  HEX5,          // [7]=Punto decimal encendido, [6:0]=Entero
    output wire [6:0]  HEX4,          // Décimas
    output wire [6:0]  HEX3,          // Centésimas
    output wire [6:0]  HEX2,          // Milésimas
    output wire [6:0]  HEX1,          // Diezmilésimas
    output wire [6:0]  HEX0           // Cienmilésimas
);

    // -------------------------------------------------------------------------
    // 0. Antirrebote para botones físicos KEY[0] (rst) y KEY[1] (enable)
    // -------------------------------------------------------------------------
    wire rst_clean;
    wire enable_clean;

    debouncer #(
        .ANCHO_CONTADOR(20),
        .ACTIVO_BAJO(1)
    ) u_deb_rst (
        .clk           (MAX10_CLK1_50),
        .rst_n         (1'b1),
        .raw_btn       (KEY[0]),
        .debounced_btn (rst_clean)
    );

    debouncer #(
        .ANCHO_CONTADOR(20),
        .ACTIVO_BAJO(1)
    ) u_deb_en (
        .clk           (MAX10_CLK1_50),
        .rst_n         (1'b1),
        .raw_btn       (KEY[1]),
        .debounced_btn (enable_clean)
    );

    wire sel_xy   = SW[8]; // 0 = Coseno (X), 1 = Seno (Y)
    wire angle_neg = SW[9]; // 0 = Ángulo positivo (+), 1 = Ángulo negativo (-)

    // Conversión de SW[7:0] a entero con signo de 16 bits y empaquetado a Q16.16
    wire signed [15:0] angle_int = angle_neg ? -{8'd0, SW[7:0]} : {8'd0, SW[7:0]};
    wire signed [IN_WIDTH-1:0] z_full = {angle_int, 16'd0};

    // -------------------------------------------------------------------------
    // 1. Reducción de cuadrante a [0, 90°] y detección de signos
    // -------------------------------------------------------------------------
    wire [CALC_WIDTH-1:0] z_90;
    wire                  cos_sig, sen_sig;

    angle_cuadrant #(
        .WIDTH(IN_WIDTH)
    ) u_quad (
        .z_full  (z_full),
        .z_90    (z_90),
        .cos_sig (cos_sig),
        .sen_sig (sen_sig)
    );

    // -------------------------------------------------------------------------
    // 2. Núcleo CORDIC (16 iteraciones)
    // -------------------------------------------------------------------------
    wire signed [CALC_WIDTH-1:0] x_out, y_out;
    wire                         done;

    fsmcordic #(
        .WIDTH(CALC_WIDTH)
    ) u_cordic (
        .clk    (MAX10_CLK1_50),
        .rst    (rst_clean),
        .enable (enable_clean),
        .z_90   (z_90),
        .x_out  (x_out),
        .y_out  (y_out),
        .done   (done)
    );

    // -------------------------------------------------------------------------
    // 3. Multiplexor X (Coseno) / Y (Seno) antes del separador de decimales
    // -------------------------------------------------------------------------
    wire signed [CALC_WIDTH-1:0] val_out;
    wire                         sig_out;

    mux_xy #(
        .WIDTH(CALC_WIDTH)
    ) u_mux (
        .sel     (sel_xy),
        .x_out   (x_out),
        .y_out   (y_out),
        .cos_sig (cos_sig),
        .sen_sig (sen_sig),
        .val_out (val_out),
        .sig_out (sig_out)
    );

    // -------------------------------------------------------------------------
    // 4. Separador de parte entera (directa) y fraccionaria (17 bits)
    // -------------------------------------------------------------------------
    wire [7:0]           integer_out;
    wire [DEC_WIDTH-1:0] decimal_out;
    wire                 is_zero;

    separador_decimales #(
        .WIDTH(CALC_WIDTH)
    ) u_sep (
        .val_out     (val_out),
        .integer_out (integer_out),
        .decimal_out (decimal_out),
        .is_zero     (is_zero)
    );

    // -------------------------------------------------------------------------
    // 5. Double Dabble (instancia única para los 17 bits decimales -> 5 BCD)
    // -------------------------------------------------------------------------
    wire [(DEC_DIGITS*4)-1:0] bcd_out;

    dobledabble #(
        .IN_WIDTH   (DEC_WIDTH),
        .BCD_DIGITS (DEC_DIGITS)
    ) u_dd (
        .b_in    (decimal_out),
        .bcd_out (bcd_out)
    );

    // -------------------------------------------------------------------------
    // 6. Conexión a los 6 displays de 7 segmentos (HEX5 con punto decimal)
    // -------------------------------------------------------------------------
    wire [6:0] seg5;

    decoder_7_segments u_hex5 (.num(integer_out[3:0]), .seg(seg5));
    decoder_7_segments u_hex4 (.num(bcd_out[19:16]),   .seg(HEX4)); // Décimas
    decoder_7_segments u_hex3 (.num(bcd_out[15:12]),   .seg(HEX3)); // Centésimas
    decoder_7_segments u_hex2 (.num(bcd_out[11:8]),    .seg(HEX2)); // Milésimas
    decoder_7_segments u_hex1 (.num(bcd_out[7:4]),     .seg(HEX1)); // Diezmilésimas
    decoder_7_segments u_hex0 (.num(bcd_out[3:0]),     .seg(HEX0)); // Cienmilésimas

    assign HEX5 = {1'b0, seg5}; // Bit [7] = 0 -> Punto decimal ENCENDIDO en HEX5

    // -------------------------------------------------------------------------
    // 7. LEDs de estado en la DE10-Lite
    // -------------------------------------------------------------------------
    assign LEDR[0]   = sig_out & ~is_zero; // 1 = Resultado negativo (apagado si es 0.00000)
    assign LEDR[1]   = sel_xy;             // 0 = Coseno (X), 1 = Seno (Y)
    assign LEDR[2]   = angle_neg;          // 1 = Ángulo de entrada negativo
    assign LEDR[8:3] = 6'd0;               // LEDs sin usar apagados
    assign LEDR[9]   = done;               // 1 = Cálculo terminado

endmodule
