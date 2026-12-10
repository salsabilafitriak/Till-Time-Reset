`timescale 1ns / 1ps
`default_nettype none

module echo_core (
    input  wire         clk,
    input  wire         rst,
    input  wire         tick_en,
    input  wire [3:0]   dir_in,
    input  wire         commit_p,
    input  wire         boss_atk_p,
    input  wire         restart_p,
    input  wire         next_p,
    output reg  [1:0]   game_state,
    output reg  [1:0]   intro_step,
    output reg  [2:0]   scene_id,
    output reg  [2:0]   intro_line_idx,
    output reg  [1:0]   choice_sel,
    output reg  [1:0]   level,
    output reg  [3:0]   map_var,
    output reg  [4:0]   px,
    output reg  [3:0]   py,
    output reg  [1:0]   gcount,
    output reg  [6:0]   tick,
    output reg          won,
    output wire [4:0]   g0x, output wire [3:0] g0y,
    output wire [4:0]   g1x, output wire [3:0] g1y,
    output wire [4:0]   g2x, output wire [3:0] g2y,
    output wire         open_a,
    output wire         open_b,
    output wire         laser_open,
    output wire [4:0]   boss_x,
    output wire [3:0]   boss_y,
    output wire [6:0]   boss_hp,
    output wire         boss_defeated,
    output wire         boss_block_active,
    output wire [2:0]   boss_hit_flash,
    output wire [4:0]   ex_enemy,
    output wire [3:0]   ey_enemy,
    output wire         boss_enemy_hit,
    output reg          laser_hit,
    output wire [1:0]   track_sel
);
    localparam [6:0] ROUND = 7'd100;
    localparam [2:0] D_NONE = 3'd0, D_UP = 3'd1, D_DOWN = 3'd2,
                     D_LEFT = 3'd3, D_RIGHT = 3'd4;

    assign track_sel = (game_state == 2'd2) ? 2'd2 :
                       (game_state == 2'd1) ? 2'd1 :
                       (scene_id   == 3'd6) ? 2'd3 : 2'd0;

    wire [4:0] sx, ax, bx, ex;
    wire [3:0] sy, ay, by, ey;
    echo_level_info info (
        .level(level), .var_sel(map_var),
        .sx(sx), .sy(sy), .ax(ax), .ay(ay),
        .bx(bx), .by(by), .ex(ex), .ey(ey)
    );

    reg [4:0]  gx  [0:2];
    reg [3:0]  gy  [0:2];
    reg [6:0]  glen [0:2];
    reg [2:0]  mem  [0:511];
    reg        init_req;
    reg        boss_rst_pulse;
    reg [1:0]  prev_game_state;
    reg [15:0] rng_lfsr;
    wire [3:0] next_rand_var = rng_lfsr[3:0] ^ rng_lfsr[11:8];

    assign g0x = gx[0]; assign g0y = gy[0];
    assign g1x = gx[1]; assign g1y = gy[1];
    assign g2x = gx[2]; assign g2y = gy[2];

    wire pa = (px == ax) && (py == ay);
    wire pb = (px == bx) && (py == by);
    wire a0 = (gcount > 2'd0) && (gx[0] == ax) && (gy[0] == ay);
    wire a1 = (gcount > 2'd1) && (gx[1] == ax) && (gy[1] == ay);
    wire a2 = (gcount > 2'd2) && (gx[2] == ax) && (gy[2] == ay);
    wire b0 = (gcount > 2'd0) && (gx[0] == bx) && (gy[0] == by);
    wire b1 = (gcount > 2'd1) && (gx[1] == bx) && (gy[1] == by);
    wire b2 = (gcount > 2'd2) && (gx[2] == bx) && (gy[2] == by);

    // Pure hold buttons: Door A and Door B open ONLY while Player or a Ghost is standing on them
    assign open_a = (game_state == 2'd1) && (pa | a0 | a1 | a2);
    assign open_b = (game_state == 2'd1) && (pb | b0 | b1 | b2);

    wire has_two_lasers    = (level == 2'd1) || (level == 2'd2);
    wire laser1_open       = open_a;
    wire laser2_open       = has_two_lasers ? open_b : 1'b1;
    wire buttons_for_laser = has_two_lasers ? (laser1_open & laser2_open) : laser1_open;
    assign laser_open = (game_state == 2'd1) && buttons_for_laser;

    reg [2:0] dsel;
    always @* begin
        if      (dir_in[3]) dsel = D_UP;
        else if (dir_in[2]) dsel = D_DOWN;
        else if (dir_in[1]) dsel = D_LEFT;
        else if (dir_in[0]) dsel = D_RIGHT;
        else                dsel = D_NONE;
    end

    function [4:0] mvx(input [4:0] x, input [2:0] d);
        begin
            if (d == D_RIGHT)
                mvx = (x < 5'd19) ? (x + 5'd1) : x;
            else if (d == D_LEFT)
                mvx = (x > 5'd0)  ? (x - 5'd1) : x;
            else
                mvx = x;
        end
    endfunction

    function [3:0] mvy(input [3:0] y, input [2:0] d);
        begin
            if (d == D_DOWN)
                mvy = (y < 4'd13) ? (y + 4'd1) : y;
            else if (d == D_UP)
                mvy = (y > 4'd0)  ? (y - 4'd1) : y;
            else
                mvy = y;
        end
    endfunction

    wire [4:0] nx = mvx(px, dsel);
    wire [3:0] ny = mvy(py, dsel);

    wire [7:0] tchar, cchar;
    echo_level_rom rom_t (.level(level), .var_sel(map_var), .tx(nx), .my(ny), .ch(tchar));
    echo_level_rom rom_c (.level(level), .var_sel(map_var), .tx(px), .my(py), .ch(cchar));

    wire is_l2_laser2_next = has_two_lasers && (tchar == "b");
    wire is_l2_laser2_curr = has_two_lasers && (cchar == "b");

    wire t_closed = !has_two_lasers && !is_l2_laser2_next &&
                    (((tchar == "b") || (tchar == "c")) && !open_b);
    wire c_closed = !has_two_lasers && !is_l2_laser2_curr &&
                    (((tchar == "b") || (cchar == "c")) && !open_b);

    wire hit_laser_1 = (tchar == "a") && !open_a;
    wire hit_laser_2 = is_l2_laser2_next && !open_b;
    wire push_into_laser = (dsel != D_NONE) && (hit_laser_1 || hit_laser_2);

    wire move_ok = (dsel != D_NONE) && (tchar != "#") && !t_closed && !push_into_laser;
    wire [4:0] npx = move_ok ? nx : px;
    wire [3:0] npy = move_ok ? ny : py;
    wire at_goal = (npx == ex) && (npy == ey);

    wire [2:0] gd0 = mem[{2'd0, tick}];
    wire [2:0] gd1 = mem[{2'd1, tick}];
    wire [2:0] gd2 = mem[{2'd2, tick}];

    reg next_prev, commit_prev, dir0_prev;
    always @(posedge clk) begin
        if (rst) begin
            next_prev   <= 1'b0;
            commit_prev <= 1'b0;
            dir0_prev   <= 1'b0;
        end else begin
            next_prev   <= next_p;
            commit_prev <= commit_p;
            dir0_prev   <= dir_in[0];
        end
    end

    wire next_rise   = next_p   && !next_prev;
    wire commit_rise = commit_p && !commit_prev;
    wire move_c_rise = dir_in[0] && !dir0_prev;

    task start_round;
        begin
            px    <= sx;  py    <= sy;
            tick  <= 7'd0;
            gx[0] <= sx;  gy[0] <= sy;
            gx[1] <= sx;  gy[1] <= sy;
            gx[2] <= sx;  gy[2] <= sy;
        end
    endtask

    task reset_echo_history;
        begin
            gcount  <= 2'd0;
            glen[0] <= 7'd0;
            glen[1] <= 7'd0;
            glen[2] <= 7'd0;
            won     <= 1'b0;
        end
    endtask

    task finish_round(input [6:0] len);
        begin
            if (gcount == 2'd3) begin
                reset_echo_history;
                start_round;
            end else begin
                glen[gcount] <= len;
                gcount       <= gcount + 2'd1;
                start_round;
            end
        end
    endtask

    wire [4:0] b_px, b_bx, b_ex;
    wire [3:0] b_py, b_by, b_ey;
    wire [6:0] b_hp;
    wire [2:0] b_flash;
    wire       b_def, b_blk, b_ehit;

    boss_core boss_inst (
        .clk               (clk),
        .rst               (rst || (game_state != 2'd2) || boss_rst_pulse),
        .tick_en           (tick_en),
        .dir_in            (dir_in),
        .attack_p          (boss_atk_p),
        .px                (b_px),
        .py                (b_py),
        .bx                (b_bx),
        .by                (b_by),
        .boss_hp           (b_hp),
        .boss_defeated     (b_def),
        .boss_block_active (b_blk),
        .boss_hit_flash    (b_flash),
        .ex_enemy          (b_ex),
        .ey_enemy          (b_ey),
        .enemy_hit_p       (b_ehit)
    );

    assign boss_x            = b_bx;
    assign boss_y            = b_by;
    assign boss_hp           = b_hp;
    assign boss_defeated     = b_def;
    assign boss_block_active = b_blk;
    assign boss_hit_flash    = (game_state == 2'd2) ? b_flash : 3'd0;
    assign ex_enemy          = b_ex;
    assign ey_enemy          = b_ey;
    assign boss_enemy_hit    = (game_state == 2'd2) && b_ehit;

    wire _unused_core = &{b_ex[0], b_ey[0], 1'b0};

    wire is_choice_step = (game_state == 2'd0) &&
                          ((scene_id == 3'd1) || (scene_id == 3'd2)) &&
                          (intro_line_idx == 3'd0);

    always @(posedge clk) begin
        if (rst) begin
            game_state      <= 2'd0;
            prev_game_state <= 2'd0;
            intro_step      <= 2'd0;
            scene_id        <= 3'd0;
            intro_line_idx  <= 3'd0;
            choice_sel      <= 2'd1;
            level           <= 2'd0;
            map_var         <= 4'd0;
            init_req        <= 1'b1;
            boss_rst_pulse  <= 1'b0;
            rng_lfsr        <= 16'hACE1;
            tick            <= 7'd0;
            px              <= 5'd1;
            py              <= 4'd1;
            laser_hit       <= 1'b0;
            reset_echo_history;
        end else begin
            rng_lfsr        <= {rng_lfsr[14:0], rng_lfsr[15] ^ rng_lfsr[13] ^ rng_lfsr[12] ^ rng_lfsr[10]};
            prev_game_state <= game_state;
            boss_rst_pulse  <= 1'b0;
            laser_hit       <= 1'b0;

            if ((game_state == 2'd2) && (prev_game_state != 2'd2)) begin
                boss_rst_pulse <= 1'b1;
            end

            case (game_state)
                2'd0: begin
                    tick      <= 7'd0;
                    laser_hit <= 1'b0;

                    if (is_choice_step) begin
                        if (choice_sel == 2'd0)
                            choice_sel <= 2'd1;

                        if (move_c_rise) begin
                            choice_sel <= (choice_sel == 2'd2) ? 2'd1 : 2'd2;
                        end

                        if (next_rise) begin
                            if (choice_sel == 2'd0)
                                choice_sel <= 2'd1;
                            intro_line_idx <= 3'd1;
                        end
                    end else if (next_rise) begin
                        if (scene_id == 3'd0) begin
                            if (intro_line_idx < 3'd7) begin
                                intro_line_idx <= intro_line_idx + 3'd1;
                                intro_step     <= 2'd1;
                            end else begin
                                intro_line_idx <= 3'd0;
                                intro_step     <= 2'd0;
                                choice_sel     <= 2'd1;
                                map_var        <= next_rand_var;
                                game_state     <= 2'd1;
                                level          <= 2'd0;
                                tick           <= 7'd0;
                                init_req       <= 1'b1;
                            end
                        end else if (scene_id == 3'd1) begin
                            if (intro_line_idx < 3'd5) begin
                                intro_line_idx <= intro_line_idx + 3'd1;
                            end else begin
                                intro_line_idx <= 3'd0;
                                choice_sel     <= 2'd1;
                                map_var        <= next_rand_var;
                                game_state     <= 2'd1;
                                level          <= 2'd1;
                                tick           <= 7'd0;
                                init_req       <= 1'b1;
                            end
                        end else if (scene_id == 3'd2) begin
                            intro_line_idx <= 3'd0;
                            choice_sel     <= 2'd1;
                            scene_id       <= 3'd3;
                        end else if (scene_id == 3'd3) begin
                            if (intro_line_idx < 3'd4) begin
                                intro_line_idx <= intro_line_idx + 3'd1;
                            end else begin
                                intro_line_idx <= 3'd0;
                                choice_sel     <= 2'd1;
                                map_var        <= next_rand_var;
                                game_state     <= 2'd1;
                                level          <= 2'd2;
                                tick           <= 7'd0;
                                init_req       <= 1'b1;
                            end
                        end else if (scene_id == 3'd4) begin
                            if (intro_line_idx < 3'd2) begin
                                intro_line_idx <= intro_line_idx + 3'd1;
                            end else begin
                                intro_line_idx <= 3'd0;
                                choice_sel     <= 2'd1;
                                map_var        <= 4'd0;
                                px             <= b_px;
                                py             <= b_py;
                                boss_rst_pulse <= 1'b1;
                                game_state     <= 2'd2;
                            end
                        end
                    end
                end

                2'd1: begin
                    if (init_req) begin
                        laser_hit <= 1'b0;
                        reset_echo_history;
                        start_round;
                        init_req  <= 1'b0;
                    end else if (restart_p) begin
                        laser_hit <= 1'b0;
                        map_var   <= (next_rand_var == map_var) ? (map_var + 4'd1) : next_rand_var;
                        init_req  <= 1'b1;
                    end else if (next_rise) begin
                        intro_step <= intro_step + 2'd1;
                    end else if (commit_rise && !won) begin
                        if (tick != 7'd0) finish_round(tick);
                    end else if (tick_en && !won) begin
                        if (push_into_laser) begin
                            laser_hit <= 1'b1;
                        end else if (c_closed) begin
                            start_round;
                        end else begin
                            px <= npx;
                            py <= npy;
                            mem[{gcount, tick}] <= move_ok ? dsel : D_NONE;

                            if (gcount > 2'd0 && tick < glen[0]) begin
                                gx[0] <= mvx(gx[0], gd0);
                                gy[0] <= mvy(gy[0], gd0);
                            end
                            if (gcount > 2'd1 && tick < glen[1]) begin
                                gx[1] <= mvx(gx[1], gd1);
                                gy[1] <= mvy(gy[1], gd1);
                            end
                            if (gcount > 2'd2 && tick < glen[2]) begin
                                gx[2] <= mvx(gx[2], gd2);
                                gy[2] <= mvy(gy[2], gd2);
                            end

                            if (at_goal) begin
                                if (level == 2'd0) begin
                                    reset_echo_history;
                                    scene_id       <= 3'd1;
                                    intro_line_idx <= 3'd0;
                                    choice_sel     <= 2'd1;
                                    game_state     <= 2'd0;
                                end else if (level == 2'd1) begin
                                    reset_echo_history;
                                    scene_id       <= 3'd2;
                                    intro_line_idx <= 3'd0;
                                    choice_sel     <= 2'd1;
                                    game_state     <= 2'd0;
                                end else begin
                                    reset_echo_history;
                                    scene_id       <= 3'd4;
                                    intro_line_idx <= 3'd0;
                                    choice_sel     <= 2'd1;
                                    game_state     <= 2'd0;
                                end
                            end else if (tick == (ROUND - 7'd1)) begin
                                finish_round(ROUND);
                            end else begin
                                tick <= tick + 7'd1;
                            end
                        end
                    end
                end

                2'd2: begin
                    tick      <= 7'd0;
                    laser_hit <= 1'b0;
                    px        <= b_px;
                    py        <= b_py;
                    if (restart_p) begin
                        boss_rst_pulse <= 1'b1;
                    end
                end

                default: begin
                    tick      <= 7'd0;
                    laser_hit <= 1'b0;
                end
            endcase
        end
    end
endmodule

`default_nettype wire
