# Host register map (`bf_fpga_host_top`)

Ports: `clk`, `rst_n`, `we`, `re`, `addr[7:0]`, `wdata[31:0]`, `rdata[31:0]`.

## Writes

| Addr | Meaning |
|------|---------|
| `0x00` | `[3:0]=h_w_user`, `[14:8]=h_w_ant` |
| `0x04` | `[7:0]=h_w_re`, `[15:8]=h_w_im` + pulse `h_we` |
| `0x08` | bit0 → `start_mac` pulse |
| `0x0C` | `[10:0]=p_raddr` (`user*Nc+code`) |
| `0x10` / `0x14` | `slnr_signal` lo / hi |
| `0x18` / `0x1C` | `slnr_leakage` lo / hi |
| `0x20` / `0x24` | `slnr_noise_q` lo / hi |
| `0x28` | bit0 → `start_slnr` pulse |

## Reads

| Addr | Meaning |
|------|---------|
| `0x30` | status: `[0]mac_done [1]mac_busy [4]slnr_done [5]slnr_busy [6]uflow [7]ovf` |
| `0x34` / `0x38` | `p_rdata` lo / hi |
| `0x3C` | `slnr_metric_q` |
| `0x40` / `0x44` | `dbg_mac_r` / `dbg_mac_i` |

## Software sequence

1. Loop: write `0x00` then `0x04` until all `Hq` loaded.
2. Write `0x08=1`; poll `0x30` until `mac_done`.
3. Write `0x0C`; read `0x34`/`0x38`.
4. Fill SLNR operands; write `0x28=1`; read `0x3C`.
