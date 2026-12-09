`default_nettype none

// Animated character sprite ROM: 4 frames of 32x32 pixels (player_sprite.mem)
// Pixel format (7 bits): {hit, R[1:0], G[1:0], B[1:0]}
module sprite_rom (
    input  wire [1:0] frame,  // animation frame 0..3
    input  wire [4:0] ix,     // 0..31 inside the tile
    input  wire [4:0] iy,     // 0..31 inside the tile
    output wire       hit,
    output wire [1:0] r,
    output wire [1:0] g,
    output wire [1:0] b
);
    (* rom_style = "distributed" *) reg [6:0] mem [0:4095];
    initial $readmemh("player_sprite.mem", mem);

    wire [6:0] px = mem[{frame, iy, ix}];
    assign hit = px[6];
    assign r   = px[5:4];
    assign g   = px[3:2];
    assign b   = px[1:0];
endmodule
