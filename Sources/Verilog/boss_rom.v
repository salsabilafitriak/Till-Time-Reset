`timescale 1ns / 1ps
`default_nettype none

// Boss sprite ROM: 96 x 64 pixels (3 x 2 tiles), one pixel per line in boss_sprite.mem
// (6144 lines, hex). Accepted pixel formats:
//   6-bit {R[1:0], G[1:0], B[1:0]}        -> hit = 1 when colour != 0 (00 = transparent)
//   7-bit {hit, R[1:0], G[1:0], B[1:0]}   -> hit = 1 when bit 6 is set OR colour != 0
module boss_rom (
    input  wire [6:0] bx,    // 0..95  x inside the sprite
    input  wire [5:0] by,    // 0..63  y inside the sprite
    output wire       hit,
    output wire [1:0] r,
    output wire [1:0] g,
    output wire [1:0] b
);
    (* rom_style = "distributed" *) reg [6:0] mem [0:6143];
    initial $readmemh("boss_sprite.mem", mem);

    // address = by*96 + bx  (96 = 64 + 32)
    wire [12:0] addr = {1'b0, by, 6'b000000} + {2'b00, by, 5'b00000} + {6'b000000, bx};

    wire [6:0] px = mem[addr];
    assign hit = px[6] | (px[5:0] != 6'd0);
    assign r   = px[5:4];
    assign g   = px[3:2];
    assign b   = px[1:0];
endmodule

`default_nettype wire
