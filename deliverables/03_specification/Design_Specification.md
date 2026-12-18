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

# Design Specification – 8‑bit SAR ADC 數位控制器 `sar_ctrl`  
**PDK**: sky130A **Clock**: 20 ns (50 MHz) **語言**: Verilog‑2001 (可合成子集)  

---

## 1. 功能規格 (Functional Specification)

| 功能項目 | 說明 |
|----------|------|
| **啟動** | `start` 為 1‑cycle 正脈衝，僅在 `busy = 0` 時接受。接受後 `busy` 立即拉高，`dac` 先被設定為 `8'h80` (MSB = 1)。 |
| **二元搜尋流程** | 依序處理第 7~0 位元 (共 8 位)。每一位元的流程為：<br>1. **Settle**：在 `dac` 更新後，等待 1 個時鐘週期讓電容式 DAC 穩定。<br>2. **比較**：在下一個時鐘週期讀取 `cmp`。若 `cmp = 1`，保留該位元 (保持 `1`)；若 `cmp = 0`，清除該位元 (寫 `0`)。<br>3. **移位**：將待測位元左移至下一較低位元，重複步驟 1~2。 |
| **完成** | 第 8 個位元處理完畢後：<br>• `result <= dac` (此時 `dac` 為最終碼)<br>• `done` 拉高 1 個時鐘週期<br>• `busy` 於同一週期結束後回到 `0` |
| **輸出有效性** | `result` 只在 `done = 1` 時有效；在其他時刻保持上一次轉換值。 |
| **理想行為** | 若輸入電壓對應的理想碼 `Vin_code` 為 0‥255，則 `result` 必須等於 `Vin_code`（在理想比較器 `cmp` 無雜訊、無失真假設下）。 |

---

## 2. 時序規格 (Timing Specification)

| 時間項目 | 需求 | 備註 |
|----------|------|------|
| **時鐘週期** | 20 ns | 固定於 sky130A 標準時脈 |
| **最小轉換週期** | 16 cycles (1 週期 `start` + 8 × (1 settle + 1 compare)) | 理論最短，實際可視佈局延遲略增 |
| **最大轉換延遲** | ≤ 20 cycles (≤ 400 ns) | 包含 `start` 到 `done` 的完整路徑 |
| **reset 反應時間** | 非同步低有效 `rst_n` 於任意相位即刻將所有暫存器清零，`busy ≤ 1` 週期內回到 `0`，`done ≤ 1` 週期內回到 `0`，`dac`、`result` 皆回到 `8'h00` | 需在 RTL 中使用同步釋放 (e.g. `if (!rst_n) … else …`) |
| **setup/hold** | `clk` 對所有輸入 (`rst_n`, `start`, `cmp`) 必須滿足 PDK 標準的 setup ≥ 0.5 ns、hold ≥ 0.2 ns | 依 sky130A 標準庫規範 |

> **註**：若佈局後的實測時序超過 20 cycles，需在 RTL 中加入額外的 pipeline stage；此項目在本規格中列為 **待確認**。

---

## 3. Reset 行為 (Reset Behaviour)

| 條件 | 行為 |
|------|------|
| **非同步低有效 `rst_n`** | 立即將 `busy ≤ 0`、`done ≤ 0`、`dac ≤ 8'h00`、`result ≤ 8'h00`，同時清除內部位元指標與狀態機。 |
| **在轉換過程中** (`busy = 1`) **發生 reset** | 轉換被中斷，所有暫存器回到 idle 狀態；`busy`、`done` 於下一個正邊緣回到 `0`，`dac`、`result` 皆回到 `0`。 |
| **在 `start` 脈衝與 `busy = 1` 同時** | `start` 被視為無效，`busy` 保持 `1`，不會重新啟動新一次轉換。此情形在錯誤處理章節說明。 |

---

## 4. 邊界條件與錯誤處理 (Boundary Conditions & Error Handling)

| 條件 | 預期行為 | 需求編號 |
|------|----------|----------|
| **`start` 於 `busy = 1` 時** | 忽略此 `start`，保持現有轉換不變；`busy`、`done`、`result` 不受影響。 | REQ‑ERR‑001 |
| **`rst_n` 在 `busy = 1` 時** | 立即中止轉換，回到 idle (同上 Reset 行為)。 | REQ‑ERR‑002 |
| **`cmp` 在 settle 週期變化** | 只在比較週期 (即第 2 個週期) 取樣；若在 settle 週期變化不影響結果。 | REQ‑ERR‑003 |
| **`start` 脈衝寬度 > 1 週期** | 只在第一個上升沿觸發，後續週期被視為無效。 | REQ‑ERR‑004 |
| **`rst_n` 同時為 0 與 1 變化** | 依非同步低有效規則，0 先到達即觸發 reset；若在同一週期內又回到 1，仍保持 reset 狀態直至下一正緣釋放。 | REQ‑ERR‑005 |
| **`Vin_code = 0` 或 `255`** | 轉換結果必須分別為 `8'h00`、`8'hFF`，不允許飽和或截斷錯誤。 | REQ‑FUNC‑010 |

---

## 5. 可驗證性需求 (Verification Requirements)

| 編號 | 需求描述 | 驗證方式 | 相關模組/訊號 |
|------|----------|----------|---------------|
| REQ‑FUNC‑001 | `start` 只能在 `busy = 0` 時啟動一次轉換 | 功能模擬 (UVM) – 監測 `busy` 變化與 `start` 觸發次數 | `clk, rst_n, start, busy` |
| REQ‑FUNC‑002 | 8‑bit 二元搜尋正確產生 `result` = `Vin_code` (理想 cmp) | 逐點掃描 0‥255，檢查 `result` 與期望相等 | `cmp, dac, result, done` |
| REQ‑TIM‑001 | 轉換延遲 ≤ 20 cycles | 時序模擬 – 計算 `done` 與 `start` 之間的時鐘差 | `start, done` |
| REQ‑TIM‑002 | `reset` 於任意時刻能在 ≤ 1 cycle 內將 `busy`、`done` 拉低 | 斷言 (SVA) – `assert property (@(posedge clk) disable iff (!rst_n) busy == 0)` | `rst_n, busy, done` |
| REQ‑ERR‑001 | `start` 於 `busy = 1` 時被忽略 | 斷言 – `assert property (@(posedge clk) busy && start |-> ##1 busy)` | `start, busy` |
| REQ‑ERR‑002 | `reset` 中途中止轉換，`result` 不保留舊值 | 功能模擬 – 在第 4 位元比較後施加 `rst_n`，檢查 `result` 變為 `0` | `rst_n, result, busy` |
| REQ‑POWER‑001 | 功耗估算 ≤ **待確認** mW (在 50 MHz、典型電壓 1.8 V) |
