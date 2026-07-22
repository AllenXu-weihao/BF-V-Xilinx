# MATLAB ↔ hardware map

| MATLAB (`BF-M2`) | Hardware (`BF-V-Xilinx`) | Status |
|------------------|--------------------------|--------|
| `fpga_adc_quantize` → `Hq` | Host write `h_mem` (0x00+0x04) | Storage on FPGA; quantize usually off-chip |
| `fpga_store_codebook` / `.coe` | `codebook_rom` + XPM/BMG | On FPGA |
| `fpga_hf_power_pipeline` | `mac_pipeline` + `cdot_engine` + `power_mem` | On FPGA |
| `slnr_metric_q` (one cell) | `slnr_divider` | On FPGA |
| `fpga_slnr_swap_select` | — | MATLAB / MCU only |
| `umi_sc_channel` / `bit_1_cb` / `calc_sr` | — | Model / check only |

## Address maps

| Table | Formula |
|-------|---------|
| Channel | `lin = user*Nt + ant` |
| Codebook | `lin = code*Nt + ant` |
| Power | `lin = user*Nc + code` |

## Export

```matlab
cd('C:\Users\15209\Desktop\BF-M2')
BF_FPGA   % writes mem\f_re.coe, f_im.coe, f_re.mem, f_im.mem
```

Copy into `BF-V-Xilinx\mem\` before synth if you regenerated the codebook.
