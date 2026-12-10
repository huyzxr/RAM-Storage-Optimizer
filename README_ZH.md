<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=2563eb&label=最新版本)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=10b981&label=总下载量)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![Android](https://img.shields.io/badge/Android-14%20%E2%80%93%2016-3ddc84?style=for-the-badge&logo=android&logoColor=white)](#兼容性与安装)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-7c3aed?style=for-the-badge&logo=linux&logoColor=white)](#核心亮点)
  [![License](https://img.shields.io/badge/License-MIT-475569?style=for-the-badge)](LICENSE)

  <br/>

  **[🇻🇳 Tiếng Việt](README.md)** · **[🇺🇸 English](README_EN.md)** · **🇨🇳 简体中文** · **[🇷🇺 Русский](README_RU.md)**

  <br/>

  **[🌐 官网介绍与在线 WebUI 演示](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ 下载模块 v2.2.0 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.2.0/RAM_Storage_Optimizer_v2.2.0_huyzxr.zip)** ·
  **[📜 更新日志](CHANGELOG.md)**

</div>

---

## 项目简介

**RAM & Storage Optimizer v2.2.0** 是一款支持多语言（**越南语 · English · 简体中文 · Русский**）的 **KernelSU / KernelSU Next / APatch / Magisk** 内核级优化模块，默认仅开启零副作用核心项（MGLRU、VMA RA、UFS/F2FS、`sched_schedstats=0`、TCP `fq_codel`），新增温控稳帧游戏模式与实时温度/降频监控。，针对 **Linux GKI 6.1+** 提供全面且真实的 **内存 (RAM/ZRAM)**、**闪存 (UFS 4.0 / F2FS)** 与 **系统流畅度 (CPU WALT 触控加速、uclamp、Adreno GPU、ART 应用编译、动画缩放、TCP 低延迟)** 调优——**无玄学参数、不锁高频、零常驻后台守护进程**。

基于 **骁龙 8s Gen 3 (SM8635 / PD2352)** 实测打造，采用全动态节点与频表探测，完美兼容 **OriginOS 5 (Android 15)**、**OriginOS 6 (Android 16)** 及其他 Android 14–16 设备。

---

## 核心亮点

### 1. 内核级内存与 ZRAM 优化
- **启用 MGLRU（多代 LRU）**：开启 `/sys/kernel/mm/lru_gen/enabled`（`0x0007`）并按模式配置 `min_ttl_ms`，显著减少直接内存回收卡顿，提高 `kswapd` 回收效率。
- **关闭 Swap VMA 预读（`vma_ra_enabled=false`）**：减少 ZRAM 换入时的无效相邻页解压开销。
- **零中断实时内存整理**：支持 `drop_caches=3` → `compact_memory=1` → `zram0/recompress`（`lz4m`/`zstd`）→ `zram0/compact=1`，无需 `swapoff`。
- **安全自定义 ZRAM（可选）**：默认保留系统原厂 ZRAM 与 OriginOS ZHP / 内存融合；若启用自定义（`4–16 GB`，`lz4`/`zstd`/`lzo-rle`），内置 `可用内存 > ZRAM 已用 + 1 GB` 安全检查并自动暂停/恢复 `zhpd`。

### 2. 系统流畅度全面增强
- **CPU WALT 触控加速与 uclamp**：自动探测 CPU 策略与频表，将触控加速扩展至大核丛集（`Cortex-A720`），设置 `down_rate_limit_us`（`15–25 ms`）防止 120Hz 滑动掉频，关闭 `sched_schedstats=0` 并提升 `top-app` 调度优先级。
- **Adreno GPU (KGSL) 调优**：提升 `idle_timer`（`100–200 ms`）防止滑动帧间过早休眠，游戏模式同步内存总线（`bus_split=0`）。
- **ART 应用编译（带实时进度条）**：支持后台运行 `speed-profile` / `speed` 编译用户应用为原生 ARM64 机器码，实时显示进度并可随时停止，启动提速 20–40%。
- **界面动画缩放与 TCP 低延迟**：一键切换 `默认 / 0.5x / 0.75x / 0.85x / 1.0x`；关闭 `tcp_slow_start_after_idle`、开启 TFO (`3`)、降低缓冲膨胀（`notsent_lowat` 与 `fq_codel`）。

### 3. UFS 4.0 / F2FS 存储优化与 100% 安全清理
- 降低 UFS `read_ahead_kb`（`256 / 128 KB`）避免随机读取放大，关闭冗余 `iostats`，完整保留 **UFS WriteBooster**。
- **FSTRIM + 6 秒安全 F2FS GC**：带 `trap` 异常保护，确保 `gc_urgent` 始终归零。
- **100% 安全缓存与日志清理**：仅调用 `pm trim-caches`、清理 `Android/data/*/cache/*`、清理 `tombstones`/`anr`/`dropbox` 及 `pm art cleanup`，绝不触碰个人照片、聊天、登录数据、`code_cache` 或 `Android/obb`。

### 4. 多语言 WebUI（VI / EN / 中文 / RU）与零守护进程
- 自动匹配系统语言并支持右上角一键切换 `VI | EN | 中文 | RU`；首次开机自动备份 `stock_snapshot.conf`，切换系统默认或卸载模块均可完整还原。
- **0 KB 后台常驻**：`service.sh` 开机应用后立即退出，零额外耗电。

---

## 兼容性与安装

| 环境 | 状态 | 说明 |
| :--- | :---: | :--- |
| **OriginOS 6 (Android 16)** | ✅ 实测完美 | 已在 PD2352（骁龙 8s Gen 3）实机验证 |
| **OriginOS 5 (Android 15)** | ✅ 稳定运行 | 开启内存融合时建议保持关闭“覆盖原厂 ZRAM” |
| **Android 14 – 16 (GKI 6.1+)** | ✅ 广泛支持 | 自动探测 `f2fs`、`sd*`、`ufshc`、`walt`、`kgsl`、`lru_gen` |
| **KernelSU / KSU Next / APatch** | ✅ 完整支持 | 原生 WebUI + Action 按钮 + `updateJson` 在线更新 |
| **Magisk 27+** | ✅ 完整支持 | Action + `updateJson`（搭配 **WebUI-X** 打开 WebUI） |

1. 前往 **[Releases](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)** 下载 `RAM_Storage_Optimizer_v2.2.0_huyzxr.zip`。
2. 在 **KernelSU / APatch / Magisk Manager** 中刷入并**重启设备**。
3. 打开模块 **WebUI** 实时查看系统状态、切换模式或一键优化。

---

## 作者与许可

- 开发者：**[@huyzxr](https://github.com/huyzxr)** · 基于 **[MIT License](LICENSE)** 开源
