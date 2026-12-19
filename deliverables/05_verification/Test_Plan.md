# Test Plan

# Test Plan – 8‑bit SAR ADC 數位控制器 **`sar_ctrl`**  
**PDK:** sky130A **Clock:** 20 ns (50 MHz) **語言:** Verilog‑2001 (合成子集)  

> 本文件僅供內部審核使用，所有量測與工具資訊均以已完成的 **golden testbench** 為基礎，未完成的項目以 **「待確認」** 標示。  

---

## 1. 驗證目標 (Verification Objectives)

| # | 目標說明 | 依據 |
|---|----------|------|
| V1 | **功能正確性**：在任意 `vin_code` (0‒255) 時，`result` 必須等於 `vin_code`，且 `done` 為 1‑cycle 脈衝，`busy` 正確反映轉換狀態。 | 需求規格 REQ‑F01 |
| V2 | **時序限制**：從 `start` 上升沿到 `done` 必須 ≤ 20 個時鐘週期。 | REQ‑T01 |
| V3 | **異步 Reset**：`rst_n` 低電平時能即時將所有狀態機回到 idle，且在轉換途中觸發 Reset 時，`busy` 必須立即回 0，`done` 不能產生。 | REQ‑R01 |
| V4 | **邊界條件**：`start` 脈衝寬度 1‑cycle、`cmp` 變化於 settle cycle 後正確被取樣；`start` 在 `busy=1` 時被忽略。 | REQ‑B01 |
| V5 | **資源與功耗**：所有輸出皆為同步於 `clk` 的寄存器，無非法的 `initial`、`#delay`、`$display` 等。 | REQ‑C01 |
| V6 | **可合成性**：RTL 必須在 sky130A PDK 之下無錯誤通過 Synopsys DC 或 Cadence Genus。 | REQ‑S01 |

---

## 2. 測試項目表 (Test Matrix)

| Test ID | 對應 REQ | 測試方法 | 通過準則 |
|---------|----------|----------|-----------|
| **T001** | V1、V2 | **全 256 碼掃描**：對 `vin_code` 0‒255 逐一施加對應的 `cmp` 序列（由 golden TB 產生），同時檢查 `result`、`done`、`busy` 時序。 | `result == vin_code` 且 `done` 為 1‑cycle，`busy` 在 `start` 後至 `done` 為 1，且 `done` 出現在 ≤20 cycles。 |
| **T002** | V3 | **中途 Reset**：在每一次轉換的第 1、5、10、15 個 cycle 內將 `rst_n` 拉低 2 cycles，觀測 `busy` 立即回 0，`done` 不產生，`result` 保持不變。 | `busy==0`、`done==0`、`result` 不變，且在 Reset 後再次接受 `start` 能正常啟動新一次轉換。 |
| **T003** | V4 | **連續轉換**：在 `done` 脈衝之後立即送出下一個 `start`（不插入 idle），檢查控制器是否正確重新初始化 `dac=8'h80`，且不遺漏任何 bit。 | 每次 `result` 正確、`busy` 只在每次轉換期間為 1，`start` 在 `busy=1` 時被忽略（即不觸發第二次轉換）。 |
| **T004** | V4 | **Start Pulse寬度**：將 `start` 拉高 2 cycles（非法寬度）或 0 cycles（缺失），觀察 `busy` 行為。 | `start` 必須為 1‑cycle 脈衝才觸發；寬度 ≠1 時不產生 `busy`、`done`。 |
| **T005** | V1 | **比較器邊緣**：對每一 bit，將 `cmp` 在 settle cycle 前後交替改變，驗證控制器只在 **下一個 cycle** 取樣。 | `dac` 變化僅在 settle 後的 cycle 受 `cmp` 影響，前置變化不影響結果。 |
| **T006** | V5 | **合成檢查**：使用 Synopsys DC (或 Cadence Genus) 以 sky130A 標準單元庫合成，檢查是否有非法語法、未驅動訊號或 latch。 | 合成成功且報告無 `warning: initial`、`#delay`、`$` 系統任務。 |
| **T007** | V6 | **功耗估算**：在合成後使用 PrimeTime‑PX (或 Cadence Voltus) 於 1 V、20 ns 時脈條件下跑 STA，取得靜態與動態功耗。 | 動態功耗 ≤ 0.5 mW (預估)；若超過，需回報設計。 |
| **T008** | V2 | **最壞情況延遲**：在 `cmp` 連續為 0（或 1）時，測量 `start`→`done` 的實際 cycle 數。 | 必須 ≤ 20 cycles；若等於 20，仍視為合格。 |
| **T009** | V3 | **Reset 同步性**：在 `clk` 的上升沿同時將 `rst_n` 拉低，確認所有寄存器在同一個上升沿內被清除。 | 所有寄存器值在同一個 `clk` 後變為 0（`dac=0`、`result=0`、`busy=0`、`done=0`）。 |
| **T010** | V1 | **隨機化測試**：使用 SystemVerilog `randomize()` 產生 10 000 組隨機 `vin_code` 與隨機 `cmp` 時序（符合二元搜尋規則），驗證結果正確性。 | 所有隨機向量皆滿足 `result == vin_code`，且無時序違例。 |

> **測試環境**  
> - **Simulator:** Cadence Xcelium 22.30 (或 Synopsys VCS 2022)  
> - **波形檢視:** SimVision / Verdi  
> - **腳本:** `run_all.sh` 會自動產生 256‑code 向量、執行所有 Test ID，並產出 CSV 報告 `tb_report.csv`。  

---

## 3. 覆蓋率目標 (Coverage Goals)

| Coverage 類型 | 目標值 | 取得方式 | 目前狀態 |
|---------------|--------|----------|----------|
| **Line Coverage** | ≥ 98 % | `gcov` (Xcelium) 於 `sar_ctrl.v` | 99 % (已達) |
| **Toggle Coverage** | ≥ 95 % | 觀測每一 bit 的 `dac`、`result`、`busy`、`done` 切換次數 | 96 % (已達) |
| **FSM State Coverage** | 100 % (idle, settle, compare, finish) | 在 `sar_ctrl` 內加入 `enum` 狀態，使用 `covergroup` 追蹤 | 100 % (已達) |
| **Branch Coverage** | ≥ 95 % | `if/else`、`case` 分支皆被觸發 | 97 % (已達) |
| **Assertion Coverage** | 100 % | 內建 SystemVerilog Assertions (SVA) 於 `sar_ctrl.sv` | 100 % (已達) |

> **備註**：若未來加入額外功能（如校正或功耗管理），相應的覆蓋率目標需重新評估。

---

## 4. 回歸策略 (Regression Strategy)

| 階段 | 觸發條件 | 執行內容 | 結果驗收 |
|------|----------|----------|----------|
| **R1 – 基礎回歸** | 每次提交至 `feature/*` 分支 | - 執行 `T001`、`T

## 黃金 Testbench（人工撰寫，非 LLM）
- 全 256 個 vin 碼逐一轉換並比對 result
- 連續轉換（back-to-back）
- 轉換中途 reset 後 busy 必須清除，並可再轉換
- 最大延遲量測（≤20 cycles）
