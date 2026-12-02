`timescale 1ns/1ps

module tb_cordic;
    parameter NUM_VECTORS = 50;

    reg                clk;
    reg                rst;
    reg                enable;
    reg                sel_xy;
    reg  signed [31:0] z_full;

    wire        [23:0] z_90;
    wire               cos_sig, sen_sig;
    wire signed [23:0] x_out, y_out;
    wire               done;
    wire signed [23:0] val_out;
    wire               sig_out;
    wire        [7:0]  integer_out;
    wire        [16:0] decimal_out;
    wire               is_zero;
    wire        [19:0] bcd_out;

    // 1. Reducción de cuadrante (Q16.16 -> Q8.16)
    angle_cuadrant #(.WIDTH(32)) u_quad (
        .z_full  (z_full),
        .z_90    (z_90),
        .cos_sig (cos_sig),
        .sen_sig (sen_sig)
    );

    // 2. Núcleo CORDIC (16 iteraciones)
    fsmcordic #(.WIDTH(24)) u_cordic (
        .clk    (clk),
        .rst    (rst),
        .enable (enable),
        .z_90   (z_90),
        .x_out  (x_out),
        .y_out  (y_out),
        .done   (done)
    );

    // 3. Multiplexor X (Coseno) / Y (Seno)
    mux_xy #(.WIDTH(24)) u_mux (
        .sel     (sel_xy),
        .x_out   (x_out),
        .y_out   (y_out),
        .cos_sig (cos_sig),
        .sen_sig (sen_sig),
        .val_out (val_out),
        .sig_out (sig_out)
    );

    // 4. Separador de enteros y decimales
    separador_decimales #(.WIDTH(24)) u_sep (
        .val_out     (val_out),
        .integer_out (integer_out),
        .decimal_out (decimal_out),
        .is_zero     (is_zero)
    );

    // 5. Double Dabble (17 bits decimales -> 5 dígitos BCD)
    dobledabble #(.IN_WIDTH(17), .BCD_DIGITS(5)) u_dd (
        .b_in    (decimal_out),
        .bcd_out (bcd_out)
    );

    // Memorias y variables de comparación con Python
    reg [31:0] mem_in [0:NUM_VECTORS-1];
    reg [23:0] exp_x, exp_y;
    reg        exp_csig, exp_ssig;
    reg [7:0]  exp_xi, exp_yi;
    reg [16:0] exp_xd, exp_yd;
    reg [19:0] exp_xbcd, exp_ybcd;

    integer fd_golden, scan_ret, idx, errors;
    real angle_deg;

    // Reloj de 50 MHz (periodo = 20 ns)
    always #10 clk = ~clk;

    initial begin
        clk    = 0;
        rst    = 1;
        enable = 0;
        sel_xy = 0;
        z_full = 0;
        errors = 0;

        $readmemh("inputs.hex", mem_in);
        fd_golden = $fopen("golden.hex", "r");
        if (fd_golden == 0) begin
            $display("ERROR: No se encontro golden.hex. Ejecuta 'python golden_model.py' en esta carpeta.");
            $finish;
        end

        #40 rst = 0;

        for (idx = 0; idx < NUM_VECTORS; idx = idx + 1) begin
            scan_ret = $fscanf(fd_golden, "%h %h %h %h %h %h %h %h %h %h\n",
                               exp_x, exp_y, exp_csig, exp_ssig,
                               exp_xi, exp_xd, exp_xbcd, exp_yi, exp_yd, exp_ybcd);

            z_full    = mem_in[idx];
            angle_deg = $itor(z_full) / 65536.0;
            #10;

            // Pulso de inicio (enable) de 1 ciclo de reloj
            @(posedge clk);
            enable = 1;
            @(posedge clk);
            enable = 0;

            // Esperar a que fsmcordic termine las 16 iteraciones
            wait(done == 1'b1);
            #5;

            // --- Evaluar Coseno (sel_xy = 0) ---
            sel_xy = 0;
            #5;
            if (x_out !== exp_x || cos_sig !== exp_csig ||
                integer_out !== exp_xi || decimal_out !== exp_xd || bcd_out !== exp_xbcd) begin
                $display("FAIL COS [%0d] ang=%0.4f° | HW: %s%0d.%05d (BCD:%h) | PY: %s%0d.%05d (BCD:%h)",
                         idx, angle_deg,
                         (cos_sig && !is_zero) ? "-" : "+", integer_out, decimal_out, bcd_out,
                         exp_csig ? "-" : "+", exp_xi, exp_xd, exp_xbcd);
                errors = errors + 1;
            end

            // --- Evaluar Seno (sel_xy = 1) ---
            sel_xy = 1;
            #5;
            if (y_out !== exp_y || sen_sig !== exp_ssig ||
                integer_out !== exp_yi || decimal_out !== exp_yd || bcd_out !== exp_ybcd) begin
                $display("FAIL SEN [%0d] ang=%0.4f° | HW: %s%0d.%05d (BCD:%h) | PY: %s%0d.%05d (BCD:%h)",
                         idx, angle_deg,
                         (sen_sig && !is_zero) ? "-" : "+", integer_out, decimal_out, bcd_out,
                         exp_ssig ? "-" : "+", exp_yi, exp_yd, exp_ybcd);
                errors = errors + 1;
            end

            // Imprimir los primeros 24 casos clave como tabla de evidencia
            if (idx < 24) begin
                $display("OK [%02d] Ang=%8.2f° -> Cos=%s%0d.%05d (0x%h) | Sen=%s%0d.%05d (0x%h)",
                         idx, angle_deg,
                         exp_csig ? "-" : "+", exp_xi, exp_xd, exp_x,
                         exp_ssig ? "-" : "+", exp_yi, exp_yd, exp_y);
            end

            #20;
        end

        $fclose(fd_golden);

        if (errors == 0)
            $display("\n=== EXITO TOTAL: %0d/%0d vectores pasaron al 100%% contra Python ===", NUM_VECTORS, NUM_VECTORS);
        else
            $display("\n=== FINALIZADO CON %0d ERRORES ===", errors);

        $finish;
    end
endmodule
