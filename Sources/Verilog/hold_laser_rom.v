`timescale 1ns / 1ps
`default_nettype none

module hold_button_rom (
    input  wire [4:0] ix,
    input  wire [4:0] iy,
    output wire       hit,
    output wire [1:0] r,
    output wire [1:0] g,
    output wire [1:0] b
);
    reg [6:0] btn_mem [0:1023];

    initial begin
        $readmemh("C:/Electronic sem 3/picture/hold_button.mem", btn_mem);
    end

    wire [9:0] addr  = {iy, ix};
    wire [6:0] entry = btn_mem[addr];

    assign hit = entry[6];
    assign r   = entry[5:4];
    assign g   = entry[3:2];
    assign b   = entry[1:0];
endmodule

module laser_door_rom (
    input  wire [4:0] ix,
    input  wire [4:0] iy,
    output wire       hit,
    output wire [1:0] r,
    output wire [1:0] g,
    output wire [1:0] b
);
    reg [6:0] door_mem [0:1023];

    initial begin
        $readmemh("C:/Electronic sem 3/picture/laser_door.mem", door_mem);
    end

    wire [9:0] addr  = {iy, ix};
    wire [6:0] entry = door_mem[addr];

    assign hit = entry[6];
    assign r   = entry[5:4];
    assign g   = entry[3:2];
    assign b   = entry[1:0];
endmodule

`default_nettype wire
