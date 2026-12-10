`timescale 1ns / 1ps
`default_nettype none

module bgm_player #(
    parameter integer CLK_HZ = 100_000_000
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       enable,
    input  wire [1:0] track_sel, // 0: Intro/Dialog, 1: Puzzle, 2: Boss Battle, 3: Outro
    output wire       audio_pwm,
    output wire       audio_sd
);
    assign audio_sd = enable;

    // =========================================================================
    // 1. Sequencer Tempo & Timing Dividers
    // =========================================================================
    localparam integer STEP_DIV_INTRO  = CLK_HZ / 7;   // ~7 steps/sec (warm VN pace)
    localparam integer STEP_DIV_PUZZLE = CLK_HZ / 8;   // ~8 steps/sec (clockwork groove)
    localparam integer STEP_DIV_BOSS   = CLK_HZ / 14;  // ~14 steps/sec (fast boss battle)
    localparam integer STEP_DIV_OUTRO  = CLK_HZ / 6;   // ~6 steps/sec (cinematic music-box)

    localparam integer ARP_DIV         = CLK_HZ / 60;  // 60 Hz chiptune chord arpeggiator
    localparam integer ENV_DIV         = CLK_HZ / 90;  // ~11 ms envelope decay tick
    localparam integer VIB_DIV         = CLK_HZ / 12;  // ~6 Hz pitch vibrato toggle
    localparam integer NOISE_DIV       = CLK_HZ / 16000; // 16 kHz retro drum LFSR clock

    reg [26:0] step_cnt;
    reg [5:0]  step_idx;
    reg [1:0]  prev_track;
    reg        step_start;

    wire [26:0] step_limit = (track_sel == 2'd2) ? STEP_DIV_BOSS[26:0]   :
                             (track_sel == 2'd1) ? STEP_DIV_PUZZLE[26:0] :
                             (track_sel == 2'd3) ? STEP_DIV_OUTRO[26:0]  :
                                                   STEP_DIV_INTRO[26:0];

    always @(posedge clk) begin
        if (rst) begin
            step_cnt   <= 27'd0;
            step_idx   <= 6'd0;
            prev_track <= 2'd0;
            step_start <= 1'b1;
        end else if (track_sel != prev_track) begin
            prev_track <= track_sel;
            step_cnt   <= 27'd0;
            step_idx   <= 6'd0;
            step_start <= 1'b1;
        end else if (step_cnt >= (step_limit - 27'd1)) begin
            step_cnt   <= 27'd0;
            step_idx   <= step_idx + 6'd1;
            step_start <= 1'b1;
        end else begin
            step_cnt   <= step_cnt + 27'd1;
            step_start <= 1'b0;
        end
    end

    // Fast 3-note arpeggio slot (0 -> 1 -> 2 -> 0)
    reg [21:0] arp_cnt;
    reg [1:0]  arp_slot;
    always @(posedge clk) begin
        if (rst) begin
            arp_cnt  <= 22'd0;
            arp_slot <= 2'd0;
        end else if (arp_cnt >= (ARP_DIV[21:0] - 22'd1)) begin
            arp_cnt  <= 22'd0;
            arp_slot <= (arp_slot == 2'd2) ? 2'd0 : (arp_slot + 2'd1);
        end else begin
            arp_cnt  <= arp_cnt + 22'd1;
        end
    end

    // Envelope decay tick (~90 Hz) and subtle vibrato LFO
    reg [20:0] env_cnt;
    reg        env_tick;
    reg [23:0] vib_cnt;
    reg        vib_state;
    always @(posedge clk) begin
        if (rst) begin
            env_cnt   <= 21'd0;
            env_tick  <= 1'b0;
            vib_cnt   <= 24'd0;
            vib_state <= 1'b0;
        end else begin
            if (env_cnt >= (ENV_DIV[20:0] - 21'd1)) begin
                env_cnt  <= 21'd0;
                env_tick <= 1'b1;
            end else begin
                env_cnt  <= env_cnt + 21'd1;
                env_tick <= 1'b0;
            end

            if (vib_cnt >= (VIB_DIV[23:0] - 24'd1)) begin
                vib_cnt   <= 24'd0;
                vib_state <= ~vib_state;
            end else begin
                vib_cnt   <= vib_cnt + 24'd1;
            end
        end
    end

    // =========================================================================
    // 2. Note Pitch Table (28-bit phase increment: round(f_Hz * 2^28 / 100e6))
    // =========================================================================
    localparam [5:0]
        N_REST = 6'd0,
        N_C2   = 6'd1,  N_D2  = 6'd2,  N_EB2 = 6'd3,  N_E2  = 6'd4,  N_F2  = 6'd5,
        N_G2   = 6'd6,  N_AB2 = 6'd7,  N_A2  = 6'd8,  N_BB2 = 6'd9,  N_B2  = 6'd10,
        N_C3   = 6'd11, N_D3  = 6'd12, N_EB3 = 6'd13, N_E3  = 6'd14, N_F3  = 6'd15,
        N_G3   = 6'd16, N_AB3 = 6'd17, N_A3  = 6'd18, N_BB3 = 6'd19, N_B3  = 6'd20,
        N_C4   = 6'd21, N_D4  = 6'd22, N_EB4 = 6'd23, N_E4  = 6'd24, N_F4  = 6'd25,
        N_G4   = 6'd26, N_AB4 = 6'd27, N_A4  = 6'd28, N_BB4 = 6'd29, N_B4  = 6'd30,
        N_C5   = 6'd31, N_D5  = 6'd32, N_EB5 = 6'd33, N_E5  = 6'd34, N_F5  = 6'd35,
        N_G5   = 6'd36, N_AB5 = 6'd37, N_A5  = 6'd38;

    function [15:0] note_inc(input [5:0] n);
        begin
            case (n)
                N_C2 : note_inc = 16'd176;
                N_D2 : note_inc = 16'd197;
                N_EB2: note_inc = 16'd209;
                N_E2 : note_inc = 16'd221;
                N_F2 : note_inc = 16'd234;
                N_G2 : note_inc = 16'd263;
                N_AB2: note_inc = 16'd279;
                N_A2 : note_inc = 16'd295;
                N_BB2: note_inc = 16'd313;
                N_B2 : note_inc = 16'd331;

                N_C3 : note_inc = 16'd351;
                N_D3 : note_inc = 16'd394;
                N_EB3: note_inc = 16'd418;
                N_E3 : note_inc = 16'd442;
                N_F3 : note_inc = 16'd469;
                N_G3 : note_inc = 16'd526;
                N_AB3: note_inc = 16'd557;
                N_A3 : note_inc = 16'd591;
                N_BB3: note_inc = 16'd626;
                N_B3 : note_inc = 16'd663;

                N_C4 : note_inc = 16'd702;
                N_D4 : note_inc = 16'd788;
                N_EB4: note_inc = 16'd835;
                N_E4 : note_inc = 16'd885;
                N_F4 : note_inc = 16'd937;
                N_G4 : note_inc = 16'd1052;
                N_AB4: note_inc = 16'd1115;
                N_A4 : note_inc = 16'd1181;
                N_BB4: note_inc = 16'd1251;
                N_B4 : note_inc = 16'd1326;

                N_C5 : note_inc = 16'd1405;
                N_D5 : note_inc = 16'd1577;
                N_EB5: note_inc = 16'd1670;
                N_E5 : note_inc = 16'd1769;
                N_F5 : note_inc = 16'd1875;
                N_G5 : note_inc = 16'd2104;
                N_AB5: note_inc = 16'd2230;
                N_A5 : note_inc = 16'd2362;
                default: note_inc = 16'd0;
            endcase
        end
    endfunction

    // =========================================================================
    // 3. 64-Step (4-Bar) Multi-Channel Score Selection
    // =========================================================================
    wire [1:0] bar = step_idx[5:4];
    wire [3:0] st  = step_idx[3:0];

    reg [5:0] lead_note;
    reg       lead_hold;   // 1 = sustain smoothly into next step, 0 = plucked
    reg [5:0] arp_n0, arp_n1, arp_n2;
    reg [5:0] bass_note;
    reg       trig_kick;
    reg       trig_snare;
    reg       trig_hat;

    always @* begin
        lead_note  = N_REST;
        lead_hold  = 1'b0;
        arp_n0     = N_REST;
        arp_n1     = N_REST;
        arp_n2     = N_REST;
        bass_note  = N_REST;
        trig_kick  = 1'b0;
        trig_snare = 1'b0;
        trig_hat   = 1'b0;

        case (track_sel)
            // =================================================================
            // TRACK 0: INTRO & ROMANCE DIALOG (Upbeat JRPG / VN Chiptune)
            // Progression: Cmaj -> Amin -> Fmaj -> G7
            // =================================================================
            2'd0: begin
                trig_kick = (st == 4'd0) || (st == 4'd8);
                trig_hat  = (st[1:0] == 2'd2);

                case (bar)
                    2'd0: begin // C Major
                        arp_n0 = N_C4; arp_n1 = N_E4; arp_n2 = N_G4;
                        bass_note = (st < 4'd4)  ? N_C3 :
                                    (st < 4'd8)  ? N_G2 :
                                    (st < 4'd12) ? N_C3 : N_E3;
                        case (st)
                            4'd0 : begin lead_note = N_E5; lead_hold = 1'b1; end
                            4'd1 : begin lead_note = N_E5; lead_hold = 1'b0; end
                            4'd2 : begin lead_note = N_G5; lead_hold = 1'b0; end
                            4'd3 : begin lead_note = N_E5; lead_hold = 1'b0; end
                            4'd4 : begin lead_note = N_C5; lead_hold = 1'b1; end
                            4'd5 : begin lead_note = N_C5; lead_hold = 1'b0; end
                            4'd6 : begin lead_note = N_D5; lead_hold = 1'b0; end
                            4'd7 : begin lead_note = N_E5; lead_hold = 1'b0; end
                            4'd8 : begin lead_note = N_G5; lead_hold = 1'b1; end
                            4'd9 : begin lead_note = N_G5; lead_hold = 1'b0; end
                            4'd10: begin lead_note = N_E5; lead_hold = 1'b0; end
                            4'd11: begin lead_note = N_C5; lead_hold = 1'b0; end
                            4'd12: begin lead_note = N_D5; lead_hold = 1'b1; end
                            4'd13: begin lead_note = N_D5; lead_hold = 1'b0; end
                            4'd14: begin lead_note = N_E5; lead_hold = 1'b0; end
                            default: lead_note = N_REST;
                        endcase
                    end
                    2'd1: begin // A Minor
                        arp_n0 = N_A3; arp_n1 = N_C4; arp_n2 = N_E4;
                        bass_note = (st < 4'd4)  ? N_A2 :
                                    (st < 4'd8)  ? N_E3 :
                                    (st < 4'd12) ? N_A2 : N_G2;
                        case (st)
                            4'd0 : begin lead_note = N_C5; lead_hold = 1'b1; end
                            4'd1 : begin lead_note = N_C5; lead_hold = 1'b0; end
                            4'd2 : begin lead_note = N_E5; lead_hold = 1'b0; end
                            4'd3 : begin lead_note = N_A5; lead_hold = 1'b0; end
                            4'd4 : begin lead_note = N_G5; lead_hold = 1'b1; end
                            4'd5 : begin lead_note = N_G5; lead_hold = 1'b0; end
                            4'd6 : begin lead_note = N_E5; lead_hold = 1'b0; end
                            4'd7 : begin lead_note = N_C5; lead_hold = 1'b0; end
                            4'd8 : begin lead_note = N_D5; lead_hold = 1'b0; end
                            4'd9 : begin lead_note = N_E5; lead_hold = 1'b0; end
                            4'd10: begin lead_note = N_C5; lead_hold = 1'b1; end
                            4'd11: begin lead_note = N_C5; lead_hold = 1'b0; end
                            4'd12: begin lead_note = N_A4; lead_hold = 1'b1; end
                            4'd13: begin lead_note = N_A4; lead_hold = 1'b0; end
                            default: lead_note = N_REST;
                        endcase
                    end
                    2'd2: begin // F Major
                        arp_n0 = N_F3; arp_n1 = N_A3; arp_n2 = N_C4;
                        bass_note = (st < 4'd4)  ? N_F2 :
                                    (st < 4'd8)  ? N_C3 :
                                    (st < 4'd12) ? N_F2 : N_A2;
                        case (st)
                            4'd0 : begin lead_note = N_A4; lead_hold = 1'b0; end
                            4'd1 : begin lead_note = N_C5; lead_hold = 1'b0; end
                            4'd2 : begin lead_note = N_F5; lead_hold = 1'b1; end
                            4'd3 : begin lead_note = N_F5; lead_hold = 1'b0; end
                            4'd4 : begin lead_note = N_E5; lead_hold = 1'b0; end
                            4'd6 : begin lead_note = N_C5; lead_hold = 1'b0; end
                            4'd8 : begin lead_note = N_D5; lead_hold = 1'b0; end
                            4'd9 : begin lead_note = N_F5; lead_hold = 1'b0; end
                            4'd10: begin lead_note = N_E5; lead_hold = 1'b0; end
                            4'd12: begin lead_note = N_C5; lead_hold = 1'b1; end
                            4'd13: begin lead_note = N_C5; lead_hold = 1'b0; end
                            4'd14: begin lead_note = N_A4; lead_hold = 1'b0; end
                            default: lead_note = N_REST;
                        endcase
                    end
                    default: begin // G7 Dominant turnaround
                        arp_n0 = N_G3; arp_n1 = N_B3; arp_n2 = N_D4;
                        bass_note = (st < 4'd4)  ? N_G2 :
                                    (st < 4'd8)  ? N_D3 :
                                    (st < 4'd12) ? N_B2 : N_G2;
                        case (st)
                            4'd0 : begin lead_note = N_B4; lead_hold = 1'b0; end
                            4'd1 : begin lead_note = N_D5; lead_hold = 1'b0; end
                            4'd2 : begin lead_note = N_G5; lead_hold = 1'b1; end
                            4'd3 : begin lead_note = N_G5; lead_hold = 1'b0; end
                            4'd4 : begin lead_note = N_F5; lead_hold = 1'b0; end
                            4'd6 : begin lead_note = N_D5; lead_hold = 1'b0; end
                            4'd8 : begin lead_note = N_E5; lead_hold = 1'b0; end
                            4'd10: begin lead_note = N_D5; lead_hold = 1'b0; end
                            4'd12: begin lead_note = N_B4; lead_hold = 1'b0; end
                            4'd13: begin lead_note = N_C5; lead_hold = 1'b0; end
                            4'd14: begin lead_note = N_D5; lead_hold = 1'b1; end
                            default: lead_note = N_REST;
                        endcase
                    end
                endcase
            end

            // =================================================================
            // TRACK 1: PUZZLE TIME-LOOP (Mysterious Clockwork Retro Groove)
            // Progression: Am -> Fmaj7 -> Dm7 -> E7
            // =================================================================
            2'd1: begin
                trig_kick  = (st == 4'd0) || (st == 4'd10);
                trig_snare = (st == 4'd4) || (st == 4'd12);
                trig_hat   = (st[0] == 1'b1); // steady clock-tick offbeats

                case (bar)
                    2'd0: begin // Am
                        arp_n0 = N_A3; arp_n1 = N_C4; arp_n2 = N_E4;
                        case (st)
                            4'd0, 4'd1 : bass_note = N_A2;
                            4'd3       : bass_note = N_E3;
                            4'd6, 4'd7 : bass_note = N_A3;
                            4'd8, 4'd9 : bass_note = N_A2;
                            4'd12,4'd13: bass_note = N_E2;
                            4'd15      : bass_note = N_G2;
                            default    : bass_note = N_REST;
                        endcase
                        case (st)
                            4'd0 : lead_note = N_E5;
                            4'd2 : lead_note = N_C5;
                            4'd3 : lead_note = N_A4;
                            4'd6 : begin lead_note = N_B4; lead_hold = 1'b1; end
                            4'd7 : lead_note = N_C5;
                            4'd8 : lead_note = N_E5;
                            4'd11: lead_note = N_G5;
                            4'd12: begin lead_note = N_E5; lead_hold = 1'b1; end
                            4'd13: lead_note = N_E5;
                            default: lead_note = N_REST;
                        endcase
                    end
                    2'd1: begin // Fmaj7
                        arp_n0 = N_F3; arp_n1 = N_A3; arp_n2 = N_E4;
                        case (st)
                            4'd0, 4'd1 : bass_note = N_F2;
                            4'd3       : bass_note = N_C3;
                            4'd6, 4'd7 : bass_note = N_F3;
                            4'd8, 4'd9 : bass_note = N_F2;
                            4'd12,4'd13: bass_note = N_C3;
                            4'd15      : bass_note = N_E3;
                            default    : bass_note = N_REST;
                        endcase
                        case (st)
                            4'd0 : lead_note = N_C5;
                            4'd2 : lead_note = N_A4;
                            4'd3 : lead_note = N_F4;
                            4'd6 : lead_note = N_A4;
                            4'd8 : begin lead_note = N_C5; lead_hold = 1'b1; end
                            4'd9 : lead_note = N_D5;
                            4'd11: lead_note = N_E5;
                            4'd12: lead_note = N_C5;
                            4'd14: lead_note = N_A4;
                            default: lead_note = N_REST;
                        endcase
                    end
                    2'd2: begin // Dm7
                        arp_n0 = N_D4; arp_n1 = N_F4; arp_n2 = N_A4;
                        case (st)
                            4'd0, 4'd1 : bass_note = N_D3;
                            4'd3       : bass_note = N_A2;
                            4'd6, 4'd7 : bass_note = N_D3;
                            4'd8, 4'd9 : bass_note = N_F2;
                            4'd12,4'd13: bass_note = N_A2;
                            default    : bass_note = N_REST;
                        endcase
                        case (st)
                            4'd0 : lead_note = N_F5;
                            4'd2 : lead_note = N_D5;
                            4'd4 : lead_note = N_A4;
                            4'd6 : lead_note = N_C5;
                            4'd8 : begin lead_note = N_D5; lead_hold = 1'b1; end
                            4'd9 : lead_note = N_D5;
                            4'd10: lead_note = N_E5;
                            4'd12: lead_note = N_F5;
                            4'd14: lead_note = N_D5;
                            default: lead_note = N_REST;
                        endcase
                    end
                    default: begin // E7
                        arp_n0 = N_E4; arp_n1 = N_AB4; arp_n2 = N_B4;
                        case (st)
                            4'd0, 4'd1 : bass_note = N_E2;
                            4'd3       : bass_note = N_B2;
                            4'd6, 4'd7 : bass_note = N_E3;
                            4'd8, 4'd9 : bass_note = N_E2;
                            4'd12      : bass_note = N_AB2;
                            4'd14      : bass_note = N_B2;
                            default    : bass_note = N_REST;
                        endcase
                        case (st)
                            4'd0 : begin lead_note = N_E5; lead_hold = 1'b1; end
                            4'd1 : lead_note = N_E5;
                            4'd3 : lead_note = N_D5;
                            4'd4 : lead_note = N_B4;
                            4'd6 : lead_note = N_AB4;
                            4'd8 : lead_note = N_B4;
                            4'd10: lead_note = N_D5;
                            4'd12: lead_note = N_E5;
                            4'd14: lead_note = N_B4;
                            default: lead_note = N_REST;
                        endcase
                    end
                endcase
            end

            // =================================================================
            // TRACK 2: BOSS BATTLE (High-Energy 8-Bit Mega Man / Undertale Style)
            // Progression: Cm -> Ab -> Fm -> G7
            // =================================================================
            2'd2: begin
                trig_kick  = (st == 4'd0) || (st == 4'd6) || (st == 4'd8) || (st == 4'd14);
                trig_snare = (st == 4'd4) || (st == 4'd12);
                trig_hat   = (st[0] == 1'b1);

                case (bar)
                    2'd0: begin // C Minor gallop
                        arp_n0 = N_C4; arp_n1 = N_EB4; arp_n2 = N_G4;
                        bass_note = st[0] ? N_C3 : N_C2;
                        case (st)
                            4'd0 : begin lead_note = N_C5; lead_hold = 1'b1; end
                            4'd1 : lead_note = N_C5;
                            4'd2 : lead_note = N_EB5;
                            4'd3 : lead_note = N_D5;
                            4'd4 : lead_note = N_C5;
                            4'd5 : lead_note = N_G4;
                            4'd6 : lead_note = N_AB4;
                            4'd7 : lead_note = N_G4;
                            4'd8 : lead_note = N_C5;
                            4'd9 : lead_note = N_D5;
                            4'd10: begin lead_note = N_EB5; lead_hold = 1'b1; end
                            4'd11: lead_note = N_EB5;
                            4'd12: lead_note = N_D5;
                            4'd13: lead_note = N_C5;
                            4'd14: lead_note = N_B4;
                            default: lead_note = N_G4;
                        endcase
                    end
                    2'd1: begin // Ab Major
                        arp_n0 = N_AB3; arp_n1 = N_C4; arp_n2 = N_EB4;
                        bass_note = st[0] ? N_AB3 : N_AB2;
                        case (st)
                            4'd0 : begin lead_note = N_AB4; lead_hold = 1'b1; end
                            4'd1 : lead_note = N_AB4;
                            4'd2 : lead_note = N_C5;
                            4'd3 : lead_note = N_EB5;
                            4'd4 : begin lead_note = N_G5; lead_hold = 1'b1; end
                            4'd5 : lead_note = N_G5;
                            4'd6 : lead_note = N_F5;
                            4'd7 : lead_note = N_EB5;
                            4'd8 : lead_note = N_C5;
                            4'd10: lead_note = N_EB5;
                            4'd12: lead_note = N_D5;
                            4'd13: lead_note = N_C5;
                            4'd14: lead_note = N_BB4;
                            default: lead_note = N_AB4;
                        endcase
                    end
                    2'd2: begin // F Minor climax
                        arp_n0 = N_F3; arp_n1 = N_AB3; arp_n2 = N_C4;
                        bass_note = st[0] ? N_F3 : N_F2;
                        case (st)
                            4'd0 : lead_note = N_F5;
                            4'd1 : lead_note = N_C5;
                            4'd2 : lead_note = N_F5;
                            4'd3 : lead_note = N_G5;
                            4'd4 : begin lead_note = N_AB5; lead_hold = 1'b1; end
                            4'd5 : lead_note = N_AB5;
                            4'd6 : lead_note = N_G5;
                            4'd7 : lead_note = N_F5;
                            4'd8 : lead_note = N_EB5;
                            4'd9 : lead_note = N_F5;
                            4'd10: lead_note = N_G5;
                            4'd11: lead_note = N_F5;
                            4'd12: lead_note = N_EB5;
                            4'd13: lead_note = N_D5;
                            4'd14: lead_note = N_C5;
                            default: lead_note = N_D5;
                        endcase
                    end
                    default: begin // G7 Dominant Fury
                        arp_n0 = N_G3; arp_n1 = N_B3; arp_n2 = N_D4;
                        bass_note = (st < 4'd8)  ? (st[0] ? N_G3 : N_G2) :
                                    (st < 4'd12) ? N_A2 : N_B2;
                        case (st)
                            4'd0 : begin lead_note = N_D5; lead_hold = 1'b1; end
                            4'd1 : lead_note = N_D5;
                            4'd2 : lead_note = N_B4;
                            4'd3 : lead_note = N_G4;
                            4'd4 : lead_note = N_B4;
                            4'd5 : lead_note = N_D5;
                            4'd6 : lead_note = N_F5;
                            4'd7 : lead_note = N_D5;
                            4'd8 : lead_note = N_G5;
                            4'd9 : lead_note = N_F5;
                            4'd10: lead_note = N_EB5;
                            4'd11: lead_note = N_D5;
                            4'd12: lead_note = N_B4;
                            4'd13: lead_note = N_G4;
                            4'd14: lead_note = N_B4;
                            default: lead_note = N_D5;
                        endcase
                    end
                endcase
            end

            // =================================================================
            // TRACK 3: OUTRO / BETRAYAL (Bittersweet Music-Box Harmonic Minor)
            // Progression: Am -> Fmaj -> Dm -> E7
            // =================================================================
            default: begin
                case (bar)
                    2'd0: begin // Am
                        arp_n0 = N_A3; arp_n1 = N_C4; arp_n2 = N_E4;
                        bass_note = (st < 4'd8) ? N_A2 : N_E2;
                        case (st)
                            4'd0 : begin lead_note = N_E5; lead_hold = 1'b1; end
                            4'd1 : lead_note = N_E5;
                            4'd4 : begin lead_note = N_C5; lead_hold = 1'b1; end
                            4'd5 : lead_note = N_C5;
                            4'd8 : begin lead_note = N_B4; lead_hold = 1'b1; end
                            4'd9 : lead_note = N_B4;
                            4'd12: begin lead_note = N_A4; lead_hold = 1'b1; end
                            4'd13: lead_note = N_A4;
                            default: lead_note = N_REST;
                        endcase
                    end
                    2'd1: begin // Fmaj7
                        arp_n0 = N_F3; arp_n1 = N_A3; arp_n2 = N_C4;
                        bass_note = (st < 4'd8) ? N_F2 : N_C3;
                        case (st)
                            4'd0 : begin lead_note = N_F5; lead_hold = 1'b1; end
                            4'd1 : lead_note = N_F5;
                            4'd4 : begin lead_note = N_E5; lead_hold = 1'b1; end
                            4'd5 : lead_note = N_E5;
                            4'd8 : begin lead_note = N_C5; lead_hold = 1'b1; end
                            4'd9 : lead_note = N_C5;
                            4'd12: lead_note = N_A4;
                            default: lead_note = N_REST;
                        endcase
                    end
                    2'd2: begin // Dm
                        arp_n0 = N_D4; arp_n1 = N_F4; arp_n2 = N_A4;
                        bass_note = (st < 4'd8) ? N_D3 : N_A2;
                        case (st)
                            4'd0 : begin lead_note = N_D5; lead_hold = 1'b1; end
                            4'd1 : lead_note = N_D5;
                            4'd4 : lead_note = N_F5;
                            4'd6 : lead_note = N_E5;
                            4'd8 : begin lead_note = N_D5; lead_hold = 1'b1; end
                            4'd9 : lead_note = N_D5;
                            4'd12: lead_note = N_C5;
                            4'd14: lead_note = N_B4;
                            default: lead_note = N_REST;
                        endcase
                    end
                    default: begin // E7
                        arp_n0 = N_E4; arp_n1 = N_AB4; arp_n2 = N_B4;
                        bass_note = (st < 4'd8) ? N_E2 : N_B2;
                        case (st)
                            4'd0 : begin lead_note = N_B4; lead_hold = 1'b1; end
                            4'd1 : lead_note = N_B4;
                            4'd4 : begin lead_note = N_AB4; lead_hold = 1'b1; end
                            4'd5 : lead_note = N_AB4;
                            4'd8 : lead_note = N_B4;
                            4'd10: lead_note = N_D5;
                            4'd12: begin lead_note = N_C5; lead_hold = 1'b1; end
                            4'd14: lead_note = N_B4;
                            default: lead_note = N_REST;
                        endcase
                    end
                endcase
            end
        endcase
    end

    // =========================================================================
    // 4. Voice Oscillators & Envelopes
    // =========================================================================
    wire [5:0]  arp_cur_note = (arp_slot == 2'd0) ? arp_n0 :
                               (arp_slot == 2'd1) ? arp_n1 : arp_n2;

    wire [15:0] lead_base_inc = note_inc(lead_note);
    wire [15:0] lead_vib_inc  = (vib_state && (step_cnt > (step_limit >> 2))) ?
                                (lead_base_inc + {7'd0, lead_base_inc[15:7]}) : lead_base_inc;
    wire [15:0] arp_inc       = note_inc(arp_cur_note);
    wire [15:0] bass_inc      = note_inc(bass_note);

    reg [27:0] ph_lead, ph_arp, ph_bass;
    reg [3:0]  lead_env, arp_env;
    reg [5:0]  prev_lead_note;

    always @(posedge clk) begin
        if (rst) begin
            ph_lead        <= 28'd0;
            ph_arp         <= 28'd0;
            ph_bass        <= 28'd0;
            lead_env       <= 4'd0;
            arp_env        <= 4'd0;
            prev_lead_note <= N_REST;
        end else begin
            ph_lead <= (lead_base_inc == 16'd0) ? 28'd0 : (ph_lead + {12'd0, lead_vib_inc});
            ph_arp  <= (arp_inc       == 16'd0) ? 28'd0 : (ph_arp  + {12'd0, arp_inc});
            ph_bass <= (bass_inc      == 16'd0) ? 28'd0 : (ph_bass + {12'd0, bass_inc});

            if (step_start) begin
                prev_lead_note <= lead_note;
                if (lead_note == N_REST) begin
                    lead_env <= 4'd0;
                end else if ((lead_note != prev_lead_note) || !lead_hold) begin
                    lead_env <= 4'd15;
                end else if (lead_env < 4'd10) begin
                    lead_env <= 4'd10;
                end
                arp_env <= (arp_n0 == N_REST) ? 4'd0 : 4'd10;
            end else if (env_tick) begin
                if (lead_note == N_REST) begin
                    if (lead_env > 4'd0) lead_env <= lead_env - 4'd1;
                end else if (lead_hold) begin
                    if (lead_env > 4'd8) lead_env <= lead_env - 4'd1;
                end else begin
                    if (lead_env > 4'd2) lead_env <= lead_env - 4'd1;
                end

                if (arp_env > 4'd4) begin
                    arp_env <= arp_env - 4'd1;
                end
            end
        end
    end

    // Lead timbre: 50% hollow square for Puzzle, 12.5% bell for Outro, 25% NES pulse for Intro/Boss
    wire lead_wave = (track_sel == 2'd1) ? ph_lead[27] :
                     (track_sel == 2'd3) ? (ph_lead[27:25] == 3'b000) :
                                           (ph_lead[27:26] == 2'b00);
    wire arp_wave  = (ph_arp[27:26] == 2'b00);

    // 4-bit NES Triangle Bass (0..15, resting at midpoint 8 to avoid pops)
    wire [3:0] bass_tri = (bass_inc == 16'd0) ? 4'd8 :
                          (ph_bass[27] ? ~ph_bass[26:23] : ph_bass[26:23]);

    // =========================================================================
    // 5. Retro Percussion Synthesizer (Pitch-Sweep Kick + LFSR Snare/Hi-Hat)
    // =========================================================================
    reg [15:0] noise_lfsr;
    reg [13:0] noise_div_cnt;
    reg [27:0] ph_kick;
    reg [15:0] kick_inc;
    reg [3:0]  kick_env;
    reg [3:0]  noise_env;
    reg        noise_is_hat;

    always @(posedge clk) begin
        if (rst) begin
            noise_lfsr    <= 16'hBEEF;
            noise_div_cnt <= 14'd0;
            ph_kick       <= 28'd0;
            kick_inc      <= 16'd0;
            kick_env      <= 4'd0;
            noise_env     <= 4'd0;
            noise_is_hat  <= 1'b0;
        end else begin
            // Clock LFSR at ~16 kHz (or ~32 kHz for crisp hi-hat)
            if (noise_div_cnt >= (noise_is_hat ? (NOISE_DIV[13:0] >> 1) : NOISE_DIV[13:0])) begin
                noise_div_cnt <= 14'd0;
                noise_lfsr    <= {noise_lfsr[14:0], noise_lfsr[15] ^ noise_lfsr[14] ^ noise_lfsr[12] ^ noise_lfsr[3]};
            end else begin
                noise_div_cnt <= noise_div_cnt + 14'd1;
            end

            ph_kick <= (kick_env == 4'd0) ? 28'd0 : (ph_kick + {12'd0, kick_inc});

            if (step_start) begin
                if (trig_kick) begin
                    kick_env <= 4'd15;
                    kick_inc <= 16'd480; // ~179 Hz punch attack sweeping down
                end
                if (trig_snare) begin
                    noise_env    <= 4'd14;
                    noise_is_hat <= 1'b0;
                end else if (trig_hat) begin
                    noise_env    <= 4'd7;
                    noise_is_hat <= 1'b1;
                end
            end else if (env_tick) begin
                if (kick_env != 4'd0) begin
                    kick_env <= (kick_env > 4'd3) ? (kick_env - 4'd3) : 4'd0;
                    if (kick_inc > 16'd130)
                        kick_inc <= kick_inc - 16'd75;
                end
                if (noise_env != 4'd0) begin
                    if (noise_is_hat)
                        noise_env <= (noise_env > 4'd4) ? (noise_env - 4'd4) : 4'd0;
                    else
                        noise_env <= (noise_env > 4'd2) ? (noise_env - 4'd2) : 4'd0;
                end
            end
        end
    end

    // =========================================================================
    // 6. 4-Channel Digital Mixer & 97.6 kHz Ultrasonic 10-Bit PWM DAC
    // =========================================================================
    // Max sum: Lead (15*20 = 300) + Arp (10*14 = 140) + Bass (15*16 = 240)
    //        + Kick (15*11 = 165) + Snare (14*10 = 140) = 985 <= 1023 (zero clipping)
    wire [9:0] ch_lead  = lead_wave        ? ({6'd0, lead_env}  * 10'd20) : 10'd0;
    wire [9:0] ch_arp   = arp_wave         ? ({6'd0, arp_env}   * 10'd14) : 10'd0;
    wire [9:0] ch_bass  = {2'd0, bass_tri, 4'b0000}; // 0..240
    wire [9:0] ch_kick  = ph_kick[27]      ? ({6'd0, kick_env}  * 10'd11) : 10'd0;
    wire [9:0] ch_noise = noise_lfsr[0]    ? ({6'd0, noise_env} * 10'd10) : 10'd0;

    wire [9:0] mix_sample = ch_lead + ch_arp + ch_bass + ch_kick + ch_noise;

    reg [9:0] pwm_cnt;
    reg [9:0] pwm_thresh;
    always @(posedge clk) begin
        if (rst) begin
            pwm_cnt    <= 10'd0;
            pwm_thresh <= 10'd0;
        end else begin
            pwm_cnt <= pwm_cnt + 10'd1;
            if (pwm_cnt == 10'd0) begin
                pwm_thresh <= mix_sample;
            end
        end
    end

    assign audio_pwm = enable && (pwm_cnt < pwm_thresh);
endmodule

`default_nettype wire
