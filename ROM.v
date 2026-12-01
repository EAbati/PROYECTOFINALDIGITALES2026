module ROM #(
    parameter DATA_WIDTH = 24,
    parameter ADDR_WIDTH = 4
)(
    input  wire [ADDR_WIDTH-1:0] read_addr,
    output reg  [DATA_WIDTH-1:0] read_data
);
    reg [DATA_WIDTH-1:0] rom [0:(2**ADDR_WIDTH)-1];

    initial begin
        $readmemh("rom_data.txt", rom);
    end

    always @(*) begin
        read_data = rom[read_addr];
    end
endmodule
