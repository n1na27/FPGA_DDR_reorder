# DDR Ping-Pong 16RAM Reorder V3

[![Platform](https://img.shields.io/badge/platform-Xilinx%20Kintex%20UltraScale%2B-brightgreen)](https://www.xilinx.com/products/silicon-devices/fpga/kintex-ultrascale-plus.html)
[![Device](https://img.shields.io/badge/device-xcku040--ffva1156--2--i-blue)](https://www.xilinx.com/products/silicon-devices/fpga/kintex-ultrascale-plus.html)
[![Vivado](https://img.shields.io/badge/vivado-2019.2-orange)](https://www.xilinx.com/support/download/index.html/content/xilinx/en/downloadNav/vivado-design-tools/2019-2.html)
[![Status](https://img.shields.io/badge/status-verified-success)]()
[![License](https://img.shields.io/badge/license-MIT-lightgrey)]()

> **基于 FPGA 的 DDR4 数据重排引擎** — 使用 16 个 BRAM ping-pong 缓存，将 T-S-D-R（Tile 最外层）内存布局转换为 S-D-T-R（Sequence 最外层），通过 AXI4 直接在 DDR4 上完成角转置（corner-turn）操作。
>
> **FPGA-based DDR4 data reorder engine** — transforms T-S-D-R (Tile-outermost) to S-D-T-R (Sequence-outermost) memory layout using 16 BRAM ping-pong buffers.

---

## 中文

### 项目背景

在雷达信号处理中，2D FFT 输出数据为 **T-S-D-R** 顺序（Tile 在最外层）。下游 PCIe DMA 需要 **S-D-T-R** 顺序（Sequence 在最外层）以便连续访问。本项目在 FPGA 上实现了硬件重排引擎，通过 AXI4 总线直接在 DDR4 内存上完成角转置。

**核心指标**：65,536 个 burst × 64 beats × 16 lanes = **6,710 万个 32-bit 元素**（256 MB），重排耗时约 6-10 分钟。

### 系统架构

```
┌─────────────────────────────────────────────────────────┐
│                      fpga_top.v                         │
│  ┌─────────────────────────────────────────────────┐   │
│  │            ddr_reorder_test_top.v                │   │
│  │  ┌───────────┐  ┌───────────┐  ┌─────────────┐  │   │
│  │  │ Phase 1   │  │ Phase 2   │  │ Phase 3     │  │   │
│  │  │ PRELOAD   │→ │ REORDER   │→ │ VERIFY      │  │   │
│  │  │ (写T-S-D-R│  │ (DUT:     │  │ (读回+比对) │  │   │
│  │  │  到 DDR)  │  │  16-BRAM  │  │             │  │   │
│  │  │           │  │  pingpong)│  │             │  │   │
│  │  └───────────┘  └───────────┘  └──────┬──────┘  │   │
│  └───────────────────────────────────────┬────────┘   │
│                                          │ err_cnt     │
│  ┌──────────┐  ┌───────────┐  ┌─────────┴────────┐   │
│  │ DDR4 MIG │  │ VIO       │  │ ILA (reorder)    │   │
│  │ (AXI4)   │  │ (启动/    │  │ (phase, err,     │   │
│  │          │  │  复位控制) │  │  burst 监控)     │   │
│  └──────────┘  └───────────┘  └──────────────────┘   │
└─────────────────────────────────────────────────────────┘
```

### 自编码数据格式

每个 32-bit 元素把自己的位置编码为数据值：

```
┌──────────┬────────────┬──────────┬────────────┐
│ T[31:28] │ S[27:16]   │ R[15:12] │ D[11:0]    │
│ 4-bit    │ 12-bit     │ 4-bit    │ 12-bit     │
│ Tile ID  │ Sequence # │ Row lane │ Data offset│
└──────────┴────────────┴──────────┴────────────┘
```

**自验证编码** = 数据值本身就是期望值——不需要 golden file，不需要外部参考数据。任意一个 bit 出错都会破坏位置映射，立刻被检测到。

### 验证结果

#### 仿真 (Vivado XSim)

| 参数 | 数值 |
|------|------|
| 规模 | S=1024, 65536 bursts |
| 数据量 | 67,108,864 个元素 |
| 仿真耗时 | ~90 秒 |
| **错误数** | **0** ✅ |

#### 硬件 (XCKU040) — 最终结果

| 运行 | 错误数 | 错误率 | 状态 |
|------|--------|--------|------|
| 1 | **0** | **0%** | ✅ PASS |
| 2 | **0** | **0%** | ✅ PASS |
| 3 | **0** | **0%** | ✅ PASS |

**6,710 万个数据点，3 次独立运行，0 误码** — 4 条独立证据链：
1. 片内 ILA 波形抓取
2. AXI-Lite 寄存器回读（`err_cnt = 0x0000`）
3. XDMA DMA 导出 → PC 端 Python 全量比对
4. 自编码数据格式（每个值编码了自己的期望位置）

### Bug 修复历程

#### 🔴 三个根因（致命的）

| # | 现象 | 根因 | 修复 | 耗时 |
|---|------|------|------|------|
| R1 | DST 数据滞后 1 拍 | **BRAM IP `C_READ_LATENCY_B=1` 与 `DOB_REG=1` 矛盾** — xci 声明读延迟 1 拍，但硬件输出寄存器多加 1 拍。手写行为模型 `ram_32x1024_v3.v` 按 1 拍建模。 | RTL 读路径加一级流水寄存器；用 `ram_32x1024_ip_sim_netlist.v` 第 331 行 `.DOB_REG(1)` 复现硬件真实行为。 | **15 天** |
| R2 | PRELOAD wdata/wlast 滞后 1 拍 | `wvalid` 不看 `wready` 就翻转 — 违反 AXI4 规范要求 valid 必须保持到握手完成。 | wdata/wlast 延迟 1 拍 + 握手完成逻辑。 | 2 天 |
| R3 | Testbench 未覆盖 PRELOAD/VERIFY | `tb_integration_ddr_reorder.sv` 只例化了重排核心，没例化 `test_top` — PRELOAD 的 wdata bug 仿真完全不可见。 | 硬件上单独验证 test_top 集成。教训：testbench 必须与硬件顶层一致。 | 0（硬件才发现） |

#### 🟡 次要修复

| # | 严重度 | Bug | 修复 |
|---|--------|-----|------|
| A1 | 🔴 | VERIFY 每 16 lane 只计 1 个错 | 逐 lane 组合累加 |
| A7 | 🔴 | `i_burst_num` 16-bit → 65536 截断 | 扩到 17-bit |
| T1 | 🔴 | 300MHz 时序：157,840 个违例端点 | MUX→MIG 间插入 `axi_register_slice`；5 轮 STA 收敛 → WNS +0.056ns |

> **核心教训**：BRAM IP 的 `.xci` 参数 `C_READ_LATENCY_B=1` 与 Vivado GUI 勾选框 "Register Port B Output"（即 `DOB_REG=1`）互相矛盾。IP 仿真网表 `.DOB_REG(1)` 才是硬件的真实行为。**永远用仿真网表交叉验证 xci 参数，不要盲信行为模型。**

### 经验教训

1. **IP xci ≠ 行为模型。** 始终用 IP 仿真网表验证 xci 参数。`C_READ_LATENCY_B` 会骗你；原语实例化上的 `.DOB_REG(1)` 不会。
2. **Testbench 必须覆盖硬件顶层。** 例化完整 test_top，不要只例化 DUT。PRELOAD/VERIFY 基础设施的 bug 不仿真就看不到。
3. **AXI valid 必须等 ready。** `wvalid` 不能独立于 `wready` 翻转——规范里写了，但自定义 FSM 很容易写错。
4. **自编码数据是调试神器。** `value = {T,S,R,D}` — 每个数据字就是自己的期望值。不需要 golden file，不存在"哪个 burst 出错了"的歧义。
5. **时序收敛 ≠ 功能正确。** 5 轮 STA 优化把 WNS 从 -2.375 拉到 +0.056ns，但真正的 bug 是 IP 配置和协议合规，不是时序余量。
6. **排除法驱动 > 假设驱动。** 与其"我觉得是时序"（浪费 15 天），不如列出所有可能原因，给每个原因设计一票否决实验。

### 关键参数

| 参数 | 数值 |
|------|------|
| AXI 数据位宽 | 512-bit |
| Burst 长度 | 64 beats |
| 总 Burst 数 | 65,536 |
| 总 32-bit 元素 | 67,108,864 |
| DDR4 UI 时钟 | ~300 MHz |
| BRAM 用量 | 16 × 32×1024 = 512 Kb |
| 测试耗时 | ~6-10 分钟 |

### 涉及 IP 与技术栈

| 类别 | IP / 组件 | 用途 |
|------|-----------|------|
| **存储控制** | MIG DDR4 | FPGA ↔ DDR4 SDRAM 控制器 |
| | BRAM36 (×16) | Ping-pong 重排缓存 |
| **PC 通信** | XDMA PCIe Gen3×4 | PCIe DMA + AXI-Lite 寄存器 |
| | axi_clk_conv | 125MHz → 300MHz 跨时钟域 |
| | axi_dwidth_conv | 256-bit → 512-bit 位宽转换 |
| | axi_regslice | 时序优化流水线寄存器 |
| **调试** | ILA (×6) | 片内逻辑分析仪 |
| | VIO (×4) | 虚拟按键 / 指示灯 |
| **系统** | JESD204B | ADC → FPGA 高速串行接口 |
| | Clocking Wizard (×3) | PLL/MMCM 多频率时钟 |

---

## English

### Overview

In radar signal processing, 2D FFT outputs data in **T-S-D-R** order (Tile outermost). Downstream PCIe DMA requires **S-D-T-R** order (Sequence outermost) for contiguous access. This project implements an on-FPGA hardware reorder engine that performs this corner-turn transformation directly on DDR4 memory through AXI4.

**Key metrics**: 65,536 bursts × 64 beats × 16 lanes = **67 million 32-bit elements** (256 MB) reordered in ~6-10 minutes.

### Data Format

Each 32-bit element encodes its own position as data:

```
┌──────────┬────────────┬──────────┬────────────┐
│ T[31:28] │ S[27:16]   │ R[15:12] │ D[11:0]    │
│ 4-bit    │ 12-bit     │ 4-bit    │ 12-bit     │
│ Tile ID  │ Sequence # │ Row lane │ Data offset│
└──────────┴────────────┴──────────┴────────────┘
```

This **self-validating encoding** means the data value *is* the expected value — no golden reference needed.

### 7-State FSM

```
IDLE → RD_DDR_REQ → RD_DDR_DATA → WR_DDR_REQ → WR_DDR_DATA → WR_DDR_RESP → DONE
  ↑                                                                              │
  └──────────────────────────────────────────────────────────────────────────────┘
```

### Key Features

- **16-BRAM Ping-Pong**: Dual-bank architecture for concurrent read/write pipelines
- **Self-Validating Data Encoding**: `{T,S,R,D}` fields embedded in data enable position-based verification
- **3-Phase Automated Test**: Preload → Reorder → Verify, fully on-chip, no external data needed
- **Hardware Debug Support**: VIO for test control + ILA for phase/error monitoring + LED indicators
- **Verified Correct**: 67,108,864 data points, 0 mismatches across 3 independent hardware runs

### Project Structure

```
ddr_reorder_v3/
├── rtl/
│   ├── fpga_top.v                          # Top-level FPGA wrapper
│   ├── macros.v                            # Global macro definitions
│   ├── rst_ctrl.v                          # Reset controller
│   ├── common/
│   │   └── clocking_top.v                  # Clock generation
│   ├── ddr_reorder/
│   │   ├── ddr_reorder_test_top.v          # 3-Phase integrated test harness
│   │   ├── ddr_pingpong_16ram_reorder_v3.v # Reorder engine (top)
│   │   ├── ddr_reorder_ctrl.v              # 7-State FSM controller
│   │   ├── ddr_reorder_counters.v          # Tile/Seq/Row counters
│   │   ├── ddr_reorder_bram_addr.v         # BRAM address mapping {pp,sb,di,T}↔{pp,T,sb,di}
│   │   ├── ddr_reorder_axi_addr.v          # AXI address generation
│   │   ├── ddr_reorder_axi_valid.v         # AXI valid handshake
│   │   ├── ddr_reorder_minimal.v           # Minimal single-T reorder variant
│   │   ├── ram_32x1024_v3.v               # BRAM behavioral model (simulation)
│   │   ├── ddr_error_log_axil.v            # AXI-Lite error log registers
│   │   ├── ddr_pcie_wrapper.v              # PCIe + DDR test wrapper
│   │   ├── axi_dw_conv_512_256.v           # AXI data width converter
│   │   └── tb_integration_ddr_reorder.sv   # Integration testbench
│   └── ddr_test/
│       ├── ddr_test_top.v                  # DDR test master
│       ├── ddr_axi_master.v                # AXI master FSM
│       ├── ddr_axi_wr.v                    # AXI write engine
│       └── ddr_axi_rd.v                    # AXI read engine
├── constraints/
│   ├── fpga_top.xdc                        # Pin + clock constraints
│   ├── ddr4.xdc                            # DDR4 interface constraints
│   ├── pcie.xdc                            # PCIe constraints
│   ├── ad9038_jesd.xdc                     # JESD204B constraints
│   └── timing.xdc                          # CDC false_path + timing exceptions
├── ip/
│   └── ram_32x1024_ip/
│       └── ram_32x1024_ip.xci              # ⚠ BRAM IP config (DOB_REG=1 → HW has 2-cycle latency)
├── scripts/
│   ├── read_regs.sh                        # Read FPGA registers via PCIe AXI-Lite
│   ├── verify_dst.py                       # PC-side Python verification (67M elements)
│   ├── export_csv.py                       # Export DST data to CSV
│   └── parse_ddr_err.m                     # MATLAB error log parser
├── docs/
│   ├── 项目总结.md                          # Full project summary (Chinese)
│   ├── 硬件测试指引.md                       # Hardware test guide (Chinese)
│   ├── 上板验证报告_DDR_Reorder_V3.md        # Verification report (Chinese)
│   └── 学习路线.md                          # Learning roadmap (Chinese)
├── .gitignore
├── LICENSE
└── README.md
```

### Build

#### Prerequisites

- **Vivado 2019.2**
- **Xilinx Kintex UltraScale+** xcku040-ffva1156-2-i
- DDR4 SODIMM module

#### Synthesis → Implementation → Bitstream

Open `prj/ddr_build.xpr` in Vivado, then run:

```tcl
synth_design -top fpga_top -part xcku040-ffva1156-2-i
opt_design
place_design
route_design
write_bitstream -force ddr_test_max.bit
write_debug_probes -force ddr_test_max.ltx
```

#### Build Results

| Step | Result | Timing |
|------|--------|--------|
| Synthesis | ✅ 0 Error | — |
| Optimization | ✅ PASS | WNS=0.370 ns |
| Placement | ✅ PASS | WNS=0.014 ns |
| Routing | ✅ PASS | WNS=0.042 ns, WHS=0.004 ns |
| Bitstream | ✅ PASS | 5 MB (compressed) |

### Hardware Test

#### Quick Start

1. Program FPGA with `ddr_test_max.bit` + `ddr_test_max.ltx`
2. Check heartbeat LED (**TP389**) — blinking = FPGA alive
3. Confirm DDR4 calibration: ILA `c0_init_calib_complete = 1`
4. Reset test FSM via VIO: `vio_ddr_test_rst = 1 → 0`
5. Set ILA trigger: `dbg_phase == 4` (DONE)
6. Start test: VIO `vio_ddr_ip_rst[1] = 1`
7. Wait **~6-10 minutes**
8. Check result: **TP388 OFF + `err_cnt = 0x0000`** = PASS ✅

#### LED Indicators

| LED | Pin | Behavior | Meaning |
|-----|-----|----------|---------|
| **TP389** | M21 | ~18 kHz blink | FPGA heartbeat (normal) |
| **TP388** | R27 | OFF / ON | OFF=Pass, ON=Errors detected |

#### VIO Controls

| Signal | Bit | Function |
|--------|-----|----------|
| `vio_ddr_test_rst` | — | Test module reset |
| `vio_ddr_ip_rst[0]` | 0 | DDR4 IP reset (triggers recalibration) |
| `vio_ddr_ip_rst[1]` | 1 | **Start test** (rising edge) |

> See [docs/硬件测试指引.md](docs/硬件测试指引.md) for detailed step-by-step ILA/VIO debugging guide.

### Verification Results

#### Simulation (Vivado XSim)

| Parameter | Value |
|-----------|-------|
| Scale | S=1024, 65536 bursts |
| Data elements | 67,108,864 |
| Simulation time | ~90 seconds |
| **Errors** | **0** ✅ |

#### Hardware (XCKU040) — Final

| Run | Errors | Error Rate | Status |
|-----|--------|------------|--------|
| 1 | **0** | **0%** | ✅ PASS |
| 2 | **0** | **0%** | ✅ PASS |
| 3 | **0** | **0%** | ✅ PASS |

**67,108,864 data points verified, 0 mismatches across 3 independent runs** — verified by 4 independent evidence chains:
1. On-chip ILA waveform capture
2. AXI-Lite register readback (`err_cnt = 0x0000`)
3. XDMA DMA data export → PC-side Python full comparison
4. Self-encoding data format (each value encodes its own expected position)

### Bug Fixes

#### 🔴 Root Causes (the ones that mattered most)

| # | Severity | Symptom | Root Cause | Fix | Time Cost |
|---|----------|---------|------------|-----|-----------|
| R1 | 🔴 Critical | DST data lagged by 1 beat | **BRAM IP `C_READ_LATENCY_B=1` contradicts `DOB_REG=1`** — xci declares 1-cycle read latency but hardware has 2-cycle output register. Hand-written behavioral model (`ram_32x1024_v3.v`) modeled 1-cycle. | Add pipeline register in RTL read path; verified against `ram_32x1024_ip_sim_netlist.v` line 331 `.DOB_REG(1)`. | **15 days** |
| R2 | 🔴 Critical | PRELOAD wdata/wlast off-by-one | `wvalid` toggled without waiting for `wready` handshake — violates AXI4 spec requirement that valid must remain asserted until handshake completes. | Add register to delay wdata/wlast by 1 cycle; `wvalid <= enable && ~wvalid_done` with handshake completion logic. | 2 days |
| R3 | 🔴 Critical | Testbench never covered PRELOAD/VERIFY | `tb_integration_ddr_reorder.sv` only instantiated the reorder core, not `test_top` — PRELOAD wdata/wlast bug invisible to simulation. | Separately verified test_top integration on hardware. Lesson: testbench must match hardware top-level. | 0 (found on HW) |

#### 🟡 Secondary Fixes

| # | Severity | Bug | Fix |
|---|----------|-----|-----|
| A1 | 🔴 Critical | Verify only counted 1 error per 16 lanes | Per-lane combinatorial accumulation |
| A4 | 🟡 Moderate | Multi-driver on `c0_ddr4_aresetn` | Remove duplicate always block |
| A6 | 🟡 Moderate | BRAM `addrb` muxed by `ram_wr_en` | Independent addra/addrb buses |
| A7 | 🔴 Critical | `i_burst_num` 16-bit → truncation at 65536 | Expand to 17-bit (`[16:0]`) |
| T1 | 🔴 Critical | Timing: 157,840 endpoint violations at 300MHz | Insert `axi_register_slice` between MUX and MIG; 5-round STA convergence → WNS +0.056ns, 0 violations |

> **Key Lesson**: The BRAM IP `.xci` parameter `C_READ_LATENCY_B=1` contradicted the Vivado GUI checkbox "Register Port B Output" (`DOB_REG=1`). The IP simulation netlist (`.DOB_REG(1)` on line 331 of `ram_32x1024_ip_sim_netlist.v`) tells the truth. **Always cross-check xci parameters against the simulation netlist before trusting behavioral models.**

### Lessons Learned

1. **IP xci ≠ behavioral model**. Always cross-check IP configuration parameters against the generated simulation netlist. `C_READ_LATENCY_B` can lie; `.DOB_REG(1)` on the primitive instantiation never does.
2. **Testbench must match hardware top-level**. Instantiate the full test harness (`test_top`), not just the DUT. Bugs in PRELOAD/VERIFY infrastructure are invisible if they aren't simulated.
3. **AXI valid must wait for ready**. `wvalid` cannot toggle independently of `wready` — this is stated in the spec but easy to implement incorrectly in custom FSM logic.
4. **Self-encoding data saves debugging**. `value = {T,S,R,D}` — each data word is its own expected value. No golden file needed, no ambiguity about "which burst caused the error".
5. **Timing closure is necessary but not sufficient**. 5 rounds of STA optimization brought WNS from -2.375 to +0.056ns, but the real bugs were IP configuration and protocol compliance, not timing margin.
6. **Exclusion-driven debugging beats hypothesis-driven**. Instead of "I think it's timing" (15 days), list all possible causes and design one-shot experiments to eliminate each.

### Documentation

| Document | Language | Description |
|----------|----------|-------------|
| [README.md](README.md) | 中/EN | This file — project overview |
| [docs/项目总结.md](docs/项目总结.md) | 中文 | 完整项目总结与架构细节 |
| [docs/硬件测试指引.md](docs/硬件测试指引.md) | 中文 | 硬件测试逐步指南 |
| [docs/上板验证报告_DDR_Reorder_V3.md](docs/上板验证报告_DDR_Reorder_V3.md) | 中文 | 详细验证报告 |
| [docs/学习路线.md](docs/学习路线.md) | 中文 | FPGA 学习路线图 |

### License

MIT License — see [LICENSE](LICENSE) for details.
