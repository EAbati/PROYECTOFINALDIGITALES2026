`timescale 1ns/1ps
 
module tb_cordic();
  logic clk;
  logic rst;
  logic enable;
  logic signed [31:0]  z_full;
  logic [23:0]  z_90;
  logic cos_sig, sen_sig;
  logic signed [23:0]  x_out, y_out;
  logic done;
 
  // DUT: Reducción de cuadrante + Núcleo CORDIC
  angle_cuadrant #(.WIDTH(32)) u_quad (
    .z_full  (z_full),
    .z_90    (z_90),
    .cos_sig (cos_sig),
    .sen_sig (sen_sig)
  );
 
  fsmcordic #(.WIDTH(24)) u_cordic (
    .clk    (clk),
    .rst    (rst),
    .enable (enable),
    .z_90   (z_90),
    .x_out  (x_out),
    .y_out  (y_out),
    .done   (done)
  );
 
  int fd_in, fd_out, seed, errors;
  logic [23:0] exp_x, exp_y;
  logic        exp_csig, exp_ssig;
  int          diff_x, diff_y;
  real         angle_deg;
 
  always #10 clk = ~clk;
 
  initial begin
    clk = 0; rst = 1; enable = 0; z_full = 0; errors = 0;
 
    seed = $urandom();
    $display("Calling Python with seed: %0d", seed);
    $system($sformatf("python golden_model.py %0d", seed));
 
    fd_in  = $fopen("inputs.hex", "r");
    fd_out = $fopen("golden.hex", "r");
 
    if (fd_in == 0 || fd_out == 0) begin
      $display("Error: Could not open hex files.");
      $finish;
    end
 
    #40 rst = 0;
 
    while (!$feof(fd_in)) begin
      if ($fscanf(fd_in, "%h", z_full) == 1) begin
        void'($fscanf(fd_out, "%h %h %h %h", exp_x, exp_y, exp_csig, exp_ssig));
        angle_deg = $itor(z_full) / 65536.0;
        #10;
 
        @(posedge clk); enable = 1;
        @(posedge clk); enable = 0;
 
        wait(done == 1'b1);
        #5;
 
        // Error absoluto en LSBs de Q8.16 (tolerancia de ±4 LSB por cuantización CORDIC)
        diff_x = (x_out > $signed(exp_x)) ? (x_out - $signed(exp_x)) : ($signed(exp_x) - x_out);
        diff_y = (y_out > $signed(exp_y)) ? (y_out - $signed(exp_y)) : ($signed(exp_y) - y_out);
 
        // Ignorar signo si la magnitud es prácticamente cero (<= 4 LSB, ej. 90°, 180°, 270°)
        if (diff_x > 4 || diff_y > 4 ||
           (exp_x > 4 && cos_sig !== exp_csig) ||
           (exp_y > 4 && sen_sig !== exp_ssig)) begin
          $error("Mismatch! Ang=%0.3f° | DUT: x=%s0x%h y=%s0x%h | Golden: x=%s0x%h y=%s0x%h",
                 angle_deg,
                 cos_sig ? "-" : "+", x_out, sen_sig ? "-" : "+", y_out,
                 exp_csig ? "-" : "+", exp_x, exp_ssig ? "-" : "+", exp_y);
          errors++;
        end else begin
          $display("Pass: Ang=%8.3f° | x=%s0x%h (err=%0d LSB) | y=%s0x%h (err=%0d LSB)",
                   angle_deg,
                   cos_sig ? "-" : "+", x_out, diff_x,
                   sen_sig ? "-" : "+", y_out, diff_y);
        end
        #20;
      end
    end
 
    $fclose(fd_in);
    $fclose(fd_out);
    if (errors == 0) $display("\nALL VECTORS PASSED!");
    $finish;
  end
endmodule
