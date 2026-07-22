`timescale 1ns / 1ps
// =============================================================================
// bf_fpga_top.v - BF core (wide ports) - Xilinx / BF-V-Xilinx
//
// Wires h_mem + codebook_rom + power_mem + MAC + SLNR.
// PnR / board: use bf_fpga_host_top (narrow host bus).
// Codebook init: XPM .mem or BMG .coe from BF-M2/mem/
// Selection FSM stays in MATLAB.
// ASCII comments only (Vivado editor encoding).
// =============================================================================

`include "bf_fpga_params.v"

module bf_fpga_top #(
    parameter integer NT      = `BF_NT,
    parameter integer NC      = `BF_NC,
    parameter integer B       = `BF_B,
    parameter integer K       = `BF_K,
    parameter integer NB_H    = `BF_NB_H,
    parameter integer NB_W    = `BF_NB_W,
    parameter integer NB_SLNR = `BF_NB_SLNR,
    parameter integer W_ACC   = `BF_W_ACC,
    parameter integer W_POWER = `BF_W_POWER,
    parameter integer W_QUOT  = 32,
    parameter         CB_RE_HEX = "f_re.mem",
    parameter         CB_IM_HEX = "f_im.mem"
)(
    input  wire                         clk,
    input  wire                         rst_n,

    // Load quantized channel Hq
    input  wire                         h_we,
    input  wire [$clog2(B)-1:0]         h_w_user,
    input  wire [$clog2(NT)-1:0]        h_w_ant,
    input  wire signed [NB_H-1:0]       h_w_re,
    input  wire signed [NB_H-1:0]       h_w_im,

    // Full-table MAC / power
    input  wire                         start_mac,
    output wire                         mac_done,
    output wire                         mac_busy,

    // Power table read: addr = user*Nc + code
    input  wire [$clog2(B*NC)-1:0]      p_raddr,
    output wire [W_POWER-1:0]           p_rdata,

    // SLNR divide
    input  wire                         start_slnr,
    input  wire [W_POWER-1:0]           slnr_signal,
    input  wire [W_POWER-1:0]           slnr_leakage,
    input  wire [W_POWER-1:0]           slnr_noise_q,
    output wire                         slnr_done,
    output wire [W_QUOT-1:0]            slnr_metric_q,
    output wire                         slnr_underflow,
    output wire                         slnr_overflow,
    output wire                         slnr_busy,

    output wire signed [W_ACC-1:0]      dbg_mac_r,
    output wire signed [W_ACC-1:0]      dbg_mac_i
);

    wire [$clog2(B)-1:0]          mac_h_user;
    wire [$clog2(NT)-1:0]         mac_h_ant;
    wire signed [NB_H-1:0]        mac_h_re;
    wire signed [NB_H-1:0]        mac_h_im;

    wire [$clog2(NT)-1:0]         mac_f_ant;
    wire [$clog2(NC)-1:0]         mac_f_code;
    wire signed [NB_W-1:0]        mac_f_re;
    wire signed [NB_W-1:0]        mac_f_im;

    wire                          power_we;
    wire [$clog2(B*NC)-1:0]       power_waddr;
    wire [W_POWER-1:0]            power_wdata;

    h_mem #(
        .NT      (NT),
        .B       (B),
        .NB_H    (NB_H),
        .INIT_RE (""),
        .INIT_IM ("")
    ) u_h_mem (
        .clk    (clk),
        .rst_n  (rst_n),
        .we     (h_we),
        .w_user (h_w_user),
        .w_ant  (h_w_ant),
        .w_re   (h_w_re),
        .w_im   (h_w_im),
        .r_user (mac_h_user),
        .r_ant  (mac_h_ant),
        .r_re   (mac_h_re),
        .r_im   (mac_h_im)
    );

    codebook_rom #(
        .NT      (NT),
        .NC      (NC),
        .NB_W    (NB_W),
        .INIT_RE (CB_RE_HEX),
        .INIT_IM (CB_IM_HEX)
    ) u_cb_rom (
        .clk       (clk),
        .rst_n     (rst_n),
        .ant_addr  (mac_f_ant),
        .code_addr (mac_f_code),
        .f_re      (mac_f_re),
        .f_im      (mac_f_im)
    );

    mac_pipeline #(
        .NT      (NT),
        .NC      (NC),
        .B       (B),
        .NB_H    (NB_H),
        .NB_W    (NB_W),
        .W_ACC   (W_ACC),
        .W_POWER (W_POWER)
    ) u_mac (
        .clk         (clk),
        .rst_n       (rst_n),
        .start       (start_mac),
        .done        (mac_done),
        .busy        (mac_busy),
        .h_user_addr (mac_h_user),
        .h_ant_addr  (mac_h_ant),
        .h_re_rdata  (mac_h_re),
        .h_im_rdata  (mac_h_im),
        .f_ant_addr  (mac_f_ant),
        .f_code_addr (mac_f_code),
        .f_re_rdata  (mac_f_re),
        .f_im_rdata  (mac_f_im),
        .power_we    (power_we),
        .power_addr  (power_waddr),
        .power_wdata (power_wdata),
        .dbg_mac_r   (dbg_mac_r),
        .dbg_mac_i   (dbg_mac_i)
    );

    power_mem #(
        .B       (B),
        .NC      (NC),
        .W_POWER (W_POWER)
    ) u_power (
        .clk   (clk),
        .rst_n (rst_n),
        .we    (power_we),
        .waddr (power_waddr),
        .wdata (power_wdata),
        .raddr (p_raddr),
        .rdata (p_rdata)
    );

    slnr_divider #(
        .W_SIG        (W_POWER),
        .NB_SLNR      (NB_SLNR),
        .W_QUOT       (W_QUOT),
        .MIN_METRIC   (1),
        .UFLOW_TO_MIN (1)
    ) u_slnr_div (
        .clk        (clk),
        .rst_n      (rst_n),
        .start      (start_slnr),
        .signal_in  (slnr_signal),
        .leakage_in (slnr_leakage),
        .noise_q    (slnr_noise_q),
        .done       (slnr_done),
        .metric_q   (slnr_metric_q),
        .underflow  (slnr_underflow),
        .overflow   (slnr_overflow),
        .busy       (slnr_busy)
    );

endmodule
