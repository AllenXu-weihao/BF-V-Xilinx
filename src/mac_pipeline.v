`timescale 1ns / 1ps
// =============================================================================
// mac_pipeline.v - full-table MAC + power estimator
//
// Sweep all B x Nc (user,code); one cdot_engine time-shared.
// MATLAB: fpga_hf_power_pipeline
// Sync BRAM/ROM read: S_LAT waits 1 cycle. Approx ~B*Nc*(2*NT+4) cycles.
// ASCII comments only (Vivado editor encoding).
// =============================================================================

module mac_pipeline #(
    parameter integer NT      = 128,
    parameter integer NC      = 128,
    parameter integer B       = 16,
    parameter integer NB_H    = 8,
    parameter integer NB_W    = 2,
    parameter integer W_ACC   = 32,
    parameter integer W_POWER = 64
)(
    input  wire                         clk,
    input  wire                         rst_n,

    input  wire                         start,
    output reg                          done,
    output wire                         busy,

    output reg  [$clog2(B)-1:0]         h_user_addr,
    output reg  [$clog2(NT)-1:0]        h_ant_addr,
    input  wire signed [NB_H-1:0]       h_re_rdata,
    input  wire signed [NB_H-1:0]       h_im_rdata,

    output reg  [$clog2(NT)-1:0]        f_ant_addr,
    output reg  [$clog2(NC)-1:0]        f_code_addr,
    input  wire signed [NB_W-1:0]       f_re_rdata,
    input  wire signed [NB_W-1:0]       f_im_rdata,

    output reg                          power_we,
    output reg  [$clog2(B*NC)-1:0]      power_addr,
    output reg  [W_POWER-1:0]           power_wdata,

    output reg  signed [W_ACC-1:0]      dbg_mac_r,
    output reg  signed [W_ACC-1:0]      dbg_mac_i
);

    localparam integer W_USER = (B  <= 1) ? 1 : $clog2(B);
    localparam integer W_CODE = (NC <= 1) ? 1 : $clog2(NC);
    localparam integer W_ANT  = (NT <= 1) ? 1 : $clog2(NT);
    localparam integer W_PADDR= (B*NC <= 1) ? 1 : $clog2(B*NC);

    localparam [2:0] S_IDLE    = 3'd0;
    localparam [2:0] S_START_D = 3'd1;
    localparam [2:0] S_LAT     = 3'd2;
    localparam [2:0] S_FEED    = 3'd3;
    localparam [2:0] S_WAIT    = 3'd4;
    localparam [2:0] S_WRITE   = 3'd5;
    localparam [2:0] S_NEXT    = 3'd6;
    localparam [2:0] S_DONE    = 3'd7;

    reg [2:0] state;
    reg [W_USER-1:0] user_i;
    reg [W_CODE-1:0] code_i;
    reg [W_ANT-1:0]  ant_i;

    reg                      cdot_start;
    reg                      sample_valid;
    wire                     cdot_done;
    wire                     cdot_busy;
    wire signed [W_ACC-1:0]  cdot_mac_r;
    wire signed [W_ACC-1:0]  cdot_mac_i;

    wire signed [W_ACC:0]      mac_r_ext = {cdot_mac_r[W_ACC-1], cdot_mac_r};
    wire signed [W_ACC:0]      mac_i_ext = {cdot_mac_i[W_ACC-1], cdot_mac_i};
    wire signed [2*W_ACC+1:0]  r2 = mac_r_ext * mac_r_ext;
    wire signed [2*W_ACC+1:0]  i2 = mac_i_ext * mac_i_ext;
    wire        [2*W_ACC+2:0]  power_full = {1'b0, r2} + {1'b0, i2};
    wire        [W_POWER-1:0]  power_trunc = power_full[W_POWER-1:0];

    assign busy = (state != S_IDLE) && (state != S_DONE);

    cdot_engine #(
        .NB_H  (NB_H),
        .NB_W  (NB_W),
        .NT    (NT),
        .W_ACC (W_ACC)
    ) u_cdot (
        .clk          (clk),
        .rst_n        (rst_n),
        .start        (cdot_start),
        .sample_valid (sample_valid),
        .hr           (h_re_rdata),
        .hi           (h_im_rdata),
        .fr           (f_re_rdata),
        .fi           (f_im_rdata),
        .done         (cdot_done),
        .mac_r        (cdot_mac_r),
        .mac_i        (cdot_mac_i),
        .busy         (cdot_busy)
    );

    always @(*) begin
        h_user_addr = user_i[W_USER-1:0];
        h_ant_addr  = ant_i[W_ANT-1:0];
        f_ant_addr  = ant_i[W_ANT-1:0];
        f_code_addr = code_i[W_CODE-1:0];
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= S_IDLE;
            done         <= 1'b0;
            user_i       <= {W_USER{1'b0}};
            code_i       <= {W_CODE{1'b0}};
            ant_i        <= {W_ANT{1'b0}};
            cdot_start   <= 1'b0;
            sample_valid <= 1'b0;
            power_we     <= 1'b0;
            power_addr   <= {W_PADDR{1'b0}};
            power_wdata  <= {W_POWER{1'b0}};
            dbg_mac_r    <= {W_ACC{1'b0}};
            dbg_mac_i    <= {W_ACC{1'b0}};
        end else begin
            cdot_start   <= 1'b0;
            sample_valid <= 1'b0;
            power_we     <= 1'b0;
            done         <= 1'b0;

            case (state)
                S_IDLE: begin
                    if (start) begin
                        user_i <= {W_USER{1'b0}};
                        code_i <= {W_CODE{1'b0}};
                        ant_i  <= {W_ANT{1'b0}};
                        state  <= S_START_D;
                    end
                end

                S_START_D: begin
                    cdot_start <= 1'b1;
                    ant_i      <= {W_ANT{1'b0}};
                    state      <= S_LAT;
                end

                // Sync BRAM/ROM: 1-cycle read latency
                S_LAT: begin
                    state <= S_FEED;
                end

                S_FEED: begin
                    sample_valid <= 1'b1;
                    if (ant_i == NT - 1) begin
                        state <= S_WAIT;
                    end else begin
                        ant_i <= ant_i + 1'b1;
                        state <= S_LAT;
                    end
                end

                S_WAIT: begin
                    if (cdot_done) begin
                        dbg_mac_r <= cdot_mac_r;
                        dbg_mac_i <= cdot_mac_i;
                        state     <= S_WRITE;
                    end
                end

                S_WRITE: begin
                    power_we    <= 1'b1;
                    power_addr  <= user_i * NC + code_i;
                    power_wdata <= power_trunc;
                    state       <= S_NEXT;
                end

                S_NEXT: begin
                    if (code_i == NC - 1) begin
                        code_i <= {W_CODE{1'b0}};
                        if (user_i == B - 1) begin
                            state <= S_DONE;
                        end else begin
                            user_i <= user_i + 1'b1;
                            state  <= S_START_D;
                        end
                    end else begin
                        code_i <= code_i + 1'b1;
                        state  <= S_START_D;
                    end
                end

                S_DONE: begin
                    done  <= 1'b1;
                    state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
