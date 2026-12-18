# Test Plan

# 8‑bit SAR ADC 數位控制器 **sar_ctrl** 測試計畫 (Test Plan)  
**平台**：SkyWater 130 nm PDK (sky130A)  
**時脈**：20 ns (50 MHz)  
**設計限制**：僅使用 Verilog‑2001 可合成子集（無 `initial`、`#delay`、`$` 系統任務）  

---

## 1. 驗證目標 (Verification Objectives)

| # | 目標說明 | 依據需求 (REQ) |
|---|----------|----------------|
| V1 | **功能正確性**：在任意 Vin (0‒255) 時，`result` 必須等於 Vin 的二進位碼。 | REQ‑FUNC‑001 |
| V2 | **時序限制**：從 `start` 觸發到 `done` 拉高的週期數 ≤ 20 clk。 | REQ‑TIM‑001 |
| V3 | **重置行為**：非同步低有效 `rst_n` 在任意轉換階段能即時終止並回到 idle (`busy=0、done=0`)。 | REQ‑RST‑001 |
| V4 | **控制訊號完整性**：`busy`、`done`、`dac`、`result` 必須在規定的時脈邊緣更新，且不產生毛刺。 | REQ‑SIG‑001 |
| V5 | **資源與可合成性**：所有 RTL 必須符合 Verilog‑2001 合成子集，無非法語法。 | REQ‑CODE‑001 |

---

## 2. 測試項目表 (Test Matrix)

| Test ID | 對應 REQ | 測試方法 (Method) | 通過準則 (Pass Criteria) |
|---------|----------|-------------------|--------------------------|
| **T01** | REQ‑FUNC‑001 | **全 256 碼掃描**：使用黃金 testbench 產生 0‒255 的 `start` pulse，對每個 Vin 設定相同的 `cmp` 參考序列（根據理想 Vin），檢查 `result` 是否等於 Vin。 | `result == Vin` 於每一次 `done` 週期皆成立。 |
| **T02** | REQ‑TIM‑001 | **單次轉換延遲測量**：在 `start` 後使用 `monitor` 觀測 `done` 上升沿與 `start` 脈衝的時序差。 | 差值 ≤ 20 clk (≤ 400 ns)。 |
| **T03** | REQ‑RST‑001 | **中途 Reset**：在 8‑bit 轉換的第 3、5、7 個 bit 階段同時送出 `rst_n=0`，之後釋放 (`rst_n=1`)。檢查 `busy`、`done`、`result` 皆回到 0，且 `dac` 重新回到 X (待確認)。 | `busy==0 && done==0` 於 reset 後的下一個正邊緣成立。 |
| **T04** | REQ‑SIG‑001 | **毛刺檢查**：對 `busy`、`done`、`dac`、`result` 使用 `assert` 於每個時脈正緣檢測多重上升/下降 (toggle >1) 之異常。 | 在 1 µs 觀測窗口內，任一訊號的 toggle 數 ≤ 1。 |
| **T05** | REQ‑FUNC‑001、REQ‑TIM‑001 | **連續轉換**：在 `done` 產生後立即送出下一個 `start` pulse，持續 1000 次。檢查 `result` 正確且每次延遲 ≤ 20 clk。 | 所有 1000 次均滿足 V1、V2。 |
| **T06** | REQ‑CODE‑001 | **合成檢查**：使用 Synopsys Design Compiler (或 open‑source Yosys) 進行 RTL 合成，產生 netlist，檢查無 `initial`、`#`、`$` 之語法警告。 | 合成成功且報告 `0` syntax error。 |
| **T07** | REQ‑FUNC‑001 | **隨機 Vin + 隨機 cmp**：使用 pseudo‑random generator 產生 256 次隨機 Vin，對應產生 `cmp` 序列，驗證 `result` 正確。 | 100% 正確率。 |
| **T08** | REQ‑RST‑001 | **Reset 期間的 busy 觀測**：在 `busy=1` 時持續保持 `rst_n=0` 超過 5 個 clk，確認 `busy` 立即降為 0，且不產生 `done` 脈衝。 | `busy` 於 reset 下降的同一 clk 變為 0，`done` 不產生。 |

> **說明**  
> - 所有測試均以 **SystemVerilog testbench**（可合成的 Verilog‑2001 子集）實作，使用 `assert`、`cover` 產生 coverage 報告。  
> - `cmp` 參考序列由模型 `cmp_ref = (Vin >= dac_guess)` 於每個 settle cycle產生，確保 golden testbench 與 DUT 行為一致。  

---

## 3. 覆蓋率目標 (Coverage Goals)

| Coverage 類型 | 目標值 | 產生方式 |
|--------------|--------|----------|
| **Line Coverage** | ≥ 98 % | 透過全 256 碼掃描 + 隨機測試，覆蓋所有 `if/else` 分支。 |
| **Toggle Coverage** | ≥ 95 % (每個 reg/wire 至少一次 0→1、1→0) | 由 T01‑T05 產生的波形保證每個位元在 `dac`、`busy`、`done`、`result` 上皆切換。 |
| **FSM (State‑Machine) Coverage** | 100 % (Idle → Busy → Done → Idle) | 透過 T01、T03、T05、T08，分別觸發每條轉移。 |
| **Assertion Coverage** | 100 % (所有 `assert` 必須被觸發) | 每個功能需求皆有對應 `assert`，在測試中皆被驗證。 |

> **備註**：若合成後的 netlist 產生額外的 latch/optimisation，需在後續迭代中補足相應的 toggle/line coverage，目標仍維持上述比例。

---

## 4. 回歸策略 (Regression Strategy)

| 階段 | 觸發條件 | 執行內容 | 預期結果 |
|------|----------|----------|----------|
| **R1 – 基礎功能回歸** | 每次 RTL 改版 (commit) | 執行 T01、T02、T06。 | 全部通過 → 允許合併。 |
| **R2 – 變更影響回歸** | 新增/修改 `start`、`rst_n`、`cmp` 相關邏輯 | 執行完整測試集 T01‑T08。 | 所有測試通過且 coverage ≥ 目標。 |
| **R3 – 性能回歸** | 時脈或時序參數變更 (如 15 ns、25 ns) | 執行 T02、T05，特別關注延遲 ≤ 20 clk。 | 若延遲超過上限，回報失敗。 |
| **R4 – 長期穩定性** | 每日 CI (GitLab CI / Jenkins) | 執行 T05 (1000 連續轉換) + coverage 報告。 | 無錯誤、coverage 不下降。 |

- **自動化**：所有測試以 `make run_<testID>` 形式包裝，CI pipeline 產生 JUnit XML 與 coverage HTML。  
- **門檻**：

## 黃金 Testbench（人工撰寫，非 LLM）
- 全 256 個 vin 碼逐一轉換並比對 result
- 連續轉換（back-to-back）
- 轉換中途 reset 後 busy 必須清除，並可再轉換
- 最大延遲量測（≤20 cycles）
