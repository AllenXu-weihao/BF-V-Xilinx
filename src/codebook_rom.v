`timescale 1ns / 1ps
// =============================================================================
// codebook_rom.v - quantized codebook Fq ROM (Xilinx)
//
// Default: XPM SPROM + f_re.mem / f_im.mem (USE_XPM).
// Formal: Block Memory Generator ROM + f_re.coe / f_im.coe (USE_BMG).
// Depth=16384 (=Nt*Nc), Width=2, sync read latency 1.
// Address: lin = code_addr*NT + ant_addr
// =============================================================================

`define USE_XPM
// `define USE_BMG

module codebook_rom #(
    parameter integer NT   = 128,
    parameter integer NC   = 128,
    parameter integer NB_W = 2,
    parameter         INIT_RE = "f_re.mem",
    parameter         INIT_IM = "f_im.mem"
)(
    input  wire                     clk,
    input  wire                     rst_n,
    input  wire [$clog2(NT)-1:0]    ant_addr,
    input  wire [$clog2(NC)-1:0]    code_addr,
    output wire signed [NB_W-1:0]   f_re,
    output wire signed [NB_W-1:0]   f_im
);

    localparam integer DEPTH = NT * NC;
    localparam integer AW    = (DEPTH <= 1) ? 1 : $clog2(DEPTH);

    wire [AW-1:0] lin = code_addr * NT + ant_addr;

`ifdef USE_XPM
    wire [NB_W-1:0] dout_re, dout_im;

    xpm_memory_sprom #(
        .ADDR_WIDTH_A        (AW),
        .MEMORY_SIZE         (DEPTH * NB_W),
        .READ_DATA_WIDTH_A   (NB_W),
        .READ_LATENCY_A      (1),
        .MEMORY_PRIMITIVE    ("block"),
        .MEMORY_INIT_FILE    (INIT_RE),
        .MEMORY_INIT_PARAM   ("0"),
        .USE_MEM_INIT        (1),
        .MESSAGE_CONTROL     (0)
    ) u_rom_re (
        .clka           (clk),
        .rsta           (~rst_n),
        .ena            (1'b1),
        .regcea         (1'b1),
        .addra          (lin),
        .douta          (dout_re),
        .injectsbiterra (1'b0),
        .injectdbiterra (1'b0),
        .sbiterra       (),
        .dbiterra       (),
        .sleep          (1'b0)
    );

    xpm_memory_sprom #(
        .ADDR_WIDTH_A        (AW),
        .MEMORY_SIZE         (DEPTH * NB_W),
        .READ_DATA_WIDTH_A   (NB_W),
        .READ_LATENCY_A      (1),
        .MEMORY_PRIMITIVE    ("block"),
        .MEMORY_INIT_FILE    (INIT_IM),
        .MEMORY_INIT_PARAM   ("0"),
        .USE_MEM_INIT        (1),
        .MESSAGE_CONTROL     (0)
    ) u_rom_im (
        .clka           (clk),
        .rsta           (~rst_n),
        .ena            (1'b1),
        .regcea         (1'b1),
        .addra          (lin),
        .douta          (dout_im),
        .injectsbiterra (1'b0),
        .injectdbiterra (1'b0),
        .sbiterra       (),
        .dbiterra       (),
        .sleep          (1'b0)
    );

    assign f_re = dout_re;
    assign f_im = dout_im;
`elsif USE_BMG
    wire [NB_W-1:0] dout_re, dout_im;
    blk_mem_f_re u_rom_re (
        .clka  (clk),
        .ena   (1'b1),
        .addra (lin),
        .douta (dout_re)
    );
    blk_mem_f_im u_rom_im (
        .clka  (clk),
        .ena   (1'b1),
        .addra (lin),
        .douta (dout_im)
    );
    assign f_re = dout_re;
    assign f_im = dout_im;
`endif

endmodule
