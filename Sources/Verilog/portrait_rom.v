`timescale 1ns / 1ps
`default_nettype none

module portrait_rom (
    input  wire [2:0] face_sel, // 0: none, 1..3: normal 1..3, 4: shy1, 5: shy2
    input  wire [7:0] px,       // 0..169 (170 px wide)
    input  wire [7:0] py,       // 0..229 (230 px tall)
    output wire       hit,
    output wire [1:0] r,
    output wire [1:0] g,
    output wire [1:0] b
);
    // 170 x 230 = 39,100 entries, each 7-bit {hit, R[1:0], G[1:0], B[1:0]}
    reg [6:0] mem1 [0:39099];
    reg [6:0] mem2 [0:39099];
    reg [6:0] mem3 [0:39099];
    reg [6:0] mem4 [0:39099];
    reg [6:0] mem5 [0:39099];

    initial begin
        $readmemh("face1_art.mem", mem1);
        $readmemh("face2_art.mem", mem2);
        $readmemh("face3_art.mem", mem3);
        $readmemh("shy1.mem",      mem4);
        $readmemh("shy2.mem",      mem5);
    end

    wire [15:0] addr      = ({8'd0, py} * 16'd170) + {8'd0, px};
    wire        in_bounds = (px < 8'd170) && (py < 8'd230) && (face_sel != 3'd0);

    // Ensure non-zero shy pixels have hit=1 even if bit 6 was 0 in the .mem export
    wire [6:0] raw4 = mem4[addr];
    wire [6:0] raw5 = mem5[addr];
    wire [6:0] shy1_entry = (raw4 != 7'd0) ? {1'b1, raw4[5:0]} : 7'd0;
    wire [6:0] shy2_entry = (raw5 != 7'd0) ? {1'b1, raw5[5:0]} : 7'd0;

    reg [6:0] entry;
    always @(*) begin
        case (face_sel)
            3'd1:    entry = in_bounds ? mem1[addr] : 7'd0;
            3'd2:    entry = in_bounds ? mem2[addr] : 7'd0;
            3'd3:    entry = in_bounds ? mem3[addr] : 7'd0;
            3'd4:    entry = in_bounds ? shy1_entry : 7'd0;
            3'd5:    entry = in_bounds ? shy2_entry : 7'd0;
            default: entry = 7'd0;
        endcase
    end

    assign hit = in_bounds && entry[6];
    assign r   = entry[5:4];
    assign g   = entry[3:2];
    assign b   = entry[1:0];
endmodule

`default_nettype wire
