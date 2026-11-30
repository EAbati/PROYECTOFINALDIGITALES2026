module separador_decimales#(parameter WIDTH=24)(
    input signed [WIDTH-1:0] x_out;
    input signed [WIDTH-1:0] y_out;
    output reg [7:0] x_integer;
    output reg [16:0] x_decimal;
    output reg [7:0] y_integer;
    output reg [16:0] y_decimal;
);
    
endmodule