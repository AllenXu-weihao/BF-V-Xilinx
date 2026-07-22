`timescale 1ns / 1ps
`include "bf_fpga_params.v"

// =============================================================================
// bf_fpga_host_top.v - PnR / board narrow-port top (Xilinx Artix-7)
//
// Register bus wraps bf_fpga_top (~76 I/O vs wide ~401).
// Vivado: Set Top = bf_fpga_host_top
// ASCII comments only (Vivado editor encoding).
//
// Host sequence:
//   1. Write 0x00 (user/ant) + 0x04 (re/im) to load Hq
//   2. Write 0x08=1 start MAC; poll 0x30 until mac_done
//   3. Write 0x0C addr; read 0x34/0x38 for P lo/hi
//   4. Write 0x10..0x24 SLNR operands; 0x28=1; read 0x3C metric
// =============================================================================

module bf_fpga_host_top (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        we,
    input  wire        re,
    input  wire [7:0]  addr,
    input  wire [31:0] wdata,
    output reg  [31:0] rdata
);

    reg        h_we;
    reg [3:0]  h_w_user;
    reg [6:0]  h_w_ant;
    reg signed [7:0] h_w_re;
    reg signed [7:0] h_w_im;
    reg        start_mac;
    reg [10:0] p_raddr;
    reg        start_slnr;
    reg [63:0] slnr_signal;
    reg [63:0] slnr_leakage;
    reg [63:0] slnr_noise_q;

    wire        mac_done, mac_busy;
    wire [63:0] p_rdata;
    wire        slnr_done, slnr_busy, slnr_underflow, slnr_overflow;
    wire [31:0] slnr_metric_q;
    wire signed [31:0] dbg_mac_r, dbg_mac_i;

    bf_fpga_top u_core (
        .clk            (clk),
        .rst_n          (rst_n),
        .h_we           (h_we),
        .h_w_user       (h_w_user),
        .h_w_ant        (h_w_ant),
        .h_w_re         (h_w_re),
        .h_w_im         (h_w_im),
        .start_mac      (start_mac),
        .mac_done       (mac_done),
        .mac_busy       (mac_busy),
        .p_raddr        (p_raddr),
        .p_rdata        (p_rdata),
        .start_slnr     (start_slnr),
        .slnr_signal    (slnr_signal),
        .slnr_leakage   (slnr_leakage),
        .slnr_noise_q   (slnr_noise_q),
        .slnr_done      (slnr_done),
        .slnr_metric_q  (slnr_metric_q),
        .slnr_underflow (slnr_underflow),
        .slnr_overflow  (slnr_overflow),
        .slnr_busy      (slnr_busy),
        .dbg_mac_r      (dbg_mac_r),
        .dbg_mac_i      (dbg_mac_i)
    );

    // Write map:
    //  0x00  [3:0]=user, [14:8]=ant
    //  0x04  [7:0]=re, [15:8]=im + pulse h_we
    //  0x08  bit0 start_mac
    //  0x0C  [10:0] p_raddr
    //  0x10/14  slnr_signal lo/hi
    //  0x18/1C  slnr_leakage lo/hi
    //  0x20/24  slnr_noise_q lo/hi
    //  0x28  bit0 start_slnr
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            h_we          <= 1'b0;
            h_w_user      <= 4'd0;
            h_w_ant       <= 7'd0;
            h_w_re        <= 8'sd0;
            h_w_im        <= 8'sd0;
            start_mac     <= 1'b0;
            p_raddr       <= 11'd0;
            start_slnr    <= 1'b0;
            slnr_signal   <= 64'd0;
            slnr_leakage  <= 64'd0;
            slnr_noise_q  <= 64'd0;
        end else begin
            h_we       <= 1'b0;
            start_mac  <= 1'b0;
            start_slnr <= 1'b0;

            if (we) begin
                case (addr)
                    8'h00: begin
                        h_w_user <= wdata[3:0];
                        h_w_ant  <= wdata[14:8];
                    end
                    8'h04: begin
                        h_w_re <= wdata[7:0];
                        h_w_im <= wdata[15:8];
                        h_we   <= 1'b1;
                    end
                    8'h08: start_mac  <= wdata[0];
                    8'h0C: p_raddr    <= wdata[10:0];
                    8'h10: slnr_signal[31:0]   <= wdata;
                    8'h14: slnr_signal[63:32]  <= wdata;
                    8'h18: slnr_leakage[31:0]  <= wdata;
                    8'h1C: slnr_leakage[63:32] <= wdata;
                    8'h20: slnr_noise_q[31:0]  <= wdata;
                    8'h24: slnr_noise_q[63:32] <= wdata;
                    8'h28: start_slnr <= wdata[0];
                    default: ;
                endcase
            end
        end
    end

    // Read map:
    //  0x30  status [0]mac_done [1]mac_busy [4]slnr_done [5]busy [6]uflow [7]ovf
    //  0x34/38  p_rdata lo/hi
    //  0x3C  slnr_metric_q
    //  0x40/44  dbg_mac_r / dbg_mac_i
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rdata <= 32'd0;
        end else if (re) begin
            case (addr)
                8'h30: rdata <= {
                    24'd0,
                    slnr_overflow, slnr_underflow, slnr_busy, slnr_done,
                    2'b0, mac_busy, mac_done
                };
                8'h34: rdata <= p_rdata[31:0];
                8'h38: rdata <= p_rdata[63:32];
                8'h3C: rdata <= slnr_metric_q;
                8'h40: rdata <= dbg_mac_r;
                8'h44: rdata <= dbg_mac_i;
                default: rdata <= 32'hDEAD_BEEF;
            endcase
        end
    end

endmodule
