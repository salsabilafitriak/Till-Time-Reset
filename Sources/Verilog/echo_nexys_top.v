`timescale 1ns / 1ps
`default_nettype none

module echo_nexys_top (
    input  wire        CLK100MHZ,
    input  wire        CPU_RESETN,
    input  wire        BTNU,
    input  wire        BTND,
    input  wire        BTNL,
    input  wire        BTNR,
    input  wire        BTNC,
    input  wire [15:0] SW,
    input  wire        MIC_DATA,
    output wire        MIC_CLK,
    output wire        AUD_PWM,
    output wire        AUD_SD,
    output wire [3:0]  VGA_R,
    output wire [3:0]  VGA_G,
    output wire [3:0]  VGA_B,
    output wire        VGA_HS,
    output wire        VGA_VS,
    output wire        CA,
    output wire        CB,
    output wire        CC,
    output wire        CD,
    output wire        CE,
    output wire        CF,
    output wire        CG,
    output wire [7:0]  AN,
    output wire [15:0] LED
);
    reg [1:0] clk_div;
    always @(posedge CLK100MHZ) begin
        if (!CPU_RESETN) clk_div <= 2'd0;
        else             clk_div <= clk_div + 2'd1;
    end

    wire clk_25m;
    BUFG u_clk25_bufg (
        .I(clk_div[1]),
        .O(clk_25m)
    );

    reg [1:0] rst_sync;
    always @(posedge clk_25m or negedge CPU_RESETN) begin
        if (!CPU_RESETN) rst_sync <= 2'b00;
        else             rst_sync <= {rst_sync[0], 1'b1};
    end
    wire rst_n_25m = rst_sync[1];

    reg [4:0] btn_s1, btn_s2;
    always @(posedge clk_25m) begin
        if (!rst_n_25m) begin
            btn_s1 <= 5'd0;
            btn_s2 <= 5'd0;
        end else begin
            btn_s1 <= {BTNC, BTNU, BTND, BTNL, BTNR};
            btn_s2 <= btn_s1;
        end
    end

    reg [17:0] db_cnt [0:4];
    reg [4:0]  btn_clean;
    integer k;
    always @(posedge clk_25m) begin
        if (!rst_n_25m) begin
            btn_clean <= 5'd0;
            for (k = 0; k < 5; k = k + 1) db_cnt[k] <= 18'd0;
        end else begin
            for (k = 0; k < 5; k = k + 1) begin
                if (btn_s2[k] == btn_clean[k]) begin
                    db_cnt[k] <= 18'd0;
                end else if (db_cnt[k] == 18'd249_999) begin
                    btn_clean[k] <= btn_s2[k];
                    db_cnt[k]    <= 18'd0;
                end else begin
                    db_cnt[k] <= db_cnt[k] + 18'd1;
                end
            end
        end
    end

    wire btnc_clean = btn_clean[4];
    wire btnu_clean = btn_clean[3];
    wire btnd_clean = btn_clean[2];
    wire btnl_clean = btn_clean[1];
    wire btnr_clean = btn_clean[0];

    reg [15:0] sw_s1, sw_s2;
    always @(posedge clk_25m) begin
        if (!rst_n_25m) begin
            sw_s1 <= 16'd0;
            sw_s2 <= 16'd0;
        end else begin
            sw_s1 <= SW;
            sw_s2 <= sw_s1;
        end
    end

    reg [17:0] sw0_db_cnt, sw1_db_cnt, sw2_db_cnt;
    reg        sw0_clean, sw1_clean, sw2_clean;
    always @(posedge clk_25m) begin
        if (!rst_n_25m) begin
            sw0_clean  <= 1'b0;
            sw0_db_cnt <= 18'd0;
            sw1_clean  <= 1'b0;
            sw1_db_cnt <= 18'd0;
            sw2_clean  <= 1'b0;
            sw2_db_cnt <= 18'd0;
        end else begin
            if (sw_s2[0] == sw0_clean) begin
                sw0_db_cnt <= 18'd0;
            end else if (sw0_db_cnt == 18'd249_999) begin
                sw0_clean  <= sw_s2[0];
                sw0_db_cnt <= 18'd0;
            end else begin
                sw0_db_cnt <= sw0_db_cnt + 18'd1;
            end

            if (sw_s2[1] == sw1_clean) begin
                sw1_db_cnt <= 18'd0;
            end else if (sw1_db_cnt == 18'd249_999) begin
                sw1_clean  <= sw_s2[1];
                sw1_db_cnt <= 18'd0;
            end else begin
                sw1_db_cnt <= sw1_db_cnt + 18'd1;
            end

            if (sw_s2[2] == sw2_clean) begin
                sw2_db_cnt <= 18'd0;
            end else if (sw2_db_cnt == 18'd249_999) begin
                sw2_clean  <= sw_s2[2];
                sw2_db_cnt <= 18'd0;
            end else begin
                sw2_db_cnt <= sw2_db_cnt + 18'd1;
            end
        end
    end

    reg       btnc_prev, sw0_prev, sw1_prev, sw2_prev, sw4_prev, sw15_prev;
    reg [3:0] dir_prev;
    always @(posedge clk_25m) begin
        if (!rst_n_25m) begin
            btnc_prev <= 1'b0;
            sw0_prev  <= 1'b0;
            sw1_prev  <= 1'b0;
            sw2_prev  <= 1'b0;
            sw4_prev  <= 1'b0;
            sw15_prev <= 1'b0;
            dir_prev  <= 4'd0;
        end else begin
            btnc_prev <= btnc_clean;
            sw0_prev  <= sw0_clean;
            sw1_prev  <= sw1_clean;
            sw2_prev  <= sw2_clean;
            sw4_prev  <= sw_s2[4];
            sw15_prev <= sw_s2[15];
            dir_prev  <= {btnu_clean, btnd_clean, btnl_clean, btnr_clean};
        end
    end

    wire       btnc_edge = btnc_clean & ~btnc_prev;
    wire       sw0_edge  = sw0_clean  & ~sw0_prev;
    wire       sw1_edge  = sw1_clean  & ~sw1_prev;
    wire       sw2_edge  = sw2_clean  & ~sw2_prev;
    wire       sw4_edge  = sw_s2[4]   & ~sw4_prev;
    wire       sw15_edge = sw_s2[15]  & ~sw15_prev;
    wire [3:0] dir_edge  = {btnu_clean, btnd_clean, btnl_clean, btnr_clean} & ~dir_prev;
    wire [3:0] dir_held  = {btnu_clean, btnd_clean, btnl_clean, btnr_clean};

    wire [6:0] tick_val;
    wire [6:0] boss_hp_val;
    wire [1:0] game_state_val;
    wire [1:0] level_val;
    wire       laser_hit_core;
    wire       laser_open_core;
    wire       boss_enemy_hit_core;
    wire [1:0] track_sel_val;

    wire [8:0] tick_x3 = {2'b00, tick_val} * 9'd3;
    wire [8:0] elapsed = (tick_x3 + 9'd4) / 9'd5;
    wire [6:0] cd_sec  = (elapsed >= 9'd60) ? 7'd0 : (7'd60 - elapsed[6:0]);

    reg [2:0] lives;
    reg [1:0] prev_game_state;
    reg [1:0] prev_level_val;
    reg       cd_zero_prev;
    reg [6:0] prev_cd_sec;
    reg       game_over;

    wire laser_hit         = (game_state_val == 2'd1) && laser_hit_core;
    wire cd_is_zero        = (cd_sec == 7'd0) && (game_state_val == 2'd1);
    wire timeout_pulse     = cd_is_zero && !cd_zero_prev;
    wire time_jumped       = (cd_sec < prev_cd_sec) && (cd_sec != 7'd0) && ((prev_cd_sec - cd_sec) > 7'd5);
    wire skip_to_next_life = (game_state_val == 2'd1) && time_jumped;
    wire btnc_end_loop     = (game_state_val == 2'd1) && btnc_edge;
    wire life_loss_pulse   = timeout_pulse | skip_to_next_life | btnc_end_loop;

    wire entering_boss_arena = (prev_game_state != 2'd2) && (game_state_val == 2'd2);
    wire entering_gameplay   = (prev_game_state == 2'd0) && (game_state_val != 2'd0);

    always @(posedge clk_25m) begin
        if (!rst_n_25m) begin
            lives           <= 3'd3;
            prev_game_state <= 2'd0;
            prev_level_val  <= 2'd0;
            cd_zero_prev    <= 1'b0;
            prev_cd_sec     <= 7'd60;
            game_over       <= 1'b0;
        end else begin
            prev_game_state <= game_state_val;
            prev_level_val  <= level_val;
            cd_zero_prev    <= cd_is_zero;
            prev_cd_sec     <= cd_sec;

            if (game_state_val == 2'd0) begin
                lives     <= 3'd3;
                game_over <= 1'b0;
            end else if (entering_gameplay || entering_boss_arena ||
                         (level_val != prev_level_val) || sw4_edge) begin
                lives     <= 3'd3;
                game_over <= 1'b0;
            end else if (!game_over) begin
                if (laser_hit) begin
                    lives     <= 3'd0;
                    game_over <= 1'b1;
                end else if ((life_loss_pulse || boss_enemy_hit_core) && (lives > 3'd0)) begin
                    if (lives == 3'd1) begin
                        lives     <= 3'd0;
                        game_over <= 1'b1;
                    end else begin
                        lives <= lives - 3'd1;
                    end
                end
            end
        end
    end

    wire       restart_for_c = (game_state_val != 2'd0) && sw4_edge;
    wire [3:0] dir_ctrl      = (game_state_val == 2'd2) ? (dir_edge | dir_held) : dir_edge;
    wire [3:0] dlg_choice_in = {3'b000, sw1_edge};
    wire [3:0] dir_active    = (game_state_val == 2'd0) ? dlg_choice_in : dir_ctrl;

    wire [7:0] ui_in_mapped = {
        sw_s2[7],
        restart_for_c,
        sw4_edge,
        btnc_edge,
        dir_active
    };

    wire [7:0] uio_in_mapped = {6'd0, sw0_edge, sw15_edge};
    wire [7:0] uo_out, uio_out, uio_oe;

    tt_um_vga_example game_inst (
        .ui_in              (ui_in_mapped),
        .uo_out             (uo_out),
        .uio_in             (uio_in_mapped),
        .uio_out            (uio_out),
        .uio_oe             (uio_oe),
        .ena                (1'b1),
        .clk                (clk_25m),
        .rst_n              (rst_n_25m),
        .out_lives          (lives),
        .out_game_over      (game_over),
        .out_tick           (tick_val),
        .out_boss_hp        (boss_hp_val),
        .out_game_state     (game_state_val),
        .out_level          (level_val),
        .out_laser_hit      (laser_hit_core),
        .out_laser_open     (laser_open_core),
        .out_boss_enemy_hit (boss_enemy_hit_core),
        .out_track_sel      (track_sel_val)
    );

    wire [1:0] r2    = {uo_out[0], uo_out[4]};
    wire [1:0] g2    = {uo_out[1], uo_out[5]};
    wire [1:0] b2    = {uo_out[2], uo_out[6]};
    wire       hs_in = uo_out[7];
    wire       vs_in = uo_out[3];

    reg [3:0] vga_r_q, vga_g_q, vga_b_q;
    reg       vga_hs_q, vga_vs_q;
    always @(posedge clk_25m) begin
        if (!rst_n_25m) begin
            vga_r_q  <= 4'd0;
            vga_g_q  <= 4'd0;
            vga_b_q  <= 4'd0;
            vga_hs_q <= 1'b1;
            vga_vs_q <= 1'b1;
        end else begin
            vga_r_q  <= {r2, r2};
            vga_g_q  <= {g2, g2};
            vga_b_q  <= {b2, b2};
            vga_hs_q <= hs_in;
            vga_vs_q <= vs_in;
        end
    end

    assign VGA_R  = vga_r_q;
    assign VGA_G  = vga_g_q;
    assign VGA_B  = vga_b_q;
    assign VGA_HS = vga_hs_q;
    assign VGA_VS = vga_vs_q;

    reg [3:0] cd_tens, cd_ones;
    always @(*) begin
        if (cd_sec >= 7'd60) begin
            cd_tens = 4'd6;
            cd_ones = cd_sec - 7'd60;
        end else if (cd_sec >= 7'd50) begin
            cd_tens = 4'd5;
            cd_ones = cd_sec - 7'd50;
        end else if (cd_sec >= 7'd40) begin
            cd_tens = 4'd4;
            cd_ones = cd_sec - 7'd40;
        end else if (cd_sec >= 7'd30) begin
            cd_tens = 4'd3;
            cd_ones = cd_sec - 7'd30;
        end else if (cd_sec >= 7'd20) begin
            cd_tens = 4'd2;
            cd_ones = cd_sec - 7'd20;
        end else if (cd_sec >= 7'd10) begin
            cd_tens = 4'd1;
            cd_ones = cd_sec - 7'd10;
        end else begin
            cd_tens = 4'd0;
            cd_ones = cd_sec[3:0];
        end
    end

    reg [3:0] bhp_tens, bhp_ones;
    always @(*) begin
        if (boss_hp_val >= 7'd60) begin
            bhp_tens = 4'd6;
            bhp_ones = boss_hp_val - 7'd60;
        end else if (boss_hp_val >= 7'd50) begin
            bhp_tens = 4'd5;
            bhp_ones = boss_hp_val - 7'd50;
        end else if (boss_hp_val >= 7'd40) begin
            bhp_tens = 4'd4;
            bhp_ones = boss_hp_val - 7'd40;
        end else if (boss_hp_val >= 7'd30) begin
            bhp_tens = 4'd3;
            bhp_ones = boss_hp_val - 7'd30;
        end else if (boss_hp_val >= 7'd20) begin
            bhp_tens = 4'd2;
            bhp_ones = boss_hp_val - 7'd20;
        end else if (boss_hp_val >= 7'd10) begin
            bhp_tens = 4'd1;
            bhp_ones = boss_hp_val - 7'd10;
        end else begin
            bhp_tens = 4'd0;
            bhp_ones = boss_hp_val[3:0];
        end
    end

    wire       boss_mode = (game_state_val == 2'd2) && !game_over;
    wire [3:0] d0_val    = game_over ? 4'd0 : (boss_mode ? bhp_ones : cd_ones);
    wire [3:0] d1_val    = game_over ? 4'd0 : (boss_mode ? bhp_tens : cd_tens);

    reg [16:0] scan_cnt;
    always @(posedge clk_25m) begin
        if (!rst_n_25m) scan_cnt <= 17'd0;
        else             scan_cnt <= scan_cnt + 17'd1;
    end
    wire       sel_tens  = scan_cnt[16];
    wire [3:0] cur_digit = sel_tens ? d1_val : d0_val;
    assign AN = sel_tens ? 8'b1111_1101 : 8'b1111_1110;

    reg [6:0] seg_n;
    always @(*) begin
        case (cur_digit)
            4'h0:    seg_n = 7'b1000000;
            4'h1:    seg_n = 7'b1111001;
            4'h2:    seg_n = 7'b0100100;
            4'h3:    seg_n = 7'b0110000;
            4'h4:    seg_n = 7'b0011001;
            4'h5:    seg_n = 7'b0010010;
            4'h6:    seg_n = 7'b0000010;
            4'h7:    seg_n = 7'b1111000;
            4'h8:    seg_n = 7'b0000000;
            4'h9:    seg_n = 7'b0010000;
            4'hA:    seg_n = 7'b0000011;
            default: seg_n = 7'b1111111;
        endcase
    end
    assign {CG, CF, CE, CD, CC, CB, CA} = seg_n;

    wire bgm_pwm_raw, bgm_sd_raw;
    bgm_player #(.CLK_HZ(100_000_000)) u_bgm (
        .clk       (CLK100MHZ),
        .rst       (!CPU_RESETN),
        .enable    (1'b1),
        .track_sel (track_sel_val),
        .audio_pwm (bgm_pwm_raw),
        .audio_sd  (bgm_sd_raw)
    );

    assign AUD_SD  = bgm_sd_raw;
    assign AUD_PWM = bgm_pwm_raw ? 1'bz : 1'b0;

    reg [3:0] mic_clk_div;
    always @(posedge clk_25m) begin
        if (!rst_n_25m) mic_clk_div <= 4'd0;
        else if (mic_clk_div == 4'd4) mic_clk_div <= 4'd0;
        else                          mic_clk_div <= mic_clk_div + 4'd1;
    end
    wire mic_clk_tick = (mic_clk_div == 4'd4);

    reg mic_clk_q, mic_data_s1, mic_data_s2;
    reg [7:0] pdm_ones_cnt;
    reg [9:0] pdm_sample_cnt;
    reg       sound_detected;

    always @(posedge clk_25m) begin
        if (!rst_n_25m) begin
            mic_clk_q      <= 1'b0;
            mic_data_s1    <= 1'b0;
            mic_data_s2    <= 1'b0;
            pdm_ones_cnt   <= 8'd0;
            pdm_sample_cnt <= 10'd0;
            sound_detected <= 1'b0;
        end else if (mic_clk_tick) begin
            mic_clk_q   <= ~mic_clk_q;
            mic_data_s1 <= MIC_DATA;
            mic_data_s2 <= mic_data_s1;

            if (mic_clk_q) begin
                if (pdm_sample_cnt == 10'd999) begin
                    sound_detected <= (pdm_ones_cnt > 8'd165) || (pdm_ones_cnt < 8'd90);
                    pdm_ones_cnt   <= 8'd0;
                    pdm_sample_cnt <= 10'd0;
                end else begin
                    pdm_sample_cnt <= pdm_sample_cnt + 10'd1;
                    if (mic_data_s2 && (pdm_ones_cnt != 8'hFF))
                        pdm_ones_cnt <= pdm_ones_cnt + 8'd1;
                end
            end
        end
    end

    assign MIC_CLK = mic_clk_q;

    reg [25:0] hb_cnt;
    always @(posedge CLK100MHZ) begin
        if (!CPU_RESETN) hb_cnt <= 26'd0;
        else             hb_cnt <= hb_cnt + 26'd1;
    end

    assign LED = {
        sound_detected, hb_cnt[24], sw_s2[15], sw_s2[7], sw_s2[4],
        btnc_clean, btnu_clean, btnd_clean, btnl_clean, btnr_clean,
        vga_vs_q, vga_hs_q, rst_n_25m, sw2_clean, sw1_clean, sw0_clean
    };

    wire _unused_top = &{level_val, laser_open_core, sw2_edge, sw1_edge, sw0_edge,
                         btnc_edge, sw15_edge, uio_out, uio_oe, 1'b0};
endmodule

`default_nettype wire
