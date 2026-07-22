`timescale 1ns / 1ps
// =============================================================================
// h_mem.v - quantized channel Hq storage (Xilinx)
//
// Default: XPM single-port BRAM (USE_XPM). Formal path: Block Memory Generator
// (USE_BMG) - generate blk_mem_h_re / blk_mem_h_im then switch define.
// Depth=2048 (=B*Nt), Width=8, sync read latency 1, no init file.
// Address: lin = user*NT + ant
// =============================================================================

`define USE_XPM
// `define USE_BMG

module h_mem #(
    parameter integer NT   = 128,
    parameter integer B    = 16,
    parameter integer NB_H = 8,
    parameter         INIT_RE = "",
    parameter         INIT_IM = ""
)(
    input  wire                     clk,
    input  wire                     rst_n,

    input  wire                     we,
    input  wire [$clog2(B)-1:0]     w_user,
    input  wire [$clog2(NT)-1:0]    w_ant,
    input  wire signed [NB_H-1:0]   w_re,
    input  wire signed [NB_H-1:0]   w_im,

    input  wire [$clog2(B)-1:0]     r_user,
    input  wire [$clog2(NT)-1:0]    r_ant,
    output wire signed [NB_H-1:0]   r_re,
    output wire signed [NB_H-1:0]   r_im
);

    localparam integer DEPTH = B * NT;
    localparam integer AW    = $clog2(DEPTH);

    wire [AW-1:0] w_lin = w_user * NT + w_ant;
    wire [AW-1:0] r_lin = r_user * NT + r_ant;
    wire [AW-1:0] ad    = we ? w_lin : r_lin;

`ifdef USE_XPM
    wire [NB_H-1:0] dout_re, dout_im;

    xpm_memory_spram #(
        .ADDR_WIDTH_A        (AW),
        .BYTE_WRITE_WIDTH_A  (NB_H),
        .MEMORY_SIZE         (DEPTH * NB_H),
        .READ_DATA_WIDTH_A   (NB_H),
        .WRITE_DATA_WIDTH_A  (NB_H),
        .READ_LATENCY_A      (1),
        .WRITE_MODE_A        ("read_first"),
        .MEMORY_PRIMITIVE    ("block"),
        .USE_MEM_INIT        (0),
        .MESSAGE_CONTROL     (0)
    ) u_h_re (
        .clka           (clk),
        .rsta           (~rst_n),
        .ena            (1'b1),
        .regcea         (1'b1),
        .wea            (we),
        .addra          (ad),
        .dina           (w_re),
        .douta          (dout_re),
        .injectsbiterra (1'b0),
        .injectdbiterra (1'b0),
        .sbiterra       (),
        .dbiterra       (),
        .sleep          (1'b0)
    );

    xpm_memory_spram #(
        .ADDR_WIDTH_A        (AW),
        .BYTE_WRITE_WIDTH_A  (NB_H),
        .MEMORY_SIZE         (DEPTH * NB_H),
        .READ_DATA_WIDTH_A   (NB_H),
        .WRITE_DATA_WIDTH_A  (NB_H),
        .READ_LATENCY_A      (1),
        .WRITE_MODE_A        ("read_first"),
        .MEMORY_PRIMITIVE    ("block"),
        .USE_MEM_INIT        (0),
        .MESSAGE_CONTROL     (0)
    ) u_h_im (
        .clka           (clk),
        .rsta           (~rst_n),
        .ena            (1'b1),
        .regcea         (1'b1),
        .wea            (we),
        .addra          (ad),
        .dina           (w_im),
        .douta          (dout_im),
        .injectsbiterra (1'b0),
        .injectdbiterra (1'b0),
        .sbiterra       (),
        .dbiterra       (),
        .sleep          (1'b0)
    );

    assign r_re = dout_re;
    assign r_im = dout_im;
`elsif USE_BMG
    // After Vivado BMG: Single Port RAM, 2048x8, Registered output
    wire [NB_H-1:0] dout_re, dout_im;
    blk_mem_h_re u_h_re (
        .clka  (clk),
        .ena   (1'b1),
        .wea   (we),
        .addra (ad),
        .dina  (w_re),
        .douta (dout_re)
    );
    blk_mem_h_im u_h_im (
        .clka  (clk),
        .ena   (1'b1),
        .wea   (we),
        .addra (ad),
        .dina  (w_im),
        .douta (dout_im)
    );
    assign r_re = dout_re;
    assign r_im = dout_im;
`endif

endmodule
