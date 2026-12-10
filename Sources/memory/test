`timescale 1ns / 1ps
`default_nettype none

module shy_rom #(
    parameter integer W        = 32,
    parameter integer H        = 32,
    parameter         MEM_FILE = "shy.mem"
)(
    input  wire [9:0] sx,
    input  wire [9:0] sy,
    output wire       hit,
    output wire [1:0] r,
    output wire [1:0] g,
    output wire [1:0] b
);
    localparam integer DEPTH = W * H;

    reg [7:0] mem [0:DEPTH-1];

    initial begin
        if (MEM_FILE != "") begin
            $readmemh(MEM_FILE, mem);
        end
    end

    wire        in_bounds = (sx < W) && (sy < H);
    wire [19:0] addr      = ({10'd0, sy} * W) + {10'd0, sx};
    wire [7:0]  gray      = in_bounds ? mem[addr] : 8'd0;

    assign hit = in_bounds && (gray != 8'h00);
    assign r   = gray[7:6];
    assign g   = gray[7:6];
    assign b   = gray[7:6];
endmodule

`default_nettype wire
