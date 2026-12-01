module ROM #(
    parameter DATA_WIDTH = 24,
    parameter ADDR_WIDTH = 4
)(
    input  wire [ADDR_WIDTH-1:0] read_addr,
    output reg  [DATA_WIDTH-1:0] read_data
);
    // Banco de 16 registros de DATA_WIDTH bits (24 bits en Q8.16)
    reg [DATA_WIDTH-1:0] rom [0:(2**ADDR_WIDTH)-1];

    initial begin
        $readmemh("rom_data.txt", rom);
    end

    always @(*) begin
        read_data = rom[read_addr];
    end
endmodule
