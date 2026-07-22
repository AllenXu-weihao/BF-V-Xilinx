`timescale 1ns / 1ps
// =============================================================================
// power_mem.v - power table P (64-bit = two 32-bit SPs) (Xilinx)
//
// Default: XPM SPRAM (USE_XPM). Formal: BMG blk_mem_p_lo / blk_mem_p_hi (USE_BMG).
// Depth=2048 (=B*Nc), Width=32 each, sync read latency 1, no init.
// Address: user*Nc + code
// =============================================================================

`define USE_XPM
// `define USE_BMG

module power_mem #(
    parameter integer B       = 16,
    parameter integer NC      = 128,
    parameter integer W_POWER = 64
)(
    input  wire                         clk,
    input  wire                         rst_n,

    input  wire                         we,
    input  wire [$clog2(B*NC)-1:0]      waddr,
    input  wire [W_POWER-1:0]           wdata,

    input  wire [$clog2(B*NC)-1:0]      raddr,
    output wire [W_POWER-1:0]           rdata
);

    localparam integer DEPTH = B * NC;
    localparam integer AW    = (DEPTH <= 1) ? 1 : $clog2(DEPTH);

    wire [AW-1:0] ad = we ? waddr : raddr;
    wire [31:0] din_lo = wdata[31:0];
    wire [31:0] din_hi = (W_POWER > 32) ? wdata[W_POWER-1:32] : 32'd0;

`ifdef USE_XPM
    wire [31:0] dout_lo, dout_hi;

    xpm_memory_spram #(
        .ADDR_WIDTH_A        (AW),
        .BYTE_WRITE_WIDTH_A  (32),
        .MEMORY_SIZE         (DEPTH * 32),
        .READ_DATA_WIDTH_A   (32),
        .WRITE_DATA_WIDTH_A  (32),
        .READ_LATENCY_A      (1),
        .WRITE_MODE_A        ("read_first"),
        .MEMORY_PRIMITIVE    ("block"),
        .USE_MEM_INIT        (0),
        .MESSAGE_CONTROL     (0)
    ) u_p_lo (
        .clka           (clk),
        .rsta           (~rst_n),
        .ena            (1'b1),
        .regcea         (1'b1),
        .wea            (we),
        .addra          (ad),
        .dina           (din_lo),
        .douta          (dout_lo),
        .injectsbiterra (1'b0),
        .injectdbiterra (1'b0),
        .sbiterra       (),
        .dbiterra       (),
        .sleep          (1'b0)
    );

    xpm_memory_spram #(
        .ADDR_WIDTH_A        (AW),
        .BYTE_WRITE_WIDTH_A  (32),
        .MEMORY_SIZE         (DEPTH * 32),
        .READ_DATA_WIDTH_A   (32),
        .WRITE_DATA_WIDTH_A  (32),
        .READ_LATENCY_A      (1),
        .WRITE_MODE_A        ("read_first"),
        .MEMORY_PRIMITIVE    ("block"),
        .USE_MEM_INIT        (0),
        .MESSAGE_CONTROL     (0)
    ) u_p_hi (
        .clka           (clk),
        .rsta           (~rst_n),
        .ena            (1'b1),
        .regcea         (1'b1),
        .wea            (we),
        .addra          (ad),
        .dina           (din_hi),
        .douta          (dout_hi),
        .injectsbiterra (1'b0),
        .injectdbiterra (1'b0),
        .sbiterra       (),
        .dbiterra       (),
        .sleep          (1'b0)
    );

    assign rdata = {dout_hi, dout_lo};
`elsif USE_BMG
    wire [31:0] dout_lo, dout_hi;
    blk_mem_p_lo u_p_lo (
        .clka  (clk),
        .ena   (1'b1),
        .wea   (we),
        .addra (ad),
        .dina  (din_lo),
        .douta (dout_lo)
    );
    blk_mem_p_hi u_p_hi (
        .clka  (clk),
        .ena   (1'b1),
        .wea   (we),
        .addra (ad),
        .dina  (din_hi),
        .douta (dout_hi)
    );
    assign rdata = {dout_hi, dout_lo};
`endif

endmodule
