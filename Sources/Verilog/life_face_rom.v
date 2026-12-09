`timescale 1ns / 1ps
`default_nettype none

module life_face_rom #(
    parameter integer W = 20,
    parameter integer H = 20
)(
    input  wire       use_lost,
    input  wire [4:0] fx,
    input  wire [4:0] fy,
    output wire       hit,
    output wire [1:0] r,
    output wire [1:0] g,
    output wire [1:0] b
);
    localparam integer N = W * H;

    reg [6:0] normal_mem [0:N-1];
    reg [6:0] lost_mem   [0:N-1];

    initial begin
        $readmemh("C:/Electronic sem 3/picture/life_normal.mem", normal_mem);
        $readmemh("C:/Electronic sem 3/picture/life_lost.mem",   lost_mem);
    end

    wire       in_bounds = (fx < W[4:0]) && (fy < H[4:0]);
    wire [9:0] addr      = fy * W[4:0] + fx;
    wire [6:0] entry     = use_lost ? lost_mem[addr] : normal_mem[addr];

    assign hit = in_bounds && entry[6];
    assign r   = entry[5:4];
    assign g   = entry[3:2];
    assign b   = entry[1:0];
endmodule

`default_nettype wire
