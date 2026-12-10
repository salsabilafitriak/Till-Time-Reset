`timescale 1ns / 1ps
`default_nettype none

module text_overlay #(
    parameter [9:0]   X0    = 10'd16,
    parameter [9:0]   Y0    = 10'd462,
    parameter integer SCALE = 1,
    parameter integer LEN   = 72
)(
    input  wire [9:0] x,
    input  wire [9:0] y,
    input  wire [7:0] ch,
    output wire       hit
);
    function [7:0] font_row(input [7:0] c, input [2:0] row);
        case (c)
            8'd32 : case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h00; 3'd3: font_row=8'h00; 3'd4: font_row=8'h00; 3'd5: font_row=8'h00; 3'd6: font_row=8'h00; default: font_row=8'h00; endcase // ' '
            8'd33 : case (row) 3'd0: font_row=8'h30; 3'd1: font_row=8'h30; 3'd2: font_row=8'h30; 3'd3: font_row=8'h30; 3'd4: font_row=8'h30; 3'd5: font_row=8'h00; 3'd6: font_row=8'h30; default: font_row=8'h00; endcase // '!'
            8'd34 : case (row) 3'd0: font_row=8'h66; 3'd1: font_row=8'h66; 3'd2: font_row=8'h24; 3'd3: font_row=8'h00; 3'd4: font_row=8'h00; 3'd5: font_row=8'h00; 3'd6: font_row=8'h00; default: font_row=8'h00; endcase // '"'
            8'd39 : case (row) 3'd0: font_row=8'h30; 3'd1: font_row=8'h30; 3'd2: font_row=8'h10; 3'd3: font_row=8'h00; 3'd4: font_row=8'h00; 3'd5: font_row=8'h00; 3'd6: font_row=8'h00; default: font_row=8'h00; endcase // '''
            8'd40 : case (row) 3'd0: font_row=8'h18; 3'd1: font_row=8'h30; 3'd2: font_row=8'h60; 3'd3: font_row=8'h60; 3'd4: font_row=8'h60; 3'd5: font_row=8'h30; 3'd6: font_row=8'h18; default: font_row=8'h00; endcase // '('
            8'd41 : case (row) 3'd0: font_row=8'h60; 3'd1: font_row=8'h30; 3'd2: font_row=8'h18; 3'd3: font_row=8'h18; 3'd4: font_row=8'h18; 3'd5: font_row=8'h30; 3'd6: font_row=8'h60; default: font_row=8'h00; endcase // ')'
            8'd44 : case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h00; 3'd3: font_row=8'h00; 3'd4: font_row=8'h00; 3'd5: font_row=8'h30; 3'd6: font_row=8'h30; default: font_row=8'h60; endcase // ','
            8'd45 : case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h00; 3'd3: font_row=8'h7E; 3'd4: font_row=8'h00; 3'd5: font_row=8'h00; 3'd6: font_row=8'h00; default: font_row=8'h00; endcase // '-'
            8'd46 : case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h00; 3'd3: font_row=8'h00; 3'd4: font_row=8'h00; 3'd5: font_row=8'h30; 3'd6: font_row=8'h30; default: font_row=8'h00; endcase // '.'
            8'd47 : case (row) 3'd0: font_row=8'h06; 3'd1: font_row=8'h0C; 3'd2: font_row=8'h18; 3'd3: font_row=8'h30; 3'd4: font_row=8'h60; 3'd5: font_row=8'hC0; 3'd6: font_row=8'h80; default: font_row=8'h00; endcase // '/'
            8'd48 : case (row) 3'd0: font_row=8'h7C; 3'd1: font_row=8'hC6; 3'd2: font_row=8'hCE; 3'd3: font_row=8'hD6; 3'd4: font_row=8'hE6; 3'd5: font_row=8'hC6; 3'd6: font_row=8'h7C; default: font_row=8'h00; endcase // '0'
            8'd49 : case (row) 3'd0: font_row=8'h30; 3'd1: font_row=8'h70; 3'd2: font_row=8'h30; 3'd3: font_row=8'h30; 3'd4: font_row=8'h30; 3'd5: font_row=8'h30; 3'd6: font_row=8'hFC; default: font_row=8'h00; endcase // '1'
            8'd50 : case (row) 3'd0: font_row=8'h78; 3'd1: font_row=8'hCC; 3'd2: font_row=8'h0C; 3'd3: font_row=8'h38; 3'd4: font_row=8'h60; 3'd5: font_row=8'hCC; 3'd6: font_row=8'hFC; default: font_row=8'h00; endcase // '2'
            8'd51 : case (row) 3'd0: font_row=8'h78; 3'd1: font_row=8'hCC; 3'd2: font_row=8'h0C; 3'd3: font_row=8'h38; 3'd4: font_row=8'h0C; 3'd5: font_row=8'hCC; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // '3'
            8'd52 : case (row) 3'd0: font_row=8'h1C; 3'd1: font_row=8'h3C; 3'd2: font_row=8'h6C; 3'd3: font_row=8'hCC; 3'd4: font_row=8'hFE; 3'd5: font_row=8'h0C; 3'd6: font_row=8'h1E; default: font_row=8'h00; endcase // '4'
            8'd53 : case (row) 3'd0: font_row=8'hFC; 3'd1: font_row=8'hC0; 3'd2: font_row=8'hF8; 3'd3: font_row=8'h0C; 3'd4: font_row=8'h0C; 3'd5: font_row=8'hCC; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // '5'
            8'd54 : case (row) 3'd0: font_row=8'h38; 3'd1: font_row=8'h60; 3'd2: font_row=8'hC0; 3'd3: font_row=8'hF8; 3'd4: font_row=8'hCC; 3'd5: font_row=8'hCC; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // '6'
            8'd55 : case (row) 3'd0: font_row=8'hFC; 3'd1: font_row=8'hCC; 3'd2: font_row=8'h0C; 3'd3: font_row=8'h18; 3'd4: font_row=8'h30; 3'd5: font_row=8'h30; 3'd6: font_row=8'h30; default: font_row=8'h00; endcase // '7'
            8'd56 : case (row) 3'd0: font_row=8'h78; 3'd1: font_row=8'hCC; 3'd2: font_row=8'hCC; 3'd3: font_row=8'h78; 3'd4: font_row=8'hCC; 3'd5: font_row=8'hCC; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // '8'
            8'd57 : case (row) 3'd0: font_row=8'h78; 3'd1: font_row=8'hCC; 3'd2: font_row=8'hCC; 3'd3: font_row=8'h7C; 3'd4: font_row=8'h0C; 3'd5: font_row=8'h18; 3'd6: font_row=8'h70; default: font_row=8'h00; endcase // '9'
            8'd58 : case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h30; 3'd2: font_row=8'h30; 3'd3: font_row=8'h00; 3'd4: font_row=8'h00; 3'd5: font_row=8'h30; 3'd6: font_row=8'h30; default: font_row=8'h00; endcase // ':'
            8'd59 : case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h30; 3'd2: font_row=8'h30; 3'd3: font_row=8'h00; 3'd4: font_row=8'h00; 3'd5: font_row=8'h30; 3'd6: font_row=8'h30; default: font_row=8'h60; endcase // ';'
            8'd60 : case (row) 3'd0: font_row=8'h0C; 3'd1: font_row=8'h18; 3'd2: font_row=8'h30; 3'd3: font_row=8'h60; 3'd4: font_row=8'h30; 3'd5: font_row=8'h18; 3'd6: font_row=8'h0C; default: font_row=8'h00; endcase // '<'
            8'd62 : case (row) 3'd0: font_row=8'h60; 3'd1: font_row=8'h30; 3'd2: font_row=8'h18; 3'd3: font_row=8'h0C; 3'd4: font_row=8'h18; 3'd5: font_row=8'h30; 3'd6: font_row=8'h60; default: font_row=8'h00; endcase // '>'
            8'd63 : case (row) 3'd0: font_row=8'h78; 3'd1: font_row=8'hCC; 3'd2: font_row=8'h0C; 3'd3: font_row=8'h18; 3'd4: font_row=8'h30; 3'd5: font_row=8'h00; 3'd6: font_row=8'h30; default: font_row=8'h00; endcase // '?'
            8'd65 : case (row) 3'd0: font_row=8'h30; 3'd1: font_row=8'h78; 3'd2: font_row=8'hCC; 3'd3: font_row=8'hCC; 3'd4: font_row=8'hFC; 3'd5: font_row=8'hCC; 3'd6: font_row=8'hCC; default: font_row=8'h00; endcase // 'A'
            8'd66 : case (row) 3'd0: font_row=8'hFC; 3'd1: font_row=8'h66; 3'd2: font_row=8'h66; 3'd3: font_row=8'h7C; 3'd4: font_row=8'h66; 3'd5: font_row=8'h66; 3'd6: font_row=8'hFC; default: font_row=8'h00; endcase // 'B'
            8'd67 : case (row) 3'd0: font_row=8'h3C; 3'd1: font_row=8'h66; 3'd2: font_row=8'hC0; 3'd3: font_row=8'hC0; 3'd4: font_row=8'hC0; 3'd5: font_row=8'h66; 3'd6: font_row=8'h3C; default: font_row=8'h00; endcase // 'C'
            8'd68 : case (row) 3'd0: font_row=8'hF8; 3'd1: font_row=8'h6C; 3'd2: font_row=8'h66; 3'd3: font_row=8'h66; 3'd4: font_row=8'h66; 3'd5: font_row=8'h6C; 3'd6: font_row=8'hF8; default: font_row=8'h00; endcase // 'D'
            8'd69 : case (row) 3'd0: font_row=8'hFE; 3'd1: font_row=8'h62; 3'd2: font_row=8'h68; 3'd3: font_row=8'h78; 3'd4: font_row=8'h68; 3'd5: font_row=8'h62; 3'd6: font_row=8'hFE; default: font_row=8'h00; endcase // 'E'
            8'd70 : case (row) 3'd0: font_row=8'hFE; 3'd1: font_row=8'h62; 3'd2: font_row=8'h68; 3'd3: font_row=8'h78; 3'd4: font_row=8'h68; 3'd5: font_row=8'h60; 3'd6: font_row=8'hF0; default: font_row=8'h00; endcase // 'F'
            8'd71 : case (row) 3'd0: font_row=8'h3C; 3'd1: font_row=8'h66; 3'd2: font_row=8'hC0; 3'd3: font_row=8'hC0; 3'd4: font_row=8'hCE; 3'd5: font_row=8'h66; 3'd6: font_row=8'h3E; default: font_row=8'h00; endcase // 'G'
            8'd72 : case (row) 3'd0: font_row=8'hCC; 3'd1: font_row=8'hCC; 3'd2: font_row=8'hCC; 3'd3: font_row=8'hFC; 3'd4: font_row=8'hCC; 3'd5: font_row=8'hCC; 3'd6: font_row=8'hCC; default: font_row=8'h00; endcase // 'H'
            8'd73 : case (row) 3'd0: font_row=8'h78; 3'd1: font_row=8'h30; 3'd2: font_row=8'h30; 3'd3: font_row=8'h30; 3'd4: font_row=8'h30; 3'd5: font_row=8'h30; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // 'I'
            8'd74 : case (row) 3'd0: font_row=8'h1E; 3'd1: font_row=8'h0C; 3'd2: font_row=8'h0C; 3'd3: font_row=8'h0C; 3'd4: font_row=8'hCC; 3'd5: font_row=8'hCC; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // 'J'
            8'd75 : case (row) 3'd0: font_row=8'hE6; 3'd1: font_row=8'h66; 3'd2: font_row=8'h6C; 3'd3: font_row=8'h78; 3'd4: font_row=8'h6C; 3'd5: font_row=8'h66; 3'd6: font_row=8'hE6; default: font_row=8'h00; endcase // 'K'
            8'd76 : case (row) 3'd0: font_row=8'hF0; 3'd1: font_row=8'h60; 3'd2: font_row=8'h60; 3'd3: font_row=8'h60; 3'd4: font_row=8'h62; 3'd5: font_row=8'h66; 3'd6: font_row=8'hFE; default: font_row=8'h00; endcase // 'L'
            8'd77 : case (row) 3'd0: font_row=8'hC6; 3'd1: font_row=8'hEE; 3'd2: font_row=8'hFE; 3'd3: font_row=8'hFE; 3'd4: font_row=8'hD6; 3'd5: font_row=8'hC6; 3'd6: font_row=8'hC6; default: font_row=8'h00; endcase // 'M'
            8'd78 : case (row) 3'd0: font_row=8'hC6; 3'd1: font_row=8'hE6; 3'd2: font_row=8'hF6; 3'd3: font_row=8'hDE; 3'd4: font_row=8'hCE; 3'd5: font_row=8'hC6; 3'd6: font_row=8'hC6; default: font_row=8'h00; endcase // 'N'
            8'd79 : case (row) 3'd0: font_row=8'h7C; 3'd1: font_row=8'hC6; 3'd2: font_row=8'hC6; 3'd3: font_row=8'hC6; 3'd4: font_row=8'hC6; 3'd5: font_row=8'hC6; 3'd6: font_row=8'h7C; default: font_row=8'h00; endcase // 'O'
            8'd80 : case (row) 3'd0: font_row=8'hFC; 3'd1: font_row=8'h66; 3'd2: font_row=8'h66; 3'd3: font_row=8'h7C; 3'd4: font_row=8'h60; 3'd5: font_row=8'h60; 3'd6: font_row=8'hF0; default: font_row=8'h00; endcase // 'P'
            8'd81 : case (row) 3'd0: font_row=8'h78; 3'd1: font_row=8'hCC; 3'd2: font_row=8'hCC; 3'd3: font_row=8'hCC; 3'd4: font_row=8'hDC; 3'd5: font_row=8'h78; 3'd6: font_row=8'h1C; default: font_row=8'h00; endcase // 'Q'
            8'd82 : case (row) 3'd0: font_row=8'hFC; 3'd1: font_row=8'h66; 3'd2: font_row=8'h66; 3'd3: font_row=8'h7C; 3'd4: font_row=8'h6C; 3'd5: font_row=8'h66; 3'd6: font_row=8'hE6; default: font_row=8'h00; endcase // 'R'
            8'd83 : case (row) 3'd0: font_row=8'h78; 3'd1: font_row=8'hCC; 3'd2: font_row=8'hE0; 3'd3: font_row=8'h70; 3'd4: font_row=8'h1C; 3'd5: font_row=8'hCC; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // 'S'
            8'd84 : case (row) 3'd0: font_row=8'hFE; 3'd1: font_row=8'h30; 3'd2: font_row=8'h30; 3'd3: font_row=8'h30; 3'd4: font_row=8'h30; 3'd5: font_row=8'h30; 3'd6: font_row=8'h30; default: font_row=8'h00; endcase // 'T'
            8'd85 : case (row) 3'd0: font_row=8'hCC; 3'd1: font_row=8'hCC; 3'd2: font_row=8'hCC; 3'd3: font_row=8'hCC; 3'd4: font_row=8'hCC; 3'd5: font_row=8'hCC; 3'd6: font_row=8'hFC; default: font_row=8'h00; endcase // 'U'
            8'd86 : case (row) 3'd0: font_row=8'hCC; 3'd1: font_row=8'hCC; 3'd2: font_row=8'hCC; 3'd3: font_row=8'hCC; 3'd4: font_row=8'hCC; 3'd5: font_row=8'h78; 3'd6: font_row=8'h30; default: font_row=8'h00; endcase // 'V'
            8'd87 : case (row) 3'd0: font_row=8'hC6; 3'd1: font_row=8'hC6; 3'd2: font_row=8'hC6; 3'd3: font_row=8'hD6; 3'd4: font_row=8'hFE; 3'd5: font_row=8'hEE; 3'd6: font_row=8'hC6; default: font_row=8'h00; endcase // 'W'
            8'd88 : case (row) 3'd0: font_row=8'hC6; 3'd1: font_row=8'h6C; 3'd2: font_row=8'h38; 3'd3: font_row=8'h38; 3'd4: font_row=8'h6C; 3'd5: font_row=8'hC6; 3'd6: font_row=8'hC6; default: font_row=8'h00; endcase // 'X'
            8'd89 : case (row) 3'd0: font_row=8'hCC; 3'd1: font_row=8'hCC; 3'd2: font_row=8'hCC; 3'd3: font_row=8'h78; 3'd4: font_row=8'h30; 3'd5: font_row=8'h30; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // 'Y'
            8'd90 : case (row) 3'd0: font_row=8'hFE; 3'd1: font_row=8'hC6; 3'd2: font_row=8'h8C; 3'd3: font_row=8'h18; 3'd4: font_row=8'h32; 3'd5: font_row=8'h66; 3'd6: font_row=8'hFE; default: font_row=8'h00; endcase // 'Z'
            8'd91 : case (row) 3'd0: font_row=8'h78; 3'd1: font_row=8'h60; 3'd2: font_row=8'h60; 3'd3: font_row=8'h60; 3'd4: font_row=8'h60; 3'd5: font_row=8'h60; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // '['
            8'd93 : case (row) 3'd0: font_row=8'h78; 3'd1: font_row=8'h18; 3'd2: font_row=8'h18; 3'd3: font_row=8'h18; 3'd4: font_row=8'h18; 3'd5: font_row=8'h18; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // ']'
            8'd95 : case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h00; 3'd3: font_row=8'h00; 3'd4: font_row=8'h00; 3'd5: font_row=8'h00; 3'd6: font_row=8'h00; default: font_row=8'hFF; endcase // '_'
            8'd97 : case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h78; 3'd3: font_row=8'h0C; 3'd4: font_row=8'h7C; 3'd5: font_row=8'hCC; 3'd6: font_row=8'h76; default: font_row=8'h00; endcase // 'a'
            8'd98 : case (row) 3'd0: font_row=8'hE0; 3'd1: font_row=8'h60; 3'd2: font_row=8'h7C; 3'd3: font_row=8'h66; 3'd4: font_row=8'h66; 3'd5: font_row=8'h66; 3'd6: font_row=8'hDC; default: font_row=8'h00; endcase // 'b'
            8'd99 : case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h7C; 3'd3: font_row=8'hC6; 3'd4: font_row=8'hC0; 3'd5: font_row=8'hC6; 3'd6: font_row=8'h7C; default: font_row=8'h00; endcase // 'c'
            8'd100: case (row) 3'd0: font_row=8'h1C; 3'd1: font_row=8'h0C; 3'd2: font_row=8'h6C; 3'd3: font_row=8'hCC; 3'd4: font_row=8'hCC; 3'd5: font_row=8'hCC; 3'd6: font_row=8'h76; default: font_row=8'h00; endcase // 'd'
            8'd101: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h7C; 3'd3: font_row=8'hC6; 3'd4: font_row=8'hFE; 3'd5: font_row=8'hC0; 3'd6: font_row=8'h7C; default: font_row=8'h00; endcase // 'e'
            8'd102: case (row) 3'd0: font_row=8'h38; 3'd1: font_row=8'h6C; 3'd2: font_row=8'h60; 3'd3: font_row=8'hF0; 3'd4: font_row=8'h60; 3'd5: font_row=8'h60; 3'd6: font_row=8'hF0; default: font_row=8'h00; endcase // 'f'
            8'd103: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h76; 3'd3: font_row=8'hCC; 3'd4: font_row=8'hCC; 3'd5: font_row=8'h7C; 3'd6: font_row=8'h0C; default: font_row=8'hF8; endcase // 'g'
            8'd104: case (row) 3'd0: font_row=8'hE0; 3'd1: font_row=8'h60; 3'd2: font_row=8'h6C; 3'd3: font_row=8'h76; 3'd4: font_row=8'h66; 3'd5: font_row=8'h66; 3'd6: font_row=8'hE6; default: font_row=8'h00; endcase // 'h'
            8'd105: case (row) 3'd0: font_row=8'h30; 3'd1: font_row=8'h00; 3'd2: font_row=8'h70; 3'd3: font_row=8'h30; 3'd4: font_row=8'h30; 3'd5: font_row=8'h30; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // 'i'
            8'd106: case (row) 3'd0: font_row=8'h0C; 3'd1: font_row=8'h00; 3'd2: font_row=8'h0C; 3'd3: font_row=8'h0C; 3'd4: font_row=8'h0C; 3'd5: font_row=8'hCC; 3'd6: font_row=8'hCC; default: font_row=8'h78; endcase // 'j'
            8'd107: case (row) 3'd0: font_row=8'hE0; 3'd1: font_row=8'h60; 3'd2: font_row=8'h66; 3'd3: font_row=8'h6C; 3'd4: font_row=8'h78; 3'd5: font_row=8'h6C; 3'd6: font_row=8'hE6; default: font_row=8'h00; endcase // 'k'
            8'd108: case (row) 3'd0: font_row=8'h70; 3'd1: font_row=8'h30; 3'd2: font_row=8'h30; 3'd3: font_row=8'h30; 3'd4: font_row=8'h30; 3'd5: font_row=8'h30; 3'd6: font_row=8'h78; default: font_row=8'h00; endcase // 'l'
            8'd109: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'hEC; 3'd3: font_row=8'hFE; 3'd4: font_row=8'hD6; 3'd5: font_row=8'hD6; 3'd6: font_row=8'hD6; default: font_row=8'h00; endcase // 'm'
            8'd110: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'hDC; 3'd3: font_row=8'h66; 3'd4: font_row=8'h66; 3'd5: font_row=8'h66; 3'd6: font_row=8'h66; default: font_row=8'h00; endcase // 'n'
            8'd111: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h7C; 3'd3: font_row=8'hC6; 3'd4: font_row=8'hC6; 3'd5: font_row=8'hC6; 3'd6: font_row=8'h7C; default: font_row=8'h00; endcase // 'o'
            8'd112: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'hDC; 3'd3: font_row=8'h66; 3'd4: font_row=8'h66; 3'd5: font_row=8'h7C; 3'd6: font_row=8'h60; default: font_row=8'hF0; endcase // 'p'
            8'd113: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h76; 3'd3: font_row=8'hCC; 3'd4: font_row=8'hCC; 3'd5: font_row=8'h7C; 3'd6: font_row=8'h0C; default: font_row=8'h1E; endcase // 'q'
            8'd114: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'hDC; 3'd3: font_row=8'h76; 3'd4: font_row=8'h66; 3'd5: font_row=8'h60; 3'd6: font_row=8'hF0; default: font_row=8'h00; endcase // 'r'
            8'd115: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'h7C; 3'd3: font_row=8'hC0; 3'd4: font_row=8'h7C; 3'd5: font_row=8'h06; 3'd6: font_row=8'hFC; default: font_row=8'h00; endcase // 's'
            8'd116: case (row) 3'd0: font_row=8'h30; 3'd1: font_row=8'h30; 3'd2: font_row=8'hFC; 3'd3: font_row=8'h30; 3'd4: font_row=8'h30; 3'd5: font_row=8'h36; 3'd6: font_row=8'h1C; default: font_row=8'h00; endcase // 't'
            8'd117: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'hCC; 3'd3: font_row=8'hCC; 3'd4: font_row=8'hCC; 3'd5: font_row=8'hCC; 3'd6: font_row=8'h76; default: font_row=8'h00; endcase // 'u'
            8'd118: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'hCC; 3'd3: font_row=8'hCC; 3'd4: font_row=8'hCC; 3'd5: font_row=8'h78; 3'd6: font_row=8'h30; default: font_row=8'h00; endcase // 'v'
            8'd119: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'hC6; 3'd3: font_row=8'hD6; 3'd4: font_row=8'hD6; 3'd5: font_row=8'hFE; 3'd6: font_row=8'h6C; default: font_row=8'h00; endcase // 'w'
            8'd120: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'hC6; 3'd3: font_row=8'h6C; 3'd4: font_row=8'h38; 3'd5: font_row=8'h6C; 3'd6: font_row=8'hC6; default: font_row=8'h00; endcase // 'x'
            8'd121: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'hCC; 3'd3: font_row=8'hCC; 3'd4: font_row=8'hCC; 3'd5: font_row=8'h7C; 3'd6: font_row=8'h0C; default: font_row=8'hF8; endcase // 'y'
            8'd122: case (row) 3'd0: font_row=8'h00; 3'd1: font_row=8'h00; 3'd2: font_row=8'hFC; 3'd3: font_row=8'h98; 3'd4: font_row=8'h30; 3'd5: font_row=8'h64; 3'd6: font_row=8'hFC; default: font_row=8'h00; endcase // 'z'
            default: font_row = 8'h00;
        endcase
    endfunction

    localparam integer CHAR_PX = 8 * SCALE;
    localparam integer TEXT_W  = LEN * CHAR_PX;
    localparam integer TEXT_H  = 8 * SCALE;

    wire [9:0] dx = x - X0;
    wire [9:0] dy = y - Y0;

    wire       in_box = (x >= X0) && (x < (X0 + TEXT_W[9:0])) &&
                        (y >= Y0) && (y < (Y0 + TEXT_H[9:0]));

    wire [9:0] col_q = (SCALE == 8) ? {3'b000, dx[9:3]} :
                       (SCALE == 7) ? (dx / 10'd7) :
                       (SCALE == 6) ? (dx / 10'd6) :
                       (SCALE == 5) ? (dx / 10'd5) :
                       (SCALE == 4) ? {2'b00, dx[9:2]} :
                       (SCALE == 3) ? (dx / 10'd3) :
                       (SCALE == 2) ? {1'b0, dx[9:1]} : dx;
    wire [9:0] row_q = (SCALE == 8) ? {3'b000, dy[9:3]} :
                       (SCALE == 7) ? (dy / 10'd7) :
                       (SCALE == 6) ? (dy / 10'd6) :
                       (SCALE == 5) ? (dy / 10'd5) :
                       (SCALE == 4) ? {2'b00, dy[9:2]} :
                       (SCALE == 3) ? (dy / 10'd3) :
                       (SCALE == 2) ? {1'b0, dy[9:1]} : dy;

    wire [2:0] col = col_q[2:0];
    wire [2:0] row = row_q[2:0];

    wire [7:0] bits = font_row(ch, row);
    assign hit = in_box && bits[3'd7 - col];

endmodule

`default_nettype wire
