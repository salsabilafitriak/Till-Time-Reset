`timescale 1ns / 1ps
`default_nettype none

// Goal picture ROM: one 32x32 tile.
//   level 0 -> flower  (goal_flower.mem)
//   level 1 -> diamond (goal_diamond.mem)
//   level 2 -> animated character (goal_girl1.mem / goal_girl2.mem)
//   other   -> flower
// Pixel format (7 bits): {hit, R[1:0], G[1:0], B[1:0]}
module goal_rom #(
    parameter integer W = 32,   // kept for compatibility, tile is always 32x32
    parameter integer H = 32
)(
    input  wire [1:0] level,
    input  wire [6:0] tick,
    input  wire [4:0] gx,       // 0..31 inside the tile
    input  wire [4:0] gy,       // 0..31 inside the tile
    output wire       hit,
    output wire [1:0] r,
    output wire [1:0] g,
    output wire [1:0] b
);
    reg [6:0] flower_mem  [0:1023];
    reg [6:0] diamond_mem [0:1023];
    reg [6:0] girl1_mem   [0:1023];
    reg [6:0] girl2_mem   [0:1023];

    initial begin
        $readmemh("C:/Electronic sem 3/picture/goal_flower.mem",  flower_mem);
        $readmemh("C:/Electronic sem 3/picture/goal_diamond.mem", diamond_mem);
        $readmemh("C:/Electronic sem 3/picture/goal_girl1.mem",   girl1_mem);
        $readmemh("C:/Electronic sem 3/picture/goal_girl2.mem",   girl2_mem);
    end

    // Toggle frame every 8 ticks (use tick[4] if head movement feels too fast)
    wire       girl_frame = tick[3];
    wire [9:0] addr       = {gy, gx};
    wire [6:0] girl_entry = girl_frame ? girl2_mem[addr] : girl1_mem[addr];
    wire [6:0] entry      = (level == 2'd1) ? diamond_mem[addr] :
                            (level == 2'd2) ? girl_entry        :
                                              flower_mem[addr];

    assign hit = entry[6];
    assign r   = entry[5:4];
    assign g   = entry[3:2];
    assign b   = entry[1:0];

    wire _unused = &{W[0], H[0], 1'b0};
endmodule

`default_nettype wire
