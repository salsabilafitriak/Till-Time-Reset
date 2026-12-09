`timescale 1ns / 1ps
`default_nettype none

module art_rom (
    input  wire [8:0] ax,   // 0..319 (320 px wide)
    input  wire [7:0] ay,   // 0..239 (240 px tall)
    output wire       hit,
    output wire [1:0] r,
    output wire [1:0] g,
    output wire [1:0] b
);
    // 320 * 240 = 76,800 pixels (indices 0..76799)
    reg [6:0] mem [0:76799];

    initial begin
        $readmemh("intro_art.mem", mem);
    end

    wire [16:0] addr      = ({9'd0, ay} * 17'd320) + {8'd0, ax};
    wire        in_bounds = (ax < 9'd320) && (ay < 8'd240);
    wire [6:0]  px        = in_bounds ? mem[addr] : 7'd0;

    assign hit = in_bounds;
    assign r   = px[5:4];
    assign g   = px[3:2];
    assign b   = px[1:0];
endmodule

`default_nettype wire
