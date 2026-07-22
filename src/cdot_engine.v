`timescale 1ns / 1ps
// =============================================================================
// cdot_engine.v - complex dot-product / MAC engine
//
// One (user,code): stream over antennas; time-shared by mac_pipeline.
// MATLAB inner loop:
//   accR += hr*fr - hi*fi
//   accI += hr*fi + hi*fr
// ASCII comments only (Vivado editor encoding).
// =============================================================================

module cdot_engine #(
    parameter integer NB_H  = 8,   // channel I/Q width
    parameter integer NB_W  = 2,   // codebook I/Q width
    parameter integer NT    = 128, // antennas = accumulate count
    parameter integer W_ACC = 32   // signed accumulator width
)(
    input  wire                     clk,
    input  wire                     rst_n,

    input  wire                     start,         // start one (user,code)
    input  wire                     sample_valid,  // hr/hi/fr/fi valid this cycle

    input  wire signed [NB_H-1:0]   hr,
    input  wire signed [NB_H-1:0]   hi,
    input  wire signed [NB_W-1:0]   fr,
    input  wire signed [NB_W-1:0]   fi,

    output reg                      done,          // pulse when NT taps done
    output reg  signed [W_ACC-1:0]  mac_r,
    output reg  signed [W_ACC-1:0]  mac_i,
    output wire                     busy
);

    localparam integer W_PROD    = NB_H + NB_W;
    localparam integer W_PARTIAL = NB_H + NB_W + 1;
    localparam integer W_CNT     = (NT <= 1) ? 1 : $clog2(NT + 1);

    reg                     active;
    reg  [W_CNT-1:0]        tap_cnt;
    reg  signed [W_ACC-1:0] acc_r;
    reg  signed [W_ACC-1:0] acc_i;

    wire signed [W_PROD-1:0] p_rr = $signed(hr) * $signed(fr);
    wire signed [W_PROD-1:0] p_ii = $signed(hi) * $signed(fi);
    wire signed [W_PROD-1:0] p_ri = $signed(hr) * $signed(fi);
    wire signed [W_PROD-1:0] p_ir = $signed(hi) * $signed(fr);

    wire signed [W_PARTIAL-1:0] s_rr = {p_rr[W_PROD-1], p_rr};
    wire signed [W_PARTIAL-1:0] s_ii = {p_ii[W_PROD-1], p_ii};
    wire signed [W_PARTIAL-1:0] s_ri = {p_ri[W_PROD-1], p_ri};
    wire signed [W_PARTIAL-1:0] s_ir = {p_ir[W_PROD-1], p_ir};

    wire signed [W_PARTIAL-1:0] partial_r = s_rr - s_ii;
    wire signed [W_PARTIAL-1:0] partial_i = s_ri + s_ir;

    wire signed [W_ACC-1:0] d_r =
        {{(W_ACC-W_PARTIAL){partial_r[W_PARTIAL-1]}}, partial_r};
    wire signed [W_ACC-1:0] d_i =
        {{(W_ACC-W_PARTIAL){partial_i[W_PARTIAL-1]}}, partial_i};

    assign busy = active;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            active  <= 1'b0;
            tap_cnt <= {W_CNT{1'b0}};
            acc_r   <= {W_ACC{1'b0}};
            acc_i   <= {W_ACC{1'b0}};
            mac_r   <= {W_ACC{1'b0}};
            mac_i   <= {W_ACC{1'b0}};
            done    <= 1'b0;
        end else begin
            done <= 1'b0;

            if (start) begin
                active  <= 1'b1;
                tap_cnt <= {W_CNT{1'b0}};
                acc_r   <= {W_ACC{1'b0}};
                acc_i   <= {W_ACC{1'b0}};
            end else if (active && sample_valid) begin
                if (tap_cnt == NT - 1) begin
                    mac_r   <= acc_r + d_r;
                    mac_i   <= acc_i + d_i;
                    done    <= 1'b1;
                    active  <= 1'b0;
                    acc_r   <= {W_ACC{1'b0}};
                    acc_i   <= {W_ACC{1'b0}};
                    tap_cnt <= {W_CNT{1'b0}};
                end else begin
                    acc_r   <= acc_r + d_r;
                    acc_i   <= acc_i + d_i;
                    tap_cnt <= tap_cnt + 1'b1;
                end
            end
        end
    end

endmodule
