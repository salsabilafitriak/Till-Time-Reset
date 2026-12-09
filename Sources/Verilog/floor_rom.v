`timescale 1ns / 1ps
`default_nettype none

module floor_rom (
    input  wire [1:0] map_level, // 0: level 1 (floor_art.mem), 1: level 2 (floor2_32x32.mem), 2/3: level 3 & boss (floor3_32x32.mem)
    input  wire [4:0] ix,
    input  wire [4:0] iy,
    output reg  [1:0] r,
    output reg  [1:0] g,
    output reg  [1:0] b
);
    // 32 x 32 = 1024 entries, each 6-bit {R[1:0], G[1:0], B[1:0]}
    reg [5:0] floor1_mem [0:1023];
    reg [5:0] floor2_mem [0:1023];
    reg [5:0] floor3_mem [0:1023];

    initial begin
        $readmemh("floor_art.mem", floor1_mem);
        $readmemh("floor2_32x32.mem", floor2_mem);
        $readmemh("floor3_32x32.mem", floor3_mem);
    end

    wire [9:0] addr = {iy, ix};
    reg  [5:0] px_rgb;

    always @(*) begin
        case (map_level)
            2'd1:    px_rgb = floor2_mem[addr];
            2'd2,
            2'd3:    px_rgb = floor3_mem[addr];
            default: px_rgb = floor1_mem[addr];
        endcase

        r = px_rgb[5:4];
        g = px_rgb[3:2];
        b = px_rgb[1:0];
    end
endmodule

`default_nettype wire
