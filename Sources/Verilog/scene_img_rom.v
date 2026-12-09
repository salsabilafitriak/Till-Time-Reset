`timescale 1ns / 1ps
`default_nettype none

module scene_img_rom #(
    parameter MEM_FILE = "title_art.mem"
)(
    input  wire [8:0] ax,      // 0..319 (x[9:1])
    input  wire [7:0] ay,      // 0..239 (y[8:1])
    output reg        hit,
    output reg  [1:0] r,
    output reg  [1:0] g,
    output reg  [1:0] b
);
    localparam integer WIDTH  = 320;
    localparam integer HEIGHT = 240;
    localparam integer DEPTH  = WIDTH * HEIGHT;

    (* rom_style = "block" *) reg [5:0] mem [0:DEPTH-1];

    initial begin
        $readmemh(MEM_FILE, mem);
    end

    wire [16:0] addr = ({8'd0, ay} * WIDTH) + {8'd0, ax};
    wire [5:0]  word = mem[addr];

    always @(*) begin
        if ((ax < WIDTH) && (ay < HEIGHT)) begin
            hit = 1'b1;
            r   = word[5:4];
            g   = word[3:2];
            b   = word[1:0];
        end else begin
            hit = 1'b0;
            r   = 2'd0;
            g   = 2'd0;
            b   = 2'd0;
        end
    end
endmodule

`default_nettype wire
