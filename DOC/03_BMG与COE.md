# Block Memory Generator 与 .coe / .mem

> **先读这个结论**：本工程默认 **`USE_XPM`，当前阶段不必在 Vivado 里调用 IP。**  
> 完整上手说明（含高云对照、弹窗怎么点）：[06_高云用户Vivado上手.md](06_高云用户Vivado上手.md)

---

## 高云 IP ↔ Vivado 存储两条路

| | 高云（你已做过） | Vivado 默认（现在） | Vivado 正式 IP（以后） |
|--|------------------|---------------------|------------------------|
| 怎么建存储 | IP Core Generator | 代码里 `xpm_memory_*` | IP Catalog → **BMG** |
| 要不要点图形 IP | 要 | **不要** | 要 |
| 码本初始化 | `.mi` | `.mem` | `.coe` |
| 宏开关 | — | `` `define USE_XPM `` | `` `define USE_BMG `` |

```
USE_XPM  → 现在就能综合，初始化用 .mem（推荐新手）
USE_BMG  → 图形化 IP + .coe（像高云调 IP，以后再做）
```

---

## 默认路径（无 GUI）：XPM

包装文件里已定义 `USE_XPM`，例化：

| 包装 | XPM | Depth × Width | 初始化 |
|------|-----|---------------|--------|
| `h_mem` | `xpm_memory_spram` ×2 | 2048 × 8 | 无（运行时写） |
| `codebook_rom` | `xpm_memory_sprom` ×2 | 16384 × 2 | `f_re.mem` / `f_im.mem` |
| `power_mem` | `xpm_memory_spram` ×2 | 2048 × 32 | 无 |

工程 TCL 会设 `XPM_LIBRARIES {XPM_MEMORY}`，并把 `mem\*.mem` 加入工程。

MATLAB 导出（跑 `BF_FPGA_xilinx`）：

```
C:\Users\15209\Desktop\BF-M2\mem\f_*.mem  →  D:\BF-V-Xilinx\mem\
```

换过 `.mem` 后：Sources 里 Refresh，必要时 **Reset Runs** 再综合。

---

## 正式路径：Block Memory Generator（可选）

等 XPM 综合/实现跑通、并熟悉 Vivado 后再做。

1. Vivado：**IP Catalog** → **Block Memory Generator**
2. 建立以下 6 个 IP（名称须与包装一致）：

| IP 名 | 类型 | Depth | Width | 初始化 |
|-------|------|-------|-------|--------|
| `blk_mem_h_re` | Single Port RAM | 2048 | 8 | 无 |
| `blk_mem_h_im` | Single Port RAM | 2048 | 8 | 无 |
| `blk_mem_f_re` | Single Port ROM | 16384 | 2 | `f_re.coe` |
| `blk_mem_f_im` | Single Port ROM | 16384 | 2 | `f_im.coe` |
| `blk_mem_p_lo` | Single Port RAM | 2048 | 32 | 无 |
| `blk_mem_p_hi` | Single Port RAM | 2048 | 32 | 无 |

3. 常用选项：**Primitive = Block**；RAM 用 **Read First**；**Output registers = 1**（读延迟 1 拍，与 `mac_pipeline` 的 `S_LAT` 一致）
4. 在 `h_mem.v` / `codebook_rom.v` / `power_mem.v`：注释掉 `` `define USE_XPM ``，打开 `` `define USE_BMG ``
5. `.coe` 来自 BF-M2（`memory_initialization_radix=16`）

---

## 刷新初始化文件（两种路径通用）

1. 覆盖 `D:\BF-V-Xilinx\mem\` 下对应 `.mem` 或 `.coe`
2. Vivado Sources → Refresh；确认文件已加入工程
3. Reset `synth_1` 后重新 **Run Synthesis**（否则可能仍用旧 ROM 内容）
