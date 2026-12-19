# Design Specification

## 固定介面（由程式帶入，LLM 不可改）
```
input  wire       clk
input  wire       rst_n     // 非同步低有效 reset
input  wire       start     // 1-cycle pulse：開始一次轉換
input  wire       cmp       // 比較器輸出：1 表示 Vin >= Vdac
output reg  [7:0] dac       // 送往電容式 DAC 的試探碼
output reg  [7:0] result    // 轉換結果，done=1 時有效
output reg        busy      // 轉換中為 1
output reg        done      // 1-cycle pulse，表示 result 有效
```

# Design Specification – SAR ADC 數位控制器 `sar_ctrl`  
**PDK:** sky130A **Clock period:** 20 ns (50 MHz) **語言:** Verilog‑2001 (可合成子集)  

---

## 1. 目標概述
本文件規範 8‑bit SAR (Successive Approximation Register) ADC 的數位控制器 `sar_ctrl`。  
控制器負責在收到一次 **start** 脈衝後，以二元搜尋方式產生 8‑bit 逐次逼近結果，並於 **done** 脈衝時將結果送至 `result`。所有時序必須在 **20 個時鐘週期** 內完成，且在非同步低有效 **rst_n** 期間能安全中止任何進行中的轉換，回到 idle 狀態。

---

## 2. 功能規格

| 功能 | 端口 | 方向 | 說明 |
|------|------|------|------|
| 時鐘 | `clk` | input | 20 ns 正邏輯時鐘 |
| 非同步 Reset | `rst_n` | input | 低電平有效，立即將所有暫存器清零，`busy=0`，`done=0` |
| 觸發轉換 | `start` | input | 1‑cycle 正脈衝，僅在 `busy=0` 時有效；若在 `busy=1` 時出現，視為錯誤 (REQ‑ERR‑001) |
| 比較器輸入 | `cmp` | input | 1 表示 `Vin ≥ Vdac`，0 表示 `Vin < Vdac` |
| DAC 控制碼 | `dac` | output reg [7:0] | 每個時鐘週期輸出當前探測位元的碼值 |
| 轉換結果 | `result` | output reg [7:0] | `done` 為 1 時有效，等於最終 `dac` 內容 |
| 轉換忙碌指示 | `busy` | output reg | 轉換期間保持 1，idle 時為 0 |
| 完成指示 | `done` | output reg | 1‑cycle 脈衝，表示 `result` 已更新 |

---

## 3. 時序規格

### 3.1 基本時序圖（單次轉換）

```
clk ──┐┌─┐┌─┐┌─┐┌─┐┌─┐┌─┐┌─┐┌─┐┌─┐┌─┐┌─┐...
      ││ ││ ││ ││ ││ ││ ││ ││ ││ ││ │
rst_n ────────────────────────────────────── (低電平時進入 Reset)
start ──────↑───── (1‑cycle pulse, idle 時)
busy  ──────↑───────────────────────↓─────── (保持 1，轉換結束後 1‑cycle 內回 0)
dac   ──────80─────??─────??─────…─────FF (8 位元逐次更新)
cmp   ──────x───────x───────x───────…─────x (外部比較器回饋)
done  ────────────────────────↑──────────── (1‑cycle pulse，位於第 N+1 個 clk 後)
result───────────────────────FF─────── (在 done 期間更新)
```

### 3.2 週期分配

| 階段 | 週期編號 (相對於 `start` 上升沿) | 動作 |
|------|-----------------------------------|------|
| 0    | 0                                 | `start` 采樣，`busy←1`，`dac←8'h80` |
| 1    | 1                                 | **settle**：DAC 輸出穩定，`cmp` 采樣 (bit7) |
| 2    | 2                                 | 根據 `cmp` 更新 bit7 (保留或清除) → `dac` 更新 |
| 3    | 3                                 | **settle**：bit6 |
| 4    | 4                                 | 更新 bit6 |
| …    | …                                 | 依此類推，交替 **settle** + **update** |
| 15   | 15                                | 完成第 0 位 (LSB) 的 **update**，此時 `dac` 已是最終碼 |
| 16   | 16                                | `result←dac`，`done←1`，`busy←0` (在同一個週期 `busy` 仍為 1，下一週期回 0) |
| 17   | 17                                | `done←0` (回復) |

**最大轉換延遲** = 16 個時鐘週期 (≤ 20) → 符合 REQ‑TIM‑001。

> **註**：若 `start` 在 `busy=1` 時被觸發，控制器保持原有流程不變，僅產生錯誤訊號 (REQ‑ERR‑001)；此情況不計入延遲上限。

### 3.3 Reset 行為

| 事件 | 產生的狀態 | 時間 |
|------|------------|------|
| `rst_n` 由高變低 (任意時刻) | 所有暫存器 (`dac`, `result`, `busy`, `done`) 立即清零；`busy←0`、`done←0` | 同步於 **異步** 低電平，無需等待時鐘 |
| `rst_n` 由低變高 | 進入 **idle**，等待下一個 `start` | 立即 |

在 Reset 期間若有 `start` 或 `cmp` 變化，均被忽略。若 Reset 發生於轉換過程中，轉換被 **中止**，`result` 保持上一次有效值，`busy` 立即回 0，`done` 為 0。

---

## 4. 邊界條件與錯誤處理

| 編號 | 條件 | 處理方式 | 需求編號 |
|------|------|----------|----------|
| ERR‑001 | `start` 在 `busy=1` 時被觸發 | 產生 **error** 信號 `error_start_while_busy` (可選外部觀測)；保持現有流程不變；`busy`、`done` 不受影響 | REQ‑ERR‑001 |
| ERR‑002 | `rst_n` 在轉換中被拉低 | 立即清除所有暫存器，`busy←0`、`done←0`，轉換中止 | REQ‑ERR‑002 |
| BND‑001 | `cmp` 在 **settle** 週期未穩定 (例如毛刺) | 依照同步於 `clk` 的 `cmp` 取樣值決定；若後續位元仍有不一致，最終結果仍符合二元搜尋演算法；不額外檢測 | REQ‑BND‑001 |
| BND‑002 | `start` 脈衝寬度 > 1 週期 | 只在第一個上升沿被接受，後續週期被視為無效；若在 `busy=1` 時仍持續為高，觸發 ERR‑001 | REQ‑BND‑002 |
| BND‑003 | `rst_n` 同時為低且 `start` 為高 | Reset 優先，所有訊號被清零，`start` 被忽略 | REQ‑BND‑003 |

> **待確認**：是否需要額外的 `error` 輸出端口；若需要，請在後續設計會議中決定。

---

## 5. 可驗證性需求 (Verification Requirements)

| 編號 | 需求描述 | 來源 | 驗證方式 | 相關測試案例 |
|------|----------|------|----------|--------------|
| REQ‑FUNC‑001 | 在 `busy=0` 時，`start` 產生 1‑cycle 脈衝，`busy` 立即拉高，`dac` 於同一週期設定為 8'h80。 | 功能規格 | 形式化模型檢查 (SystemVerilog Assertions) + RTL Simulation | TC‑001: Idle → Start |
| REQ‑FUNC‑002 | 每個位元的 **settle** 週期與 **update** 週期交替，總週期 ≤ 20。 | 時序規格 | 時間分析 (Synopsys PrimeTime) + Waveform 觀測 | TC‑002: 完整 8‑bit 轉換 |
| REQ‑FUNC‑003 | 8‑bit SAR 產生的 `result` 必須等於理想輸入碼 `Vin_code` (0‑255)。 | 正確性 | 逐點測試：將 `Vin` 產生對應 `cmp` 序列，檢查 `result` | TC‑003: 全碼掃描 (0~255) |
| REQ‑FUNC‑004 | `done` 為 1‑cycle脈衝，且在 `busy` 下降前 1 週期產生。 | 功能規格 | 觀測 `busy`、`done` 時序關係 | TC‑004: Done Timing |
| REQ‑TIM‑001 | 轉換延遲 (從 `
