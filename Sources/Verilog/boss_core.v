`timescale 1ns / 1ps
`default_nettype none

module boss_core (
    input  wire         clk,
    input  wire         rst,
    input  wire         tick_en,
    input  wire [3:0]   dir_in,
    input  wire         attack_p,
    output reg  [4:0]   px,
    output reg  [3:0]   py,
    output reg  [4:0]   bx,
    output reg  [3:0]   by,
    output reg  [6:0]   boss_hp,
    output reg          boss_defeated,
    output reg          boss_block_active,
    output reg  [2:0]   boss_hit_flash,
    output reg  [4:0]   ex_enemy,
    output reg  [3:0]   ey_enemy,
    output reg          enemy_hit_p
);
    reg [3:0] move_timer;
    reg [3:0] enemy_timer;
    reg [3:0] hurt_cooldown;
    reg [2:0] atk_cooldown;
    reg [2:0] escape_hold;
    reg       escape_axis_y;
    reg       atk_latched;

    localparam [4:0] PUSH_X = 5'd2;
    localparam [3:0] PUSH_Y = 4'd2;

    // Walkable arena floor bounds (1x1 tile entities)
    localparam [4:0] ARENA_X_MIN = 5'd1;
    localparam [4:0] ARENA_X_MAX = 5'd18;
    localparam [3:0] ARENA_Y_MIN = 4'd1;
    localparam [3:0] ARENA_Y_MAX = 4'd11;

    // Boss sprite is 96x64 px (3 tiles wide x 2 tiles tall), so clamp top-left to keep whole sprite inside floor
    localparam [4:0] BOSS_X_MIN  = 5'd1;
    localparam [4:0] BOSS_X_MAX  = 5'd16; // occupies bx..bx+2 -> 16..18
    localparam [3:0] BOSS_Y_MIN  = 4'd1;
    localparam [3:0] BOSS_Y_MAX  = 4'd10; // occupies by..by+1 -> 10..11

    // Low-HP escalation flags (excluding helper heart enemy speed)
    wire       low_hp_mode   = (boss_hp <= 7'd30);
    wire       low_hp_guard  = (boss_hp <= 7'd25);
    wire       critical_hp   = (boss_hp <= 7'd20);
    wire [3:0] move_limit    = critical_hp ? 4'd1 : (low_hp_mode ? 4'd1 : 4'd2);
    wire [2:0] esc_hold_init = low_hp_guard ? 3'd1 : 3'd4;
    wire [2:0] atk_esc_init  = low_hp_guard ? 3'd1 : 3'd3;

    // Center of the 3x2 boss sprite for hit range and flee distance
    wire [4:0] boss_cx = bx + 5'd1;
    wire [3:0] boss_cy = by;

    wire [4:0] dx_boss = (px >= boss_cx) ? (px - boss_cx) : (boss_cx - px);
    wire [3:0] dy_boss = (py >= boss_cy) ? (py - boss_cy) : (boss_cy - py);

    // Keep comfortable hit range even at low HP so finishing hit lands cleanly
    wire [4:0] hit_rad_x = 5'd2;
    wire [3:0] hit_rad_y = 4'd2;
    wire in_hit_range  = (dx_boss <= hit_rad_x) && (dy_boss <= hit_rad_y);

    wire [4:0] cand_px = dir_in[1] ? ((px > ARENA_X_MIN) ? (px - 5'd1) : ARENA_X_MIN) :
                         dir_in[0] ? ((px < ARENA_X_MAX) ? (px + 5'd1) : ARENA_X_MAX) : px;
    wire [3:0] cand_py = dir_in[3] ? ((py > ARENA_Y_MIN) ? (py - 4'd1) : ARENA_Y_MIN) :
                         dir_in[2] ? ((py < ARENA_Y_MAX) ? (py + 4'd1) : ARENA_Y_MAX) : py;

    // Ring center shifted +1 tile right and +1 tile down from boss top-left
    wire [4:0] ring_cx = (bx < ARENA_X_MAX) ? (bx + 5'd1) : ARENA_X_MAX;
    wire [3:0] ring_cy = (by < ARENA_Y_MAX) ? (by + 4'd1) : ARENA_Y_MAX;

    wire [4:0] cand_dx_ring = (cand_px >= ring_cx) ? (cand_px - ring_cx) : (ring_cx - cand_px);
    wire [3:0] cand_dy_ring = (cand_py >= ring_cy) ? (cand_py - ring_cy) : (ring_cy - cand_py);

    wire cand_in_surround_block = boss_block_active &&
                                  (cand_dx_ring <= 5'd1) && (cand_dy_ring <= 4'd1);

    wire [4:0] push_right_x = ((px + PUSH_X) > ARENA_X_MAX) ? ARENA_X_MAX : (px + PUSH_X);
    wire [4:0] push_left_x  = (px < (ARENA_X_MIN + PUSH_X))  ? ARENA_X_MIN : (px - PUSH_X);
    wire [3:0] push_down_y  = ((py + PUSH_Y) > ARENA_Y_MAX) ? ARENA_Y_MAX : (py + PUSH_Y);
    wire [3:0] push_up_y    = (py < (ARENA_Y_MIN + PUSH_Y))  ? ARENA_Y_MIN : (py - PUSH_Y);

    // Helper enemy chase step toward player (px, py)
    wire [4:0] abs_ex_dx = (px >= ex_enemy) ? (px - ex_enemy) : (ex_enemy - px);
    wire [3:0] abs_ey_dy = (py >= ey_enemy) ? (py - ey_enemy) : (ey_enemy - py);

    reg [4:0] next_ex;
    reg [3:0] next_ey;
    always @(*) begin
        next_ex = ex_enemy;
        next_ey = ey_enemy;

        if ({1'b0, abs_ex_dx} >= {2'b00, abs_ey_dy}) begin
            if ((px > ex_enemy) && (ex_enemy < ARENA_X_MAX))
                next_ex = ex_enemy + 5'd1;
            else if ((px < ex_enemy) && (ex_enemy > ARENA_X_MIN))
                next_ex = ex_enemy - 5'd1;
            else if ((py > ey_enemy) && (ey_enemy < ARENA_Y_MAX))
                next_ey = ey_enemy + 4'd1;
            else if ((py < ey_enemy) && (ey_enemy > ARENA_Y_MIN))
                next_ey = ey_enemy - 4'd1;
        end else begin
            if ((py > ey_enemy) && (ey_enemy < ARENA_Y_MAX))
                next_ey = ey_enemy + 4'd1;
            else if ((py < ey_enemy) && (ey_enemy > ARENA_Y_MIN))
                next_ey = ey_enemy - 4'd1;
            else if ((px > ex_enemy) && (ex_enemy < ARENA_X_MAX))
                next_ex = ex_enemy + 5'd1;
            else if ((px < ex_enemy) && (ex_enemy > ARENA_X_MIN))
                next_ex = ex_enemy - 5'd1;
        end
    end

    // Flee away from player within BOSS_X_MIN..BOSS_X_MAX and BOSS_Y_MIN..BOSS_Y_MAX
    wire [4:0] flee_step_x = ((px > boss_cx) && (bx > BOSS_X_MIN)) ? (bx - 5'd1) :
                             ((px < boss_cx) && (bx < BOSS_X_MAX)) ? (bx + 5'd1) : bx;
    wire [3:0] flee_step_y = ((py > boss_cy) && (by > BOSS_Y_MIN)) ? (by - 4'd1) :
                             ((py < boss_cy) && (by < BOSS_Y_MAX)) ? (by + 4'd1) : by;

    wire [4:0] esc_step_x = (bx <= ((BOSS_X_MIN + BOSS_X_MAX) >> 1)) ? (bx + 5'd1) : (bx - 5'd1);
    wire [3:0] esc_step_y = (by <= ((BOSS_Y_MIN + BOSS_Y_MAX) >> 1)) ? (by + 4'd1) : (by - 4'd1);

    wire can_flee_x = (flee_step_x != bx);
    wire can_flee_y = (flee_step_y != by);
    wire at_corner  = ((bx == BOSS_X_MIN) || (bx == BOSS_X_MAX)) &&
                      ((by == BOSS_Y_MIN) || (by == BOSS_Y_MAX));

    reg [4:0] next_bx;
    reg [3:0] next_by;
    always @(*) begin
        next_bx = bx;
        next_by = by;

        if (escape_hold != 3'd0) begin
            if (!escape_axis_y && (esc_step_x != bx))
                next_bx = esc_step_x;
            else if (escape_axis_y && (esc_step_y != by))
                next_by = esc_step_y;
            else if (esc_step_x != bx)
                next_bx = esc_step_x;
            else if (esc_step_y != by)
                next_by = esc_step_y;
        end else if (can_flee_x || can_flee_y) begin
            if ({1'b0, dx_boss} <= {2'b00, dy_boss}) begin
                if (can_flee_x)
                    next_bx = flee_step_x;
                else if (can_flee_y)
                    next_by = flee_step_y;
            end else begin
                if (can_flee_y)
                    next_by = flee_step_y;
                else if (can_flee_x)
                    next_bx = flee_step_x;
            end
        end else begin
            if (esc_step_x != bx)
                next_bx = esc_step_x;
            else if (esc_step_y != by)
                next_by = esc_step_y;
        end
    end

    reg [4:0] next_px;
    reg [3:0] next_py;
    reg       block_consumed;

    always @(*) begin
        next_px        = cand_px;
        next_py        = cand_py;
        block_consumed = 1'b0;

        if (cand_in_surround_block) begin
            next_px        = px;
            next_py        = py;
            block_consumed = 1'b1;
        end
    end

    wire attack_active = attack_p || atk_latched;

    always @(posedge clk) begin
        enemy_hit_p <= 1'b0;

        if (rst) begin
            px                <= 5'd10;
            py                <= 4'd10;
            bx                <= 5'd9;
            by                <= 4'd3;
            boss_hp           <= 7'd67;
            boss_defeated     <= 1'b0;
            boss_block_active <= 1'b0;
            boss_hit_flash    <= 3'd0;
            ex_enemy          <= 5'd6;
            ey_enemy          <= 4'd7;
            move_timer        <= 4'd0;
            enemy_timer       <= 4'd0;
            hurt_cooldown     <= 4'd0;
            atk_cooldown      <= 3'd0;
            escape_hold       <= 3'd0;
            escape_axis_y     <= 1'b0;
            atk_latched       <= 1'b0;
        end else if (boss_defeated) begin
            boss_hp           <= 7'd0;
            boss_block_active <= 1'b0;
            atk_latched       <= 1'b0;
        end else begin
            if (attack_p && !tick_en) begin
                atk_latched <= 1'b1;
            end

            if (tick_en) begin
                atk_latched <= 1'b0;

                if (hurt_cooldown != 4'd0) begin
                    hurt_cooldown <= hurt_cooldown - 4'd1;
                end
                if (atk_cooldown != 3'd0) begin
                    atk_cooldown <= atk_cooldown - 3'd1;
                end
                if (boss_hit_flash != 3'd0) begin
                    boss_hit_flash <= boss_hit_flash - 3'd1;
                end

                px <= next_px;
                py <= next_py;
                if (block_consumed) begin
                    boss_block_active <= 1'b0;
                end

                // Boss flees within 3x2-safe bounds
                if (move_timer >= move_limit) begin
                    move_timer <= 4'd0;
                    bx         <= next_bx;
                    by         <= next_by;

                    if (escape_hold != 3'd0) begin
                        escape_hold <= escape_hold - 3'd1;
                    end else if (at_corner || (!can_flee_x && !can_flee_y)) begin
                        escape_hold   <= esc_hold_init;
                        escape_axis_y <= ~escape_axis_y;
                    end
                end else begin
                    move_timer <= move_timer + 4'd1;
                end

                // Helper enemy follows player at standard cadence
                enemy_timer <= enemy_timer + 4'd1;
                if (enemy_timer >= 4'd1) begin
                    enemy_timer <= 4'd0;
                    ex_enemy    <= next_ex;
                    ey_enemy    <= next_ey;
                end

                // Player attack: -10 HP normally, or finishes boss immediately when HP <= 10
                if (attack_active && in_hit_range && (atk_cooldown == 3'd0)) begin
                    boss_hit_flash <= 3'd4;
                    atk_cooldown   <= 3'd1;
                    escape_hold    <= atk_esc_init;

                    if (boss_hp > 7'd10) begin
                        boss_hp           <= boss_hp - 7'd10;
                        boss_block_active <= 1'b1;
                    end else begin
                        boss_hp           <= 7'd0;
                        boss_defeated     <= 1'b1;
                        boss_block_active <= 1'b0;
                    end

                    if (px >= boss_cx)
                        px <= push_right_x;
                    else
                        px <= push_left_x;

                    if (py >= boss_cy)
                        py <= push_down_y;
                    else
                        py <= push_up_y;
                end

                // Helper enemy contact check (-1 player life)
                if ((next_px == ex_enemy) && (next_py == ey_enemy) && (hurt_cooldown == 4'd0)) begin
                    enemy_hit_p   <= 1'b1;
                    hurt_cooldown <= 4'd3;
                end
            end
        end
    end
endmodule

`default_nettype wire
