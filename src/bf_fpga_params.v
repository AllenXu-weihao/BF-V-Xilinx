`ifndef BF_FPGA_PARAMS_VH
`define BF_FPGA_PARAMS_VH
// =============================================================================
// bf_fpga_params.v - shared macros (match BF-M2 BF_FPGA.m defaults)
// Included by bf_fpga_top / bf_fpga_host_top. Target: Xilinx Artix-7.
// ASCII comments only (Vivado editor encoding).
// =============================================================================

// ---- System size ----
`define BF_NT        128          // Tx antennas Nt
`define BF_NC        128          // Codebook size Nc
`define BF_B         16           // Users B
`define BF_K         8            // Selected streams K (FSM reserved)

// ---- Fixed-point widths ----
`define BF_NB_H      8            // Channel quant Nb_h
`define BF_NB_W      2            // Codebook width Nb_w
`define BF_NB_SLNR   16           // SLNR Q fractional bits

// ---- Selection (MATLAB only for now) ----
`define BF_ALPHA2Q   41943        // round(0.8^2 * 2^16)
`define BF_SWAP_PASS 1

// ---- Accumulator / power ----
`define BF_W_ACC     32           // macR/macI
`define BF_W_POWER   64           // |B|^2

// ---- SLNR underflow ----
`define BF_SLNR_MIN_METRIC 1
`define BF_SLNR_UFLOW_SAT  1

`endif
