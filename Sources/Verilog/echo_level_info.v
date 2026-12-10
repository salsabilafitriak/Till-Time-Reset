`timescale 1ns / 1ps
`default_nettype none

module echo_level_info (
    input  wire [1:0] level,
    input  wire [3:0] var_sel,
    output reg  [4:0] sx, output reg [3:0] sy,
    output reg  [4:0] ax, output reg [3:0] ay,
    output reg  [4:0] bx, output reg [3:0] by,
    output reg  [4:0] ex, output reg [3:0] ey
);
    always @* begin
        sx = 5'd1;  sy = 4'd1;
        ex = 5'd17; ey = 4'd6;
        ax = 5'd3;  ay = 4'd6;
        bx = 5'd31; by = 4'd15;   // no B button on Level 1

        case (level)
            // Level 1: 16 variations - 1 Button (A) + 1 Laser Door (a)
            2'd0: begin
                sx = 5'd1;  sy = 4'd1;
                ex = 5'd17; ey = 4'd6;
                bx = 5'd31; by = 4'd15;
                case (var_sel)
                    4'd0 : begin ax = 5'd3; ay = 4'd6;  end
                    4'd1 : begin ax = 5'd3; ay = 4'd9;  end
                    4'd2 : begin ax = 5'd6; ay = 4'd2;  end
                    4'd3 : begin ax = 5'd2; ay = 4'd10; end
                    4'd4 : begin ax = 5'd7; ay = 4'd10; end
                    4'd5 : begin ax = 5'd7; ay = 4'd3;  end
                    4'd6 : begin ax = 5'd2; ay = 4'd5;  end
                    4'd7 : begin ax = 5'd5; ay = 4'd8;  end
                    4'd8 : begin ax = 5'd3; ay = 4'd10; end
                    4'd9 : begin ax = 5'd7; ay = 4'd6;  end
                    4'd10: begin ax = 5'd2; ay = 4'd7;  end
                    4'd11: begin ax = 5'd6; ay = 4'd9;  end
                    4'd12: begin ax = 5'd7; ay = 4'd2;  end
                    4'd13: begin ax = 5'd2; ay = 4'd10; end
                    4'd14: begin ax = 5'd3; ay = 4'd4;  end
                    4'd15: begin ax = 5'd7; ay = 4'd10; end
                endcase
            end

            // Level 2: 16 variations - 2 Buttons (A, B) + 2 Laser Doors (a, b)
            2'd1: begin
                sx = 5'd1;  sy = 4'd1;
                ex = 5'd17; ey = 4'd6;
                case (var_sel)
                    4'd0 : begin ax = 5'd2; ay = 4'd6;  bx = 5'd9;  by = 4'd10; end
                    4'd1 : begin ax = 5'd3; ay = 4'd9;  bx = 5'd9;  by = 4'd2;  end
                    4'd2 : begin ax = 5'd3; ay = 4'd3;  bx = 5'd11; by = 4'd10; end
                    4'd3 : begin ax = 5'd2; ay = 4'd10; bx = 5'd11; by = 4'd6;  end
                    4'd4 : begin ax = 5'd4; ay = 4'd10; bx = 5'd7;  by = 4'd9;  end
                    4'd5 : begin ax = 5'd4; ay = 4'd2;  bx = 5'd11; by = 4'd2;  end
                    4'd6 : begin ax = 5'd2; ay = 4'd8;  bx = 5'd10; by = 4'd10; end
                    4'd7 : begin ax = 5'd3; ay = 4'd5;  bx = 5'd8;  by = 4'd3;  end
                    4'd8 : begin ax = 5'd2; ay = 4'd10; bx = 5'd11; by = 4'd3;  end
                    4'd9 : begin ax = 5'd4; ay = 4'd7;  bx = 5'd7;  by = 4'd10; end
                    4'd10: begin ax = 5'd2; ay = 4'd4;  bx = 5'd9;  by = 4'd5;  end
                    4'd11: begin ax = 5'd3; ay = 4'd10; bx = 5'd7;  by = 4'd2;  end
                    4'd12: begin ax = 5'd4; ay = 4'd3;  bx = 5'd11; by = 4'd8;  end
                    4'd13: begin ax = 5'd2; ay = 4'd9;  bx = 5'd10; by = 4'd6;  end
                    4'd14: begin ax = 5'd4; ay = 4'd5;  bx = 5'd8;  by = 4'd2;  end
                    4'd15: begin ax = 5'd2; ay = 4'd7;  bx = 5'd11; by = 4'd10; end
                endcase
            end

            // Level 3: 16 variations - Harder Maze 2 Buttons (A, B) + 2 Laser Doors (a, b)
            2'd2: begin
                sx = 5'd1;  sy = 4'd6;
                ex = 5'd17; ey = 4'd6;
                case (var_sel)
                    4'd0 : begin ax = 5'd4; ay = 4'd2;  bx = 5'd11; by = 4'd2;  end
                    4'd1 : begin ax = 5'd4; ay = 4'd10; bx = 5'd11; by = 4'd10; end
                    4'd2 : begin ax = 5'd2; ay = 4'd2;  bx = 5'd8;  by = 4'd10; end
                    4'd3 : begin ax = 5'd2; ay = 4'd10; bx = 5'd9;  by = 4'd6;  end
                    4'd4 : begin ax = 5'd5; ay = 4'd2;  bx = 5'd9;  by = 4'd2;  end
                    4'd5 : begin ax = 5'd5; ay = 4'd10; bx = 5'd12; by = 4'd10; end
                    4'd6 : begin ax = 5'd3; ay = 4'd1;  bx = 5'd10; by = 4'd6;  end
                    4'd7 : begin ax = 5'd3; ay = 4'd11; bx = 5'd10; by = 4'd6;  end
                    4'd8 : begin ax = 5'd4; ay = 4'd4;  bx = 5'd12; by = 4'd2;  end
                    4'd9 : begin ax = 5'd4; ay = 4'd8;  bx = 5'd12; by = 4'd10; end
                    4'd10: begin ax = 5'd2; ay = 4'd1;  bx = 5'd8;  by = 4'd1;  end
                    4'd11: begin ax = 5'd2; ay = 4'd11; bx = 5'd8;  by = 4'd11; end
                    4'd12: begin ax = 5'd5; ay = 4'd1;  bx = 5'd11; by = 4'd5;  end
                    4'd13: begin ax = 5'd5; ay = 4'd11; bx = 5'd11; by = 4'd7;  end
                    4'd14: begin ax = 5'd3; ay = 4'd3;  bx = 5'd8;  by = 4'd4;  end
                    4'd15: begin ax = 5'd3; ay = 4'd9;  bx = 5'd8;  by = 4'd8;  end
                endcase
            end

            default: begin
                sx = 5'd1;  sy = 4'd1;
                ex = 5'd17; ey = 4'd6;
                ax = 5'd3;  ay = 4'd6;
                bx = 5'd31; by = 4'd15;
            end
        endcase
    end
endmodule

`default_nettype wire
