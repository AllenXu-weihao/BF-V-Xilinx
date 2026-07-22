# 高云用户上手 Vivado（本工程专用）

面向：已经在高云做过「调用 IP」，但不熟 Vivado 的使用者。  
工程：`D:\BF-V-Xilinx\`  
器件：`xc7a100tfgg484-2L`  
顶层：`bf_fpga_host_top`

---

## 1. 先记住：你现在不必在 Vivado 里「调用 IP」

高云上你做过的是：

> IP Core Generator 画图 → 生成 `Gowin_ROM_*` / `Gowin_SP_*` → 包装例化

Vivado 里对应的是：

> **IP Catalog → Block Memory Generator (BMG)** → 生成 `blk_mem_*` → 绑 `.coe`

但本工程默认走 **`USE_XPM`**：

| 项目 | 现状 |
|------|------|
| 存储怎么实现 | 代码里直接例化 `xpm_memory_spram` / `xpm_memory_sprom` |
| 要不要开 IP 向导 | **不用** |
| 码本初始化 | `mem\f_re.mem` / `f_im.mem`（MATLAB 导出） |
| 和高云「点 IP」最像的路径 | 以后再切 `USE_BMG`（见 [03_BMG与COE.md](03_BMG与COE.md)） |

所以：**MATLAB 跑通 → 拷 `.mem` → 综合 → 实现**，中间可以完全跳过「调用 IP」。这不是漏步骤。

```
高云习惯：先 IP，再综合
本工程（XPM）：先综合即可；IP（BMG）可选、以后再做
```

---

## 2. 高云按钮 ↔ Vivado 按钮

| 你要做的事 | 高云 | Vivado |
|------------|------|--------|
| 打开工程 | `.gprj` | `vivado_proj\*.xpr` |
| 看/改代码 | 源文件树 | 左侧 **Sources** |
| 综合 | Synthesize | **Flow Navigator → Run Synthesis** |
| 布局布线 | Place & Route | **Run Implementation** |
| 看报错 | Report / Message | 下方 **Messages**（红 Error 才要管） |
| 生成比特流 | Generate Bitstream | **Generate Bitstream**（无板可先不做） |
| 图形化存储 IP | IP Core Generator | IP Catalog → Block Memory Generator（本阶段可跳过） |

把 Vivado 先当成「点三个按钮的编译器」：

```
Run Synthesis → Run Implementation → 看 Messages 有没有红 Error
```

---

## 3. 推荐操作顺序（当前阶段）

### 3.1 MATLAB 出初始化文件

```matlab
cd('C:\Users\15209\Desktop\BF-M2')
BF_FPGA_xilinx          % 不要跑 BF_FPGA.m / BF_FPGA_original.m
```

得到 `BF-M2\mem\` 下：

- `f_re.coe` / `f_im.coe`（以后 BMG 用）
- `f_re.mem` / `f_im.mem`（**现在 XPM 用**）

### 3.2 拷到 Vivado 工程

覆盖到：

```
D:\BF-V-Xilinx\mem\
```

### 3.3 Vivado 里「刷新」初始化

1. 打开 `D:\BF-V-Xilinx\vivado_proj\` 下的 `.xpr`
2. **Sources** 里应能看到 `f_re.mem` / `f_im.mem`  
   - 没有则：右键 Sources → **Add Sources** → 添加这两个文件
3. 右键工程 / Sources → **Refresh**（或菜单里 Refresh）
4. 若已经综合过又换了 `.mem`：右键 `synth_1` → **Reset Runs**，再 **Run Synthesis**

### 3.4 综合 / 实现时弹窗怎么点

| 弹窗 | 选什么 |
|------|--------|
| Save project before launching synthesis? | **Save**（有未保存的 `.v` 时） |
| Launch Runs（local host, jobs=8） | **OK** |
| Synthesis successfully completed | 可先 **Run Implementation**，或先 **View Reports** |
| Synthesis is Out-of-date. OK to launch synthesis first? | **Yes** |

无板卡时：做到 Implementation 成功即可；**Generate Bitstream** 可后做。

---

## 4. 目录千万别混

| 工具 | 目录 |
|------|------|
| 高云 | `D:\BF-V715\BF-V\`（只有 `.gprj` / 高云 `src`） |
| Vivado | `D:\BF-V-Xilinx\` |
| MATLAB | `C:\Users\15209\Desktop\BF-M2\` |

不要在高云目录里建 Vivado 工程。详见 [05_目录分离.md](05_目录分离.md)。

---

## 5. 以后要做「和高云一样调 IP」时

再打开 [03_BMG与COE.md](03_BMG与COE.md)：

1. IP Catalog → Block Memory Generator  
2. 建 6 个 `blk_mem_*`  
3. 码本 ROM 绑 `.coe`  
4. 包装里 `USE_XPM` → `USE_BMG`

在那之前，**不必**为了「和高云流程一致」强行建 IP。

---

## 6. 卡住时怎么求助

把下面任一内容发出来即可：

- **Messages** 里红色 Error 全文  
- 弹窗截图  
- Design Runs 里 synth/impl 是绿勾还是红叉  

常见点：顶层是否为 `bf_fpga_host_top`、`.mem` 是否在工程且已拷新、是否与高云目录混在一起。
