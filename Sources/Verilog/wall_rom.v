`timescale 1ns / 1ps
`default_nettype none

module wall_rom (
    input  wire [1:0] map_level, // 0: level 1 (wall_art.mem), 1: level 2 (wall2_32x32.mem), 2/3: level 3 & boss (wall3_32x32.mem)
    input  wire [4:0] ix,
    input  wire [4:0] iy,
    output reg  [1:0] r,
    output reg  [1:0] g,
    output reg  [1:0] b
);
    // 32 x 32 = 1024 entries, each 6-bit {R[1:0], G[1:0], B[1:0]}
    reg [5:0] wall1_mem [0:1023];
    reg [5:0] wall2_mem [0:1023];
    reg [5:0] wall3_mem [0:1023];

    initial begin
        $readmemh("wall_art.mem", wall1_mem);
        $readmemh("wall2_32x32.mem", wall2_mem);
        $readmemh("wall3_32x32.mem", wall3_mem);
    end

    wire [9:0] addr = {iy, ix};
    reg  [5:0] px_rgb;

    always @(*) begin
        case (map_level)
            2'd1:    px_rgb = wall2_mem[addr];
            2'd2,
            2'd3:    px_rgb = wall3_mem[addr];
            default: px_rgb = wall1_mem[addr];
        endcase

        r = px_rgb[5:4];
        g = px_rgb[3:2];
        b = px_rgb[1:0];
    end
endmodule

`default_nettype wire
