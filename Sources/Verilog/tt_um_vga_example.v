`timescale 1ns / 1ps
`default_nettype none

module tt_um_vga_example (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n,
    input  wire [2:0] out_lives,
    input  wire       out_game_over,
    output wire [6:0] out_tick,
    output wire [6:0] out_boss_hp,
    output wire [1:0] out_game_state,
    output wire [1:0] out_level,
    output wire       out_laser_hit,
    output wire       out_laser_open,
    output wire       out_boss_enemy_hit,
    output wire [1:0] out_track_sel
);
    reg [9:0] hpos, vpos;
    always @(posedge clk) begin
        if (!rst_n) begin
            hpos <= 10'd0;
            vpos <= 10'd0;
        end else if (hpos == 10'd799) begin
            hpos <= 10'd0;
            vpos <= (vpos == 10'd524) ? 10'd0 : vpos + 10'd1;
        end else begin
            hpos <= hpos + 10'd1;
        end
    end

    wire active = (hpos < 10'd640) && (vpos < 10'd480);
    wire hsync  = ~((hpos >= 10'd656) && (hpos < 10'd752));
    wire vsync  = ~((vpos >= 10'd490) && (vpos < 10'd492));

    wire frame_pulse = (hpos == 10'd0) && (vpos == 10'd480);
    wire [7:0] fpt   = ui_in[7] ? 8'd56 : 8'd24;
    reg  [7:0] fcnt;
    always @(posedge clk) begin
        if (!rst_n) begin
            fcnt <= 8'd0;
        end else if (frame_pulse) begin
            if (fcnt >= (fpt - 8'd1))
                fcnt <= 8'd0;
            else
                fcnt <= fcnt + 8'd1;
        end
    end
    wire tick_en = frame_pulse && (fcnt >= (fpt - 8'd1));

    reg [3:0] dir_lat;
    always @(posedge clk) begin
        if (!rst_n) begin
            dir_lat <= 4'd0;
        end else if (tick_en) begin
            dir_lat <= 4'd0;
        end else begin
            dir_lat <= dir_lat | ui_in[3:0];
        end
    end

    reg boss_atk_lat;
    always @(posedge clk) begin
        if (!rst_n) begin
            boss_atk_lat <= 1'b0;
        end else if (tick_en) begin
            boss_atk_lat <= 1'b0;
        end else begin
            boss_atk_lat <= boss_atk_lat | uio_in[0];
        end
    end

    wire [3:0] dir_eff    = tick_en ? (dir_lat | ui_in[3:0]) : 4'd0;
    wire       commit_p   = ui_in[4];
    wire       restart_p  = ui_in[5];
    wire       boss_atk_p = tick_en ? (boss_atk_lat | uio_in[0]) : 1'b0;

    reg sw0_s1, sw0_s2, sw0_prev;
    always @(posedge clk) begin
        if (!rst_n) begin
            sw0_s1   <= 1'b0;
            sw0_s2   <= 1'b0;
            sw0_prev <= 1'b0;
        end else begin
            sw0_s1   <= uio_in[1];
            sw0_s2   <= sw0_s1;
            sw0_prev <= sw0_s2;
        end
    end
    wire next_rise = sw0_s2 && !sw0_prev;

    reg restart_s1, restart_s2, restart_prev;
    always @(posedge clk) begin
        if (!rst_n) begin
            restart_s1   <= 1'b0;
            restart_s2   <= 1'b0;
            restart_prev <= 1'b0;
        end else begin
            restart_s1   <= restart_p;
            restart_s2   <= restart_s1;
            restart_prev <= restart_s2;
        end
    end
    wire restart_rise = restart_s2 && !restart_prev;

    wire [1:0] game_state, intro_step, choice_sel, level, gcount;
    wire [3:0] map_var;
    wire [2:0] scene_id, intro_line_idx, boss_hit_flash;
    wire [4:0] px, g0x, g1x, g2x, boss_x, ex_enemy;
    wire [3:0] py, g0y, g1y, g2y, boss_y, ey_enemy;
    wire [6:0] tick, boss_hp;
    wire       won, open_a, open_b, laser_open, boss_def, boss_blk, boss_ehit, laser_hit;
    wire [1:0] core_track_sel;

    localparam integer CLK_FREQ_HZ  = 25_000_000;
    localparam integer HOLD_SECONDS = 3;
    localparam integer HOLD_CYCLES  = CLK_FREQ_HZ * HOLD_SECONDS;

    // end_phase:
    // 0 = normal
    // 1 = outro dialog lines (s2)
    // 2 = cycling s3..s6 (end_bg_stage 0..3, 3s each)
    // 3 = black screen with large "THE END"
    reg        title_started;
    reg  [1:0] end_phase;
    reg  [3:0] end_line_idx;
    reg  [1:0] end_bg_stage;
    reg [30:0] end_timer_cnt;
    reg        boss_def_prev;

    wire boss_def_rise = boss_def && !boss_def_prev;

    always @(posedge clk) begin
        if (!rst_n) begin
            title_started <= 1'b0;
            end_phase     <= 2'd0;
            end_line_idx  <= 4'd0;
            end_bg_stage  <= 2'd0;
            end_timer_cnt <= 31'd0;
            boss_def_prev <= 1'b0;
        end else begin
            boss_def_prev <= boss_def;

            if (restart_rise && (end_phase != 2'd0)) begin
                end_phase     <= 2'd0;
                end_line_idx  <= 4'd0;
                end_bg_stage  <= 2'd0;
                end_timer_cnt <= 31'd0;
            end else if (!title_started) begin
                if (next_rise) begin
                    title_started <= 1'b1;
                end
            end else if (end_phase == 2'd1) begin
                if (next_rise) begin
                    if (end_line_idx >= 4'd10) begin
                        end_phase     <= 2'd2;
                        end_bg_stage  <= 2'd0;
                        end_timer_cnt <= 31'd0;
                    end else begin
                        end_line_idx <= end_line_idx + 4'd1;
                    end
                end
            end else if (end_phase == 2'd2) begin
                if (next_rise) begin
                    if (end_bg_stage < 2'd3) begin
                        end_bg_stage  <= end_bg_stage + 2'd1;
                        end_timer_cnt <= 31'd0;
                    end else begin
                        end_phase     <= 2'd3;
                        end_timer_cnt <= 31'd0;
                    end
                end else if (end_timer_cnt >= (HOLD_CYCLES - 1)) begin
                    end_timer_cnt <= 31'd0;
                    if (end_bg_stage < 2'd3) begin
                        end_bg_stage  <= end_bg_stage + 2'd1;
                    end else begin
                        end_phase     <= 2'd3;
                    end
                end else begin
                    end_timer_cnt <= end_timer_cnt + 31'd1;
                end
            end else if (end_phase == 2'd3) begin
                if (next_rise) begin
                    end_phase     <= 2'd0;
                    end_line_idx  <= 4'd0;
                    end_bg_stage  <= 2'd0;
                    end_timer_cnt <= 31'd0;
                    title_started <= 1'b0;
                end
            end else if (boss_def_rise) begin
                end_phase     <= 2'd1;
                end_line_idx  <= 4'd0;
                end_bg_stage  <= 2'd0;
                end_timer_cnt <= 31'd0;
            end
        end
    end

    wire core_rst = (~rst_n) || !title_started;

    wire in_outro = (end_phase != 2'd0);

    echo_core core (
        .clk               (clk),
        .rst               (core_rst),
        .tick_en           (tick_en && !in_outro),
        .dir_in            (in_outro ? 4'd0 : dir_eff),
        .commit_p          (!in_outro && commit_p),
        .boss_atk_p        (!in_outro && boss_atk_p),
        .restart_p         (restart_rise),
        .next_p            (!in_outro && next_rise),
        .game_state        (game_state),
        .intro_step        (intro_step),
        .scene_id          (scene_id),
        .intro_line_idx    (intro_line_idx),
        .choice_sel        (choice_sel),
        .level             (level),
        .map_var           (map_var),
        .px                (px),
        .py                (py),
        .gcount            (gcount),
        .tick              (tick),
        .won               (won),
        .g0x               (g0x),
        .g0y               (g0y),
        .g1x               (g1x),
        .g1y               (g1y),
        .g2x               (g2x),
        .g2y               (g2y),
        .open_a            (open_a),
        .open_b            (open_b),
        .laser_open        (laser_open),
        .boss_x            (boss_x),
        .boss_y            (boss_y),
        .boss_hp           (boss_hp),
        .boss_defeated     (boss_def),
        .boss_block_active (boss_blk),
        .boss_hit_flash    (boss_hit_flash),
        .ex_enemy          (ex_enemy),
        .ey_enemy          (ey_enemy),
        .boss_enemy_hit    (boss_ehit),
        .laser_hit         (laser_hit),
        .track_sel         (core_track_sel)
    );

    wire [2:0] mapped_scene = (scene_id == 3'd0) ? 3'd1 :
                              (scene_id == 3'd1) ? 3'd2 :
                              (scene_id == 3'd2) ? 3'd3 :
                              (scene_id == 3'd3) ? 3'd4 : 3'd5;

    wire [1:0] disp_game_state = (!title_started || (end_phase != 2'd0)) ? 2'd0 : game_state;
    wire [2:0] disp_scene_id   = !title_started      ? 3'd0 :
                                 (end_phase != 2'd0) ? 3'd6 :
                                 mapped_scene;
    wire [3:0] disp_line_idx   = (end_phase == 2'd1) ? end_line_idx :
                                 (end_phase == 2'd2) ? (4'd11 + {2'd0, end_bg_stage}) :
                                 (end_phase == 2'd3) ? 4'd15 :
                                 {1'b0, intro_line_idx};

    wire [1:0] R, G, B;
    echo_render rend (
        .clk               (clk),
        .rst               (~rst_n),
        .x                 (hpos),
        .y                 (vpos),
        .active            (active),
        .game_state        (disp_game_state),
        .intro_step        (intro_step),
        .scene_id          (disp_scene_id),
        .intro_line_idx    (disp_line_idx[2:0]),
        .end_ext_idx       (disp_line_idx),
        .choice_sel        (choice_sel),
        .level             (level),
        .map_var           (map_var),
        .lives             (out_lives),
        .game_over         (out_game_over),
        .px                (px),
        .py                (py),
        .gcount            (gcount),
        .g0x               (g0x),
        .g0y               (g0y),
        .g1x               (g1x),
        .g1y               (g1y),
        .g2x               (g2x),
        .g2y               (g2y),
        .tick              (tick),
        .won               (won),
        .open_a            (open_a),
        .open_b            (open_b),
        .laser_open        (laser_open),
        .boss_x            (boss_x),
        .boss_y            (boss_y),
        .boss_hp           (boss_hp),
        .boss_defeated     (boss_def),
        .boss_block_active (boss_blk),
        .boss_hit_flash    (boss_hit_flash),
        .ex_enemy          (ex_enemy),
        .ey_enemy          (ey_enemy),
        .r                 (R),
        .g                 (G),
        .b                 (B)
    );

    assign out_tick           = tick;
    assign out_boss_hp        = boss_hp;
    assign out_game_state     = disp_game_state;
    assign out_level          = level;
    assign out_laser_hit      = laser_hit;
    assign out_laser_open     = laser_open;
    assign out_boss_enemy_hit = boss_ehit;

    assign out_track_sel = (disp_game_state == 2'd2) ? 2'd2 :
                           (disp_game_state == 2'd1) ? 2'd1 :
                           (disp_scene_id   == 3'd6) ? 2'd3 : core_track_sel;

    assign uo_out  = {hsync, B[0], G[0], R[0], vsync, B[1], G[1], R[1]};
    assign uio_out = 8'd0;
    assign uio_oe  = 8'd0;

    wire _unused = &{ena, 1'b0};
endmodule

`default_nettype wire
