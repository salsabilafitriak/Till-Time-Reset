`timescale 1ns / 1ps
`default_nettype none

module echo_render (
    input  wire       clk,
    input  wire       rst,
    input  wire [9:0] x,
    input  wire [9:0] y,
    input  wire       active,
    input  wire [1:0] game_state,
    input  wire [1:0] intro_step,
    input  wire [2:0] scene_id,
    input  wire [2:0] intro_line_idx,
    input  wire [3:0] end_ext_idx,
    input  wire [1:0] choice_sel,
    input  wire [1:0] level,
    input  wire [3:0] map_var,
    input  wire [2:0] lives,
    input  wire       game_over,
    input  wire [4:0] px, input wire [3:0] py,
    input  wire [1:0] gcount,
    input  wire [4:0] g0x, input wire [3:0] g0y,
    input  wire [4:0] g1x, input wire [3:0] g1y,
    input  wire [4:0] g2x, input wire [3:0] g2y,
    input  wire [6:0] tick,
    input  wire       won,
    input  wire       open_a,
    input  wire       open_b,
    input  wire       laser_open,
    input  wire [4:0] boss_x,
    input  wire [3:0] boss_y,
    input  wire [6:0] boss_hp,
    input  wire       boss_defeated,
    input  wire       boss_block_active,
    input  wire [2:0] boss_hit_flash,
    input  wire [4:0] ex_enemy,
    input  wire [3:0] ey_enemy,
    output reg  [1:0] r,
    output reg  [1:0] g,
    output reg  [1:0] b
);
    wire _unused = ^ {clk, rst, intro_step, intro_line_idx, won, open_a, laser_open,
                      boss_block_active};

    wire [4:0] tx = x[9:5];
    wire [3:0] ty = y[8:5];
    wire [4:0] ix = x[4:0];
    wire [4:0] iy = y[4:0];
    wire [3:0] my = ty - 4'd2;

    wire [1:0] map_level = (game_state == 2'd2) ? 2'd3 : level;
    wire [7:0] ch;
    echo_level_rom rom (.level(map_level), .var_sel(map_var), .tx(tx), .my(my), .ch(ch));

    wire       goal_hit;
    wire [1:0] goal_r, goal_g, goal_b;
    goal_rom #(.W(32), .H(32)) u_goal_rom (
        .level (level),
        .tick  (tick),
        .gx    (ix),
        .gy    (iy),
        .hit   (goal_hit),
        .r     (goal_r),
        .g     (goal_g),
        .b     (goal_b)
    );

    wire       hold_btn_hit;
    wire [1:0] hold_btn_r, hold_btn_g, hold_btn_b;
    hold_button_rom u_hold_btn_rom (
        .ix(ix), .iy(iy),
        .hit(hold_btn_hit), .r(hold_btn_r), .g(hold_btn_g), .b(hold_btn_b)
    );

    wire       laser_door_hit;
    wire [1:0] laser_door_r, laser_door_g, laser_door_b;
    laser_door_rom u_laser_door_rom (
        .ix(ix), .iy(iy),
        .hit(laser_door_hit), .r(laser_door_r), .g(laser_door_g), .b(laser_door_b)
    );

    // Single boss sprite (96x64 px matching boss_rom), transparent outside boss_hit
    wire       in_boss_arena = (game_state == 2'd2);
    wire [9:0] boss_x0       = {boss_x, 5'b00000};
    wire [9:0] boss_y0       = ({6'd0, boss_y} + 10'd2) << 5;
    wire       in_boss_box   = in_boss_arena && !boss_defeated &&
                               (x >= boss_x0) && (x < (boss_x0 + 10'd96)) &&
                               (y >= boss_y0) && (y < (boss_y0 + 10'd64));
    wire [9:0] boss_dx_rel   = in_boss_box ? (x - boss_x0) : 10'd0;
    wire [9:0] boss_dy_rel   = in_boss_box ? (y - boss_y0) : 10'd0;
    wire [6:0] boss_bx       = in_boss_box ? boss_dx_rel[6:0] : 7'd0;
    wire [5:0] boss_by       = in_boss_box ? boss_dy_rel[5:0] : 6'd0;

    wire       boss_hit;
    wire [1:0] boss_r, boss_g, boss_b;
    boss_rom u_boss_rom (
        .bx (boss_bx),
        .by (boss_by),
        .hit(boss_hit),
        .r  (boss_r),
        .g  (boss_g),
        .b  (boss_b)
    );

    wire [9:0] ex_x0         = {ex_enemy, 5'b00000};
    wire [9:0] ex_y0         = ({6'd0, ey_enemy} + 10'd2) << 5;
    wire       in_enemy_box  = in_boss_arena &&
                               (x >= ex_x0) && (x < (ex_x0 + 10'd32)) &&
                               (y >= ex_y0) && (y < (ex_y0 + 10'd32));
    wire [4:0] ex_ix         = in_enemy_box ? (x[4:0] - ex_x0[4:0]) : 5'd0;
    wire [4:0] ex_iy         = in_enemy_box ? (y[4:0] - ex_y0[4:0]) : 5'd0;

    wire [3:0] hx = ex_ix[4:1];
    wire [3:0] hy = ex_iy[4:1];
    reg [15:0] heart_mask [0:15];
    reg [15:0] heart_edge [0:15];
    always @(*) begin
        heart_mask[0]  = 16'b0000_0000_0000_0000;
        heart_mask[1]  = 16'b0000_0110_0110_0000;
        heart_mask[2]  = 16'b0001_1111_1111_1000;
        heart_mask[3]  = 16'b0011_1111_1111_1100;
        heart_mask[4]  = 16'b0111_1111_1111_1110;
        heart_mask[5]  = 16'b0111_1111_1111_1110;
        heart_mask[6]  = 16'b0111_1111_1111_1110;
        heart_mask[7]  = 16'b0111_1111_1111_1110;
        heart_mask[8]  = 16'b0011_1111_1111_1100;
        heart_mask[9]  = 16'b0001_1111_1111_1000;
        heart_mask[10] = 16'b0000_1111_1111_0000;
        heart_mask[11] = 16'b0000_0111_1110_0000;
        heart_mask[12] = 16'b0000_0011_1100_0000;
        heart_mask[13] = 16'b0000_0001_1000_0000;
        heart_mask[14] = 16'b0000_0000_0000_0000;
        heart_mask[15] = 16'b0000_0000_0000_0000;

        heart_edge[0]  = 16'b0000_0110_0110_0000;
        heart_edge[1]  = 16'b0001_1001_1001_1000;
        heart_edge[2]  = 16'b0010_0000_0000_0100;
        heart_edge[3]  = 16'b0100_0000_0000_0010;
        heart_edge[4]  = 16'b1000_0000_0000_0001;
        heart_edge[5]  = 16'b1000_0000_0000_0001;
        heart_edge[6]  = 16'b1000_0000_0000_0001;
        heart_edge[7]  = 16'b0100_0000_0000_0010;
        heart_edge[8]  = 16'b0010_0000_0000_0100;
        heart_edge[9]  = 16'b0001_0000_0000_1000;
        heart_edge[10] = 16'b0000_1000_0001_0000;
        heart_edge[11] = 16'b0000_0100_0010_0000;
        heart_edge[12] = 16'b0000_0010_0100_0000;
        heart_edge[13] = 16'b0000_0001_1000_0000;
        heart_edge[14] = 16'b0000_0000_0000_0000;
        heart_edge[15] = 16'b0000_0000_0000_0000;
    end
    wire enemy_heart_fill = in_enemy_box && heart_mask[hy][4'd15 - hx];
    wire enemy_heart_out  = in_enemy_box && !enemy_heart_fill && heart_edge[hy][4'd15 - hx];
    wire enemy_spr_hit    = enemy_heart_fill || enemy_heart_out;

    wire boss_flashing = in_boss_box && boss_hit && (boss_hit_flash != 3'd0);
    wire boss_low_rage = in_boss_arena && !boss_defeated && (boss_hp <= 7'd25);

    wire       title_hit, intro_bg_hit, s1_hit, s2_hit, s3_hit, s4_hit, s5_hit, s6_hit;
    wire [1:0] title_r, title_g, title_b;
    wire [1:0] intro_bg_r, intro_bg_g, intro_bg_b;
    wire [1:0] s1_r, s1_g, s1_b;
    wire [1:0] s2_r, s2_g, s2_b;
    wire [1:0] s3_r, s3_g, s3_b;
    wire [1:0] s4_r, s4_g, s4_b;
    wire [1:0] s5_r, s5_g, s5_b;
    wire [1:0] s6_r, s6_g, s6_b;

    scene_img_rom #(.MEM_FILE("title_art.mem")) u_title_rom (
        .ax(x[9:1]), .ay(y[8:1]), .hit(title_hit), .r(title_r), .g(title_g), .b(title_b)
    );
    art_rom u_intro_bg_rom (
        .ax(x[9:1]), .ay(y[8:1]), .hit(intro_bg_hit), .r(intro_bg_r), .g(intro_bg_g), .b(intro_bg_b)
    );
    scene_img_rom #(.MEM_FILE("s1.mem")) u_s1_rom (
        .ax(x[9:1]), .ay(y[8:1]), .hit(s1_hit), .r(s1_r), .g(s1_g), .b(s1_b)
    );
    scene_img_rom #(.MEM_FILE("s2.mem")) u_s2_rom (
        .ax(x[9:1]), .ay(y[8:1]), .hit(s2_hit), .r(s2_r), .g(s2_g), .b(s2_b)
    );
    scene_img_rom #(.MEM_FILE("s3.mem")) u_s3_rom (
        .ax(x[9:1]), .ay(y[8:1]), .hit(s3_hit), .r(s3_r), .g(s3_g), .b(s3_b)
    );
    scene_img_rom #(.MEM_FILE("s4.mem")) u_s4_rom (
        .ax(x[9:1]), .ay(y[8:1]), .hit(s4_hit), .r(s4_r), .g(s4_g), .b(s4_b)
    );
    scene_img_rom #(.MEM_FILE("s5.mem")) u_s5_rom (
        .ax(x[9:1]), .ay(y[8:1]), .hit(s5_hit), .r(s5_r), .g(s5_g), .b(s5_b)
    );
    scene_img_rom #(.MEM_FILE("s6.mem")) u_s6_rom (
        .ax(x[9:1]), .ay(y[8:1]), .hit(s6_hit), .r(s6_r), .g(s6_g), .b(s6_b)
    );

    wire is_title_bg     = (game_state == 2'd0) && (scene_id == 3'd0);
    wire is_ending_timed = (game_state == 2'd0) && (scene_id == 3'd6) && (end_ext_idx >= 4'd15);
    wire hide_dialog_box = is_title_bg || (scene_id == 3'd6 && end_ext_idx >= 4'd11);

    // Large centered white "THE END" on black screen after s2..s6 finish
    localparam integer END_LEN   = 7;
    localparam integer END_SCALE = 8;
    localparam [9:0] END_W  = 10'd448;                    // 7 * 8 * 8 = 448 px
    localparam [9:0] END_H  = 10'd64;                     // 8 * 8 = 64 px
    localparam [9:0] END_X0 = (10'd640 - END_W) >> 1;     // 96
    localparam [9:0] END_X1 = END_X0 + END_W;             // 544
    localparam [9:0] END_Y0 = (10'd480 - END_H) >> 1;     // 208
    localparam [9:0] END_Y1 = END_Y0 + END_H;             // 272
    wire       in_end_txt = is_ending_timed &&
                            (x >= END_X0) && (x < END_X1) &&
                            (y >= END_Y0) && (y < END_Y1);
    wire [8*END_LEN-1:0] end_str = "THE END";
    wire [9:0] end_dx  = in_end_txt ? (x - END_X0) : 10'd0;
    wire [2:0] end_idx = end_dx[8:6];
    wire [7:0] end_ch  = (in_end_txt && (end_idx < 3'd7)) ?
                         end_str[(END_LEN - 1 - end_idx)*8 +: 8] : 8'd32;
    wire end_txt_hit_raw;
    text_overlay #(.X0(END_X0), .Y0(END_Y0), .SCALE(END_SCALE), .LEN(END_LEN)) u_end_txt (
        .x(x), .y(y), .ch(end_ch), .hit(end_txt_hit_raw)
    );
    wire end_txt_hit = in_end_txt && end_txt_hit_raw;

    localparam [9:0] PORT_X0 = 10'd431, PORT_X1 = 10'd601;
    localparam [9:0] PORT_Y0 = 10'd125, PORT_Y1 = 10'd355;

    localparam [2:0] FACE_NONE   = 3'd0;
    localparam [2:0] FACE_NORM_1 = 3'd1;
    localparam [2:0] FACE_NORM_2 = 3'd2;
    localparam [2:0] FACE_NORM_3 = 3'd3;
    localparam [2:0] FACE_SHY_1  = 3'd4;
    localparam [2:0] FACE_SHY_2  = 3'd5;

    reg [2:0] face_sel;
    always @(*) begin
        face_sel = FACE_NONE;
        if (scene_id == 3'd1) begin
            case (end_ext_idx[2:0])
                3'd2:    face_sel = FACE_NORM_1;
                3'd4:    face_sel = FACE_NORM_1;
                3'd5:    face_sel = FACE_NORM_3;
                3'd6:    face_sel = FACE_NORM_1;
                3'd7:    face_sel = FACE_NORM_3;
                default: face_sel = FACE_NONE;
            endcase
        end else if (scene_id == 3'd2) begin
            case (end_ext_idx[2:0])
                3'd0:    face_sel = FACE_NORM_3;
                3'd1:    face_sel = (choice_sel == 2'd2) ? FACE_SHY_2 : FACE_NORM_1;
                3'd2:    face_sel = FACE_NORM_2;
                3'd3:    face_sel = FACE_NORM_3;
                3'd4:    face_sel = FACE_NORM_2;
                3'd5:    face_sel = FACE_NORM_1;
                default: face_sel = FACE_NONE;
            endcase
        end else if (scene_id == 3'd3) begin
            case (end_ext_idx[2:0])
                3'd0:    face_sel = FACE_NORM_1;
                3'd1:    face_sel = (choice_sel == 2'd2) ? FACE_SHY_1 : FACE_NORM_3;
                default: face_sel = FACE_NONE;
            endcase
        end else if (scene_id == 3'd6) begin
            case (end_ext_idx)
                4'd3:    face_sel = FACE_NORM_1;
                4'd5:    face_sel = FACE_NORM_2;
                4'd6:    face_sel = FACE_NORM_3;
                4'd7:    face_sel = FACE_NORM_2;
                4'd8:    face_sel = FACE_NORM_1;
                4'd10:   face_sel = FACE_NORM_3;
                default: face_sel = FACE_NONE;
            endcase
        end
    end

    wire       has_face = (face_sel != FACE_NONE);
    wire       in_port  = active && has_face &&
                          (x >= PORT_X0) && (x < PORT_X1) &&
                          (y >= PORT_Y0) && (y < PORT_Y1);
    wire [7:0] port_sx  = x - PORT_X0;
    wire [7:0] port_sy  = y - PORT_Y0;

    wire       port_hit;
    wire [1:0] port_r, port_g, port_b;
    portrait_rom u_portrait_rom (
        .face_sel(face_sel),
        .px(port_sx),
        .py(port_sy),
        .hit(port_hit),
        .r(port_r),
        .g(port_g),
        .b(port_b)
    );

    localparam [9:0] BOX_X0 = 10'd24,  BOX_X1 = 10'd616;
    localparam [9:0] BOX_Y0 = 10'd355, BOX_Y1 = 10'd465;
    localparam [9:0] OUT_W  = 10'd1,   FRM_W  = 10'd5;

    wire in_box  = active && !hide_dialog_box &&
                   (x >= BOX_X0) && (x < BOX_X1) &&
                   (y >= BOX_Y0) && (y < BOX_Y1);
    wire box_out = in_box && ((x < BOX_X0 + OUT_W) || (x >= BOX_X1 - OUT_W) ||
                              (y < BOX_Y0 + OUT_W) || (y >= BOX_Y1 - OUT_W));
    wire box_frm = in_box && !box_out &&
                   ((x < BOX_X0 + OUT_W + FRM_W) || (x >= BOX_X1 - OUT_W - FRM_W) ||
                    (y < BOX_Y0 + OUT_W + FRM_W) || (y >= BOX_Y1 - OUT_W - FRM_W));

    localparam integer INTRO_LEN = 72;

    function [8*INTRO_LEN-1:0] left_align(input [8*INTRO_LEN-1:0] s);
        integer i;
        reg [8*INTRO_LEN-1:0] tmp;
        begin
            tmp = s;
            for (i = 0; i < INTRO_LEN; i = i + 1) begin
                if (tmp[8*INTRO_LEN-1 -: 8] == 8'h00)
                    tmp = {tmp[8*(INTRO_LEN-1)-1:0], 8'h20};
            end
            left_align = tmp;
        end
    endfunction

    reg [8*INTRO_LEN-1:0] active_line_str;
    reg [8*INTRO_LEN-1:0] active_line2_str;
    reg                   has_line2;
    reg                   blue_line;
    reg                   dark_rose_line;
    reg                   deep_plum_line;
    always @(*) begin
        active_line_str  = {INTRO_LEN{8'd32}};
        active_line2_str = {INTRO_LEN{8'd32}};
        has_line2        = 1'b0;
        blue_line        = 1'b0;
        dark_rose_line   = 1'b0;
        deep_plum_line   = 1'b0;
        if (scene_id == 3'd1) begin
            case (end_ext_idx[2:0])
                3'd0: active_line_str = left_align("[ The day has finally come. ]");
                3'd1: active_line_str = left_align("I gathered all my courage, to confess my love to her!");
                3'd2: active_line_str = left_align("Good to see you. The air feels lovely today.");
                3'd3: active_line_str = left_align("I like you! Please go out with me!");
                3'd4: active_line_str = left_align("So cute. I can feel my heart racing.");
                3'd5: active_line_str = left_align("But love isn't that simple. I want you to prove something to me.");
                3'd6: active_line_str = left_align("When it comes to women, it has to be flowers.");
                3'd7: active_line_str = left_align("I want a pretty bouquet-please get me some.");
            endcase
        end else if (scene_id == 3'd2) begin
            case (end_ext_idx[2:0])
                3'd0: active_line_str = left_align("You actually got it.");
                3'd1: active_line_str = (choice_sel == 2'd2) ?
                    left_align("...W-What? A pretty flower for a prettier girl...?") :
                    left_align("Oh, thanks. That's simple enough.");
                3'd2: active_line_str = left_align("Ahem.");
                3'd3: active_line_str = left_align("Thank you for the bouquet. It's truly lovely.");
                3'd4: active_line_str = left_align("But when it comes to mature love, it requires something of value, right?");
                3'd5: active_line_str = left_align("I would like a diamond.");
                default: active_line_str = {INTRO_LEN{8'd32}};
            endcase
        end else if (scene_id == 3'd3) begin
            case (end_ext_idx[2:0])
                3'd0: active_line_str = left_align("You found that too? You're full of surprises.");
                3'd1: active_line_str = (choice_sel == 2'd2) ?
                    left_align("...S-Stop looking at me like that.") :
                    left_align("Alright, I'll take it. Good job.");
                default: active_line_str = {INTRO_LEN{8'd32}};
            endcase
        end else if (scene_id == 3'd4) begin
            case (end_ext_idx[2:0])
                3'd0: begin
                    active_line_str = left_align("[ The next day ]");
                    deep_plum_line  = 1'b1;
                end
                3'd1: begin
                    active_line_str = left_align("What the hell? Who are you?");
                    dark_rose_line  = 1'b1;
                end
                3'd2: begin
                    active_line_str = left_align("Heh, heh. I'm your enemy, of course.");
                    blue_line       = 1'b1;
                end
                3'd3: begin
                    active_line_str = left_align("I've hidden her away now. You'll never find her.");
                    blue_line       = 1'b1;
                end
                3'd4: begin
                    active_line_str = left_align("Damn it! I'm not giving up!");
                    dark_rose_line  = 1'b1;
                end
                default: active_line_str = {INTRO_LEN{8'd32}};
            endcase
        end else if (scene_id == 3'd5) begin
            case (end_ext_idx[2:0])
                3'd0: begin
                    active_line_str = left_align("You think you can defeat me?");
                    blue_line       = 1'b1;
                end
                3'd1: begin
                    active_line_str = left_align("My love is definitely greater than yours!");
                    blue_line       = 1'b1;
                end
                3'd2: begin
                    active_line_str = left_align("How dare you! Come at me one-on-one!");
                    dark_rose_line  = 1'b1;
                end
                default: active_line_str = {INTRO_LEN{8'd32}};
            endcase
        end else if (scene_id == 3'd6) begin
            case (end_ext_idx)
                4'd0: begin
                    active_line_str = left_align("My lady.");
                    deep_plum_line  = 1'b1;
                end
                4'd1: begin
                    active_line_str  = left_align("I found you a bouquet, a giant diamond,");
                    active_line2_str = left_align("and even saved you from the villain.");
                    has_line2        = 1'b1;
                    deep_plum_line   = 1'b1;
                end
                4'd2: begin
                    active_line_str = left_align("So please, go out with me!");
                    deep_plum_line  = 1'b1;
                end
                4'd3:  active_line_str = left_align("I'm afraid I must decline.");
                4'd4: begin
                    active_line_str = left_align("W-Why?!");
                    deep_plum_line  = 1'b1;
                end
                4'd5:  active_line_str = left_align("You truly gave me so much love, and for that, I thank you.");
                4'd6:  active_line_str = left_align("However, love is a matter between two people.");
                4'd7:  active_line_str = left_align("Unfortunately, in this equation, only one person was ever trying.");
                4'd8:  active_line_str = left_align("I never said I had feelings for you.");
                4'd9: begin
                    active_line_str = left_align("W-Whatttt?!");
                    deep_plum_line  = 1'b1;
                end
                4'd10: active_line_str = left_align("Farewell, my dear.");
                default: active_line_str = {INTRO_LEN{8'd32}};
            endcase
        end
    end

    wire show_choices = (game_state == 2'd0) &&
                        ((scene_id == 3'd2) || (scene_id == 3'd3)) &&
                        (end_ext_idx == 4'd0);

    wire [1:0] cur_cursor = (choice_sel == 2'd2) ? 2'd2 : 2'd1;

    reg [8*INTRO_LEN-1:0] choice1_str;
    reg [8*INTRO_LEN-1:0] choice2_str;
    always @(*) begin
        choice1_str = {INTRO_LEN{8'd32}};
        choice2_str = {INTRO_LEN{8'd32}};
        if (scene_id == 3'd2) begin
            choice1_str = (cur_cursor == 2'd1) ?
                left_align("> Choice 1: Here you go.") :
                left_align("  Choice 1: Here you go.");
            choice2_str = (cur_cursor == 2'd2) ?
                left_align("> Choice 2: A pretty flower for a prettier girl.") :
                left_align("  Choice 2: A pretty flower for a prettier girl.");
        end else begin
            choice1_str = (cur_cursor == 2'd1) ?
                left_align("> Choice 1: Here's your diamond.") :
                left_align("  Choice 1: Here's your diamond.");
            choice2_str = (cur_cursor == 2'd2) ?
                left_align("> Choice 2: Still doesn't shine as bright as you.") :
                left_align("  Choice 2: Still doesn't shine as bright as you.");
        end
    end

    // Left-middle inside dialog box (BOX_Y0=355..BOX_Y1=465)
    localparam [9:0] TXT_X0 = 10'd34;
    wire [9:0]       TXT_Y0 = show_choices ? 10'd382 : (has_line2 ? 10'd399 : 10'd406);
    localparam [9:0] TXT_X1 = TXT_X0 + (INTRO_LEN * 10'd8);
    wire [9:0]       TXT_Y1 = TXT_Y0 + 10'd8;
    wire             in_intro_txt = (x >= TXT_X0) && (x < TXT_X1) && (y >= TXT_Y0) && (y < TXT_Y1);
    wire [6:0]       char_idx     = in_intro_txt ? ((x - TXT_X0) >> 3) : 7'd0;
    wire [7:0]       active_ch    = (in_intro_txt && (char_idx < INTRO_LEN[6:0])) ?
                                    active_line_str[(INTRO_LEN - 1 - char_idx)*8 +: 8] : 8'd32;

    wire txt_hit_raw;
    text_overlay #(.X0(TXT_X0), .Y0(10'd0), .SCALE(1), .LEN(INTRO_LEN)) u_intro_txt (
        .x(x), .y(y - TXT_Y0), .ch(active_ch), .hit(txt_hit_raw)
    );
    wire txt_hit = in_intro_txt && txt_hit_raw;

    wire [9:0]       TXT2_Y0 = TXT_Y0 + 10'd16;
    wire [9:0]       TXT2_Y1 = TXT2_Y0 + 10'd8;
    wire             in_intro_txt2 = has_line2 && (x >= TXT_X0) && (x < TXT_X1) && (y >= TXT2_Y0) && (y < TXT2_Y1);
    wire [6:0]       char2_idx     = in_intro_txt2 ? ((x - TXT_X0) >> 3) : 7'd0;
    wire [7:0]       active2_ch    = (in_intro_txt2 && (char2_idx < INTRO_LEN[6:0])) ?
                                     active_line2_str[(INTRO_LEN - 1 - char2_idx)*8 +: 8] : 8'd32;

    wire txt2_hit_raw;
    text_overlay #(.X0(TXT_X0), .Y0(10'd0), .SCALE(1), .LEN(INTRO_LEN)) u_intro_txt2 (
        .x(x), .y(y - TXT2_Y0), .ch(active2_ch), .hit(txt2_hit_raw)
    );
    wire txt2_hit = in_intro_txt2 && txt2_hit_raw;

    localparam [9:0] C1_Y0 = 10'd412, C1_Y1 = 10'd420;
    wire       in_c1_txt = show_choices && (x >= TXT_X0) && (x < TXT_X1) && (y >= C1_Y0) && (y < C1_Y1);
    wire [6:0] c1_idx    = in_c1_txt ? ((x - TXT_X0) >> 3) : 7'd0;
    wire [7:0] c1_ch     = (in_c1_txt && (c1_idx < INTRO_LEN[6:0])) ?
                           choice1_str[(INTRO_LEN - 1 - c1_idx)*8 +: 8] : 8'd32;
    wire c1_hit_raw;
    text_overlay #(.X0(TXT_X0), .Y0(C1_Y0), .SCALE(1), .LEN(INTRO_LEN)) u_c1_txt (
        .x(x), .y(y), .ch(c1_ch), .hit(c1_hit_raw)
    );
    wire c1_hit = in_c1_txt && c1_hit_raw;

    localparam [9:0] C2_Y0 = 10'd432, C2_Y1 = 10'd440;
    wire       in_c2_txt = show_choices && (x >= TXT_X0) && (x < TXT_X1) && (y >= C2_Y0) && (y < C2_Y1);
    wire [6:0] c2_idx    = in_c2_txt ? ((x - TXT_X0) >> 3) : 7'd0;
    wire [7:0] c2_ch     = (in_c2_txt && (c2_idx < INTRO_LEN[6:0])) ?
                           choice2_str[(INTRO_LEN - 1 - c2_idx)*8 +: 8] : 8'd32;
    wire c2_hit_raw;
    text_overlay #(.X0(TXT_X0), .Y0(C2_Y0), .SCALE(1), .LEN(INTRO_LEN)) u_c2_txt (
        .x(x), .y(y), .ch(c2_ch), .hit(c2_hit_raw)
    );
    wire c2_hit = in_c2_txt && c2_hit_raw;

    wire [1:0] wall_r, wall_g, wall_b;
    wall_rom u_wall_rom (
        .map_level(map_level), .ix(ix), .iy(iy), .r(wall_r), .g(wall_g), .b(wall_b)
    );

    wire [1:0] floor_r, floor_g, floor_b;
    floor_rom u_floor_rom (
        .map_level(map_level), .ix(ix), .iy(iy), .r(floor_r), .g(floor_g), .b(floor_b)
    );

    wire [3:0] pty  = py + 4'd2;
    wire       is_p = (tx == px) && (ty == pty);
    wire       is_g0 = !in_boss_arena && (gcount > 2'd0) && (tx == g0x) && (ty == g0y + 4'd2);
    wire       is_g1 = !in_boss_arena && (gcount > 2'd1) && (tx == g1x) && (ty == g1y + 4'd2);
    wire       is_g2 = !in_boss_arena && (gcount > 2'd2) && (tx == g2x) && (ty == g2y + 4'd2);

    wire       is_l2_laser2 = ((level == 2'd1) || (level == 2'd2)) && (ch == "b");
    wire       door_b_open  = (level != 2'd2) && !is_l2_laser2 && (ch == "b") && open_b;
    wire       door_c_open  = (level != 2'd2) && (ch == "c") && open_b;
    wire       door_open    = door_b_open || door_c_open;

    wire [1:0] pf = px[1:0] + py[1:0];
    wire [1:0] f0 = g0x[1:0] + g0y[1:0];
    wire [1:0] f1 = g1x[1:0] + g1y[1:0];
    wire [1:0] f2 = g2x[1:0] + g2y[1:0];
    wire [1:0] frame_sel = is_p ? pf : is_g0 ? f0 : is_g1 ? f1 : f2;

    wire       spr_hit;
    wire [1:0] spr_r, spr_g, spr_b;
    sprite_rom player_spr (
        .frame(frame_sel), .ix(ix), .iy(iy),
        .hit(spr_hit), .r(spr_r), .g(spr_g), .b(spr_b)
    );

    wire [9:0]  xr         = x - 10'd20;
    wire [9:0]  bar_w      = {3'b000, tick} * 10'd6;
    wire [6:0]  clamped_hp = boss_defeated ? 7'd0 : ((boss_hp > 7'd67) ? 7'd67 : boss_hp);
    wire [19:0] hp_scaled  = ({13'd0, clamped_hp} * 20'd600) / 20'd67;
    wire [9:0]  boss_bar_w = hp_scaled[9:0];

    reg seen_active_life;
    always @(posedge clk) begin
        if (rst || (game_state == 2'd0)) begin
            seen_active_life <= 1'b0;
        end else if (lives != 3'd0) begin
            seen_active_life <= 1'b1;
        end
    end

    wire is_game_over = (game_state != 2'd0) &&
                        (game_over || (seen_active_life && (lives == 3'd0)));

    wire [2:0] effective_lives = is_game_over ? 3'd0 :
                                 ((lives == 3'd0) && !seen_active_life) ? 3'd3 :
                                 (lives > 3'd3) ? 3'd3 : lives;

    localparam [9:0] LIFE_Y0 = 10'd28, LIFE_Y1 = 10'd68;
    localparam [9:0] L0_X0   = 10'd20, L0_X1   = 10'd60;
    localparam [9:0] L1_X0   = 10'd68, L1_X1   = 10'd108;
    localparam [9:0] L2_X0   = 10'd116, L2_X1  = 10'd156;

    wire in_l0 = (x >= L0_X0) && (x < L0_X1) && (y >= LIFE_Y0) && (y < LIFE_Y1);
    wire in_l1 = (x >= L1_X0) && (x < L1_X1) && (y >= LIFE_Y0) && (y < LIFE_Y1);
    wire in_l2 = (x >= L2_X0) && (x < L2_X1) && (y >= LIFE_Y0) && (y < LIFE_Y1);

    wire [9:0] l0_dx = x - L0_X0;
    wire [9:0] l1_dx = x - L1_X0;
    wire [9:0] l2_dx = x - L2_X0;
    wire [9:0] lf_dy = y - LIFE_Y0;

    wire use_lost_0 = (effective_lives < 3'd1);
    wire use_lost_1 = (effective_lives < 3'd2);
    wire use_lost_2 = (effective_lives < 3'd3);

    wire       l0_hit, l1_hit, l2_hit;
    wire [1:0] l0_r, l0_g, l0_b;
    wire [1:0] l1_r, l1_g, l1_b;
    wire [1:0] l2_r, l2_g, l2_b;

    life_face_rom #(.W(20), .H(20)) u_life_face_0 (
        .use_lost(use_lost_0), .fx(l0_dx[5:1]), .fy(lf_dy[5:1]),
        .hit(l0_hit), .r(l0_r), .g(l0_g), .b(l0_b)
    );

    life_face_rom #(.W(20), .H(20)) u_life_face_1 (
        .use_lost(use_lost_1), .fx(l1_dx[5:1]), .fy(lf_dy[5:1]),
        .hit(l1_hit), .r(l1_r), .g(l1_g), .b(l1_b)
    );

    life_face_rom #(.W(20), .H(20)) u_life_face_2 (
        .use_lost(use_lost_2), .fx(l2_dx[5:1]), .fy(lf_dy[5:1]),
        .hit(l2_hit), .r(l2_r), .g(l2_g), .b(l2_b)
    );

    localparam [9:0] GO_X0 = 10'd110, GO_X1 = 10'd530;
    localparam [9:0] GO_Y0 = 10'd120, GO_Y1 = 10'd360;

    wire in_go_card  = (x >= GO_X0) && (x < GO_X1) && (y >= GO_Y0) && (y < GO_Y1);
    wire in_go_frame = in_go_card &&
                       ((x < GO_X0 + 10'd6) || (x >= GO_X1 - 10'd6) ||
                        (y < GO_Y0 + 10'd6) || (y >= GO_Y1 - 10'd6));

    localparam integer GO_TITLE_LEN = 9;
    localparam [9:0] GO_T_X0 = 10'd212, GO_T_X1 = 10'd212 + 10'd216;
    localparam [9:0] GO_T_Y0 = 10'd165, GO_T_Y1 = 10'd165 + 10'd24;
    wire       in_go_title = in_go_card &&
                             (x >= GO_T_X0) && (x < GO_T_X1) &&
                             (y >= GO_T_Y0) && (y < GO_T_Y1);
    wire [8*GO_TITLE_LEN-1:0] go_title_str = "GAME OVER";
    wire [3:0] go_t_idx = in_go_title ? ((x - GO_T_X0) / 10'd24) : 4'd0;
    wire [7:0] go_t_ch  = (in_go_title && (go_t_idx < GO_TITLE_LEN)) ?
                          go_title_str[(GO_TITLE_LEN - 1 - go_t_idx)*8 +: 8] : 8'd32;

    wire go_title_hit_raw;
    text_overlay #(.X0(GO_T_X0), .Y0(GO_T_Y0), .SCALE(3), .LEN(GO_TITLE_LEN)) u_go_title (
        .x(x), .y(y), .ch(go_t_ch), .hit(go_title_hit_raw)
    );
    wire go_title_hit = in_go_title && go_title_hit_raw;

    localparam integer GO_SUB_LEN = 12;
    localparam [9:0] GO_S_X0 = 10'd224, GO_S_X1 = 10'd224 + 10'd192;
    localparam [9:0] GO_S_Y0 = 10'd225, GO_S_Y1 = 10'd225 + 10'd16;
    wire       in_go_sub = in_go_card &&
                           (x >= GO_S_X0) && (x < GO_S_X1) &&
                           (y >= GO_S_Y0) && (y < GO_S_Y1);
    wire [8*GO_SUB_LEN-1:0] go_sub_str = "OUT OF LIVES";
    wire [3:0] go_s_idx = in_go_sub ? ((x - GO_S_X0) >> 4) : 4'd0;
    wire [7:0] go_s_ch  = (in_go_sub && (go_s_idx < GO_SUB_LEN)) ?
                          go_sub_str[(GO_SUB_LEN - 1 - go_s_idx)*8 +: 8] : 8'd32;

    wire go_sub_hit_raw;
    text_overlay #(.X0(GO_S_X0), .Y0(GO_S_Y0), .SCALE(2), .LEN(GO_SUB_LEN)) u_go_sub (
        .x(x), .y(y), .ch(go_s_ch), .hit(go_sub_hit_raw)
    );
    wire go_sub_hit = in_go_sub && go_sub_hit_raw;

    localparam [9:0] GO_FY0 = 10'd270, GO_FY1 = 10'd310;
    localparam [9:0] GF0_X0 = 10'd236, GF0_X1 = 10'd276;
    localparam [9:0] GF1_X0 = 10'd296, GF1_X1 = 10'd336;
    localparam [9:0] GF2_X0 = 10'd356, GF2_X1 = 10'd396;

    wire in_gf0 = in_go_card && (x >= GF0_X0) && (x < GF0_X1) && (y >= GO_FY0) && (y < GO_FY1);
    wire in_gf1 = in_go_card && (x >= GF1_X0) && (x < GF1_X1) && (y >= GO_FY0) && (y < GO_FY1);
    wire in_gf2 = in_go_card && (x >= GF2_X0) && (x < GF2_X1) && (y >= GO_FY0) && (y < GO_FY1);

    wire [9:0] gf0_dx = x - GF0_X0;
    wire [9:0] gf1_dx = x - GF1_X0;
    wire [9:0] gf2_dx = x - GF2_X0;
    wire [9:0] gf_dy  = y - GO_FY0;

    wire       gf0_hit, gf1_hit, gf2_hit;
    wire [1:0] gf0_r, gf0_g, gf0_b;
    wire [1:0] gf1_r, gf1_g, gf1_b;
    wire [1:0] gf2_r, gf2_g, gf2_b;

    life_face_rom #(.W(20), .H(20)) u_go_face_0 (
        .use_lost(1'b1), .fx(gf0_dx[5:1]), .fy(gf_dy[5:1]),
        .hit(gf0_hit), .r(gf0_r), .g(gf0_g), .b(gf0_b)
    );

    life_face_rom #(.W(20), .H(20)) u_go_face_1 (
        .use_lost(1'b1), .fx(gf1_dx[5:1]), .fy(gf_dy[5:1]),
        .hit(gf1_hit), .r(gf1_r), .g(gf1_g), .b(gf1_b)
    );

    life_face_rom #(.W(20), .H(20)) u_go_face_2 (
        .use_lost(1'b1), .fx(gf2_dx[5:1]), .fy(gf_dy[5:1]),
        .hit(gf2_hit), .r(gf2_r), .g(gf2_g), .b(gf2_b)
    );

    wire in_hud_band = (y < 10'd72);

    always @* begin
        r = 2'd0;
        g = 2'd0;
        b = 2'd0;

        if (active) begin
            if (is_ending_timed) begin
                if (end_txt_hit) begin
                    r = 2'd3; g = 2'd3; b = 2'd3;
                end
            end else if (game_state == 2'd0) begin
                if ((scene_id == 3'd0) && title_hit) begin
                    r = title_r; g = title_g; b = title_b;
                end else if (((scene_id == 3'd1) || (scene_id == 3'd2) || (scene_id == 3'd3)) && intro_bg_hit) begin
                    r = intro_bg_r; g = intro_bg_g; b = intro_bg_b;
                end else if (((scene_id == 3'd4) || (scene_id == 3'd5)) && s1_hit) begin
                    r = s1_r; g = s1_g; b = s1_b;
                end else if (scene_id == 3'd6) begin
                    if (end_ext_idx <= 4'd10) begin
                        if (s2_hit) begin r = s2_r; g = s2_g; b = s2_b; end
                    end else begin
                        case (end_ext_idx)
                            4'd11:   if (s3_hit) begin r = s3_r; g = s3_g; b = s3_b; end
                            4'd12:   if (s4_hit) begin r = s4_r; g = s4_g; b = s4_b; end
                            4'd13:   if (s5_hit) begin r = s5_r; g = s5_g; b = s5_b; end
                            default: if (s6_hit) begin r = s6_r; g = s6_g; b = s6_b; end
                        endcase
                    end
                end

                if (in_port && port_hit) begin
                    r = port_r; g = port_g; b = port_b;
                end

                if (in_box) begin
                    if (box_out)      begin r = 2'd1; g = 2'd0; b = 2'd0; end
                    else if (box_frm) begin r = 2'd2; g = 2'd0; b = 2'd1; end
                    else              begin r = 2'd3; g = 2'd1; b = 2'd2; end
                end
                if (in_box && txt_hit) begin
                    if (blue_line) begin
                        r = 2'd0; g = 2'd0; b = 2'd3;
                    end else if (deep_plum_line) begin
                        r = 2'd1; g = 2'd0; b = 2'd1;
                    end else if (dark_rose_line) begin
                        r = 2'd1; g = 2'd0; b = 2'd0;
                    end else if (has_face) begin
                        r = 2'd3; g = 2'd2; b = 2'd3;
                    end else if ((scene_id == 3'd1) && ((end_ext_idx[2:0] == 3'd0) || (end_ext_idx[2:0] == 3'd1) || (end_ext_idx[2:0] == 3'd3))) begin
                        r = 2'd1; g = 2'd0; b = 2'd0;
                    end else begin
                        r = 2'd3; g = 2'd2; b = 2'd3;
                    end
                end
                if (in_box && txt2_hit) begin
                    if (blue_line) begin
                        r = 2'd0; g = 2'd0; b = 2'd3;
                    end else if (deep_plum_line) begin
                        r = 2'd1; g = 2'd0; b = 2'd1;
                    end else if (dark_rose_line) begin
                        r = 2'd1; g = 2'd0; b = 2'd0;
                    end else begin
                        r = 2'd3; g = 2'd2; b = 2'd3;
                    end
                end
                if (in_box && c1_hit) begin
                    if (cur_cursor == 2'd1) begin r = 2'd1; g = 2'd0; b = 2'd0; end
                    else                    begin r = 2'd3; g = 2'd2; b = 2'd3; end
                end
                if (in_box && c2_hit) begin
                    if (cur_cursor == 2'd2) begin r = 2'd1; g = 2'd0; b = 2'd0; end
                    else                    begin r = 2'd3; g = 2'd2; b = 2'd3; end
                end
            end else if (is_game_over) begin
                r = 2'd1; g = 2'd0; b = 2'd0;

                if (in_go_card) begin
                    if (in_go_frame) begin
                        r = 2'd3; g = 2'd1; b = 2'd2;
                    end else begin
                        r = 2'd0; g = 2'd0; b = 2'd1;
                    end
                    if (go_title_hit) begin
                        r = 2'd3; g = 2'd0; b = 2'd1;
                    end else if (go_sub_hit) begin
                        r = 2'd3; g = 2'd2; b = 2'd3;
                    end else if (in_gf0 && gf0_hit) begin
                        r = gf0_r; g = gf0_g; b = gf0_b;
                    end else if (in_gf1 && gf1_hit) begin
                        r = gf1_r; g = gf1_g; b = gf1_b;
                    end else if (in_gf2 && gf2_hit) begin
                        r = gf2_r; g = gf2_g; b = gf2_b;
                    end
                end
            end else if (in_hud_band) begin
                r = 2'd0; g = 2'd0; b = 2'd1;
                if (in_boss_arena) begin
                    if ((y >= 10'd12) && (y < 10'd22) && (xr < 10'd600)) begin
                        if (xr < boss_bar_w) begin
                            if (boss_low_rage) begin
                                r = 2'd3; g = 2'd0; b = 2'd0;
                            end else begin
                                r = 2'd3; g = 2'd1; b = 2'd2;
                            end
                        end else begin
                            r = 2'd0; g = 2'd0; b = 2'd0;
                        end
                    end
                end else begin
                    if ((y >= 10'd12) && (y < 10'd22) && (xr < 10'd600)) begin
                        if (xr < bar_w) begin
                            if (tick >= 7'd80) begin
                                r = 2'd3; g = 2'd0; b = 2'd0;
                            end else begin
                                r = 2'd3; g = 2'd1; b = 2'd2;
                            end
                        end else begin
                            r = 2'd0; g = 2'd0; b = 2'd0;
                        end
                    end
                end

                if (in_l0 && l0_hit) begin
                    r = l0_r; g = l0_g; b = l0_b;
                end else if (in_l1 && l1_hit) begin
                    r = l1_r; g = l1_g; b = l1_b;
                end else if (in_l2 && l2_hit) begin
                    r = l2_r; g = l2_g; b = l2_b;
                end
            end else begin
                if (ch == "#") begin
                    r = wall_r; g = wall_g; b = wall_b;
                end else begin
                    r = floor_r; g = floor_g; b = floor_b;
                end

                if (ch == "G") begin
                    if (goal_hit) begin
                        r = goal_r; g = goal_g; b = goal_b;
                    end
                end else if (ch == "A" || ch == "B") begin
                    if (hold_btn_hit) begin
                        r = hold_btn_r; g = hold_btn_g; b = hold_btn_b;
                    end
                end else if (ch == "a") begin
                    if (!open_a && laser_door_hit) begin
                        r = laser_door_r; g = laser_door_g; b = laser_door_b;
                    end
                end else if (is_l2_laser2) begin
                    if (!open_b && laser_door_hit) begin
                        r = laser_door_r; g = laser_door_g; b = laser_door_b;
                    end
                end else if (ch == "b" || ch == "c") begin
                    if (!door_open && laser_door_hit) begin
                        r = laser_door_r; g = laser_door_g; b = laser_door_b;
                    end
                end

                if (enemy_spr_hit) begin
                    if (enemy_heart_fill) begin
                        r = 2'd3; g = 2'd0; b = 2'd1;
                    end else begin
                        r = 2'd1; g = 2'd0; b = 2'd0;
                    end
                end

                if (is_g0 || is_g1 || is_g2) begin
                    if (spr_hit) begin
                        r = (spr_r >> 1);
                        g = (spr_g >> 1);
                        b = 2'd3;
                    end
                end

                if (is_p) begin
                    if (spr_hit) begin
                        r = spr_r; g = spr_g; b = spr_b;
                    end
                end

                if (in_boss_box && boss_hit) begin
                    if (boss_flashing) begin
                        r = 2'd3; g = 2'd3; b = 2'd3;
                    end else begin
                        r = boss_r; g = boss_g; b = boss_b;
                    end
                end
            end
        end
    end
endmodule

`default_nettype wire
