`timescale 1ns / 1ps
// =============================================================================
// slnr_divider.v - fixed-point SLNR divider
//
// metricQ = floor( signal * 2^NB_SLNR / max(leakage+noiseQ, 1) )
// Restoring division, W_NUM = W_SIG+NB_SLNR steps. MATLAB: slnr_metric_q
// ASCII comments only (Vivado editor encoding).
// =============================================================================

module slnr_divider #(
    parameter integer W_SIG        = 64,
    parameter integer NB_SLNR      = 16,
    parameter integer W_QUOT       = 32,
    parameter integer MIN_METRIC   = 1,
    parameter integer UFLOW_TO_MIN = 1
)(
    input  wire                 clk,
    input  wire                 rst_n,

    input  wire                 start,
    input  wire [W_SIG-1:0]     signal_in,
    input  wire [W_SIG-1:0]     leakage_in,
    input  wire [W_SIG-1:0]     noise_q,

    output reg                  done,
    output reg  [W_QUOT-1:0]    metric_q,
    output reg                  underflow,
    output reg                  overflow,
    output wire                 busy
);

    localparam integer W_NUM = W_SIG + NB_SLNR;
    localparam integer W_CNT = (W_NUM <= 1) ? 1 : $clog2(W_NUM + 1);

    localparam [1:0] S_IDLE = 2'd0;
    localparam [1:0] S_RUN  = 2'd1;
    localparam [1:0] S_DONE = 2'd2;

    reg [1:0]        state;
    reg [W_CNT-1:0]  bit_i;

    reg [W_NUM-1:0]  numer;
    reg [W_NUM-1:0]  denom;
    reg [W_NUM-1:0]  rem_r;
    reg [W_NUM-1:0]  quot_r;
    reg              sig_nz;

    wire [W_SIG:0]   den_sum = {1'b0, leakage_in} + {1'b0, noise_q};
    wire [W_SIG-1:0] den_sat =
        (den_sum == {(W_SIG+1){1'b0}}) ? {{(W_SIG-1){1'b0}}, 1'b1} :
        (den_sum[W_SIG]                 ? {W_SIG{1'b1}} :
                                          den_sum[W_SIG-1:0]);

    wire [W_NUM:0] trial = {rem_r, numer[W_NUM-1]};
    wire           ge    = (trial >= {1'b0, denom});

    wire quot_is_zero = (quot_r == {W_NUM{1'b0}});

    wire quot_overflow;
    generate
        if (W_NUM > W_QUOT) begin : g_ovf_chk
            assign quot_overflow = |quot_r[W_NUM-1:W_QUOT];
        end else begin : g_ovf_none
            assign quot_overflow = 1'b0;
        end
    endgenerate

    wire quot_underflow = sig_nz && quot_is_zero;

    wire [W_QUOT-1:0] quot_low;
    generate
        if (W_NUM >= W_QUOT) begin : g_trunc
            assign quot_low = quot_r[W_QUOT-1:0];
        end else begin : g_pad
            assign quot_low = {{(W_QUOT-W_NUM){1'b0}}, quot_r};
        end
    endgenerate

    localparam [W_QUOT-1:0] QUOT_MAX = {W_QUOT{1'b1}};
    wire [W_QUOT-1:0]       quot_min = MIN_METRIC;

    wire [W_QUOT-1:0] metric_sat =
        quot_overflow                           ? QUOT_MAX :
        (quot_underflow && (UFLOW_TO_MIN != 0)) ? quot_min :
                                                  quot_low;

    assign busy = (state == S_RUN);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= S_IDLE;
            done      <= 1'b0;
            metric_q  <= {W_QUOT{1'b0}};
            underflow <= 1'b0;
            overflow  <= 1'b0;
            bit_i     <= {W_CNT{1'b0}};
            numer     <= {W_NUM{1'b0}};
            denom     <= {W_NUM{1'b0}};
            rem_r     <= {W_NUM{1'b0}};
            quot_r    <= {W_NUM{1'b0}};
            sig_nz    <= 1'b0;
        end else begin
            done <= 1'b0;

            case (state)
                S_IDLE: begin
                    if (start) begin
                        numer     <= {signal_in, {NB_SLNR{1'b0}}};
                        denom     <= {{NB_SLNR{1'b0}}, den_sat};
                        rem_r     <= {W_NUM{1'b0}};
                        quot_r    <= {W_NUM{1'b0}};
                        bit_i     <= {W_CNT{1'b0}};
                        sig_nz    <= (signal_in != {W_SIG{1'b0}});
                        underflow <= 1'b0;
                        overflow  <= 1'b0;
                        state     <= S_RUN;
                    end
                end

                S_RUN: begin
                    numer <= {numer[W_NUM-2:0], 1'b0};
                    if (ge) begin
                        rem_r  <= trial[W_NUM-1:0] - denom;
                        quot_r <= {quot_r[W_NUM-2:0], 1'b1};
                    end else begin
                        rem_r  <= trial[W_NUM-1:0];
                        quot_r <= {quot_r[W_NUM-2:0], 1'b0};
                    end

                    if (bit_i == W_NUM - 1)
                        state <= S_DONE;
                    else
                        bit_i <= bit_i + 1'b1;
                end

                S_DONE: begin
                    metric_q  <= metric_sat;
                    underflow <= quot_underflow;
                    overflow  <= quot_overflow;
                    done      <= 1'b1;
                    state     <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
