# Architecture — 8-bit SAR ADC 數位控制器（SAR logic）

# 8‑bit SAR ADC 數位控制器 Architecture Document  
*module*: `sar_ctrl`  
*PDK*: **sky130A**  
*時脈*: 20 ns (50 MHz)  

---

## 1. 系統框圖  

```mermaid
graph LR
    subgraph TOP[8‑bit SAR ADC]
        S[SAR 控制器 (sar_ctrl)] -->|DAC code| D[電容式 DAC]
        S -->|比較位元| C[比較器]
        S -->|取樣開關控制| SW[取樣開關]
        C -->|cmp| S
        D -->|Vdac| C
        SW -->|Vin| C
    end
```

* **SAR 控制器**：產生逐位元的 `dac` 試探碼、管理 FSM、產生 `busy/done/result`。  
* **比較器**：單端輸入 `Vin` 與 `Vdac`，輸出 `cmp` (1 = Vin ≥ Vdac)。  
* **電容式 DAC**：8‑bit binary weighted電容陣列，接受 `dac[7:0]`，產生 `Vdac`。  
* **取樣開關**：在 `start` 之後開啟，將 `Vin` 取樣至比較器的輸入端。  

---

## 2. SAR FSM  

### 2‑1. 狀態圖  

```mermaid
stateDiagram-v2
    [*] --> IDLE : rst_n=0 / start=0
    IDLE --> SETTLE0 : start=1
    SETTLE0 --> BIT7 : settle_done
    BIT7 --> BIT6 : next_bit
    BIT6 --> BIT5 : next_bit
    BIT5 --> BIT4 : next_bit
    BIT4 --> BIT3 : next_bit
    BIT3 --> BIT2 : next_bit
    BIT2 --> BIT1 : next_bit
    BIT1 --> BIT0 : next_bit
    BIT0 --> DONE : last_bit
    DONE --> IDLE : done_pulse
    IDLE --> IDLE : rst_n=0
    SETTLE0 --> IDLE : rst_n=0
    BIT* --> IDLE : rst_n=0
    DONE --> IDLE : rst_n=0
```

* `SETTLE0` 為 **MSB 置位後的 1‑cycle settle**。  
* `BITn` (n=7…0) 包含 **settle** + **比較決策** 兩個週期：  
  * 第 1 週期：保持先前 `dac`，等待 `cmp` 穩定。  
  * 第 2 週期：根據 `cmp` 決定保留或清除該位元，並產生下一位的試探碼。  

### 2‑2. 狀態轉移表  

| 當前狀態 | `rst_n` | `start` | `cmp` | 下一狀態 | 輸出 (busy, dac, done) |
|----------|---------|---------|------|----------|------------------------|
| IDLE     | 0       | X       | X    | IDLE     | busy=0, done=0 |
| IDLE     | 1       | 0       | X    | IDLE     | busy=0, done=0 |
| IDLE     | 1       | 1       | X    | SETTLE0  | busy=1, dac=8'h80 |
| SETTLE0  | 0       | X       | X    | IDLE     | busy=0 |
| SETTLE0  | 1       | X       | X    | BIT7     | busy=1 |
| BIT7…BIT1| 0       | X       | X    | IDLE     | busy=0 |
| BITn    | 1       | X       | 0/1  | (n‑1)    | 更新 `dac[n]`，保留/清除 |
| BIT0    | 1       | X       | 0/1  | DONE     | result←dac, done←1 |
| DONE    | 1       | X       | X    | IDLE     | busy←0, done←0 (1‑cycle) |

> **備註**：`X` 表示不關心的值。  

---

## 3. 資料路徑與 Critical Path 預期  

| 元件 | 功能 | 估計延遲 (ns) | 註記 |
|------|------|---------------|------|
| Flip‑Flop (FF) | 時脈邊緣捕獲 `cmp`、`start`、`rst_n` | 0.5 | sky130 standard cell |
| Comparator | Vin vs Vdac | 2.0 | 典型 1‑bit comparator |
| DAC settle (電容陣列) | 產生 Vdac | 1.0 | 取樣開關 + 電容充放電 |
| MUX / 位元更新邏輯 | `dac[n] ← dac[n] | cmp` | 0.8 | 组合逻辑 |
| **Critical Path** (BITn → BITn‑1) | FF → Comparator → DAC settle → 更新邏輯 → FF | **≈ 4.3 ns** | 小於 20 ns 時脈寬裕 |

*整個轉換最多 2 cycles/bit + 1 cycle settle for MSB = 2×8+1 = 17 cycles，符合 ≤20 cycles 的規格。*  

---

## 4. 時脈 / Reset 策略  

| 項目 | 描述 |
|------|------|
| **時脈** | 單一 50 MHz (20 ns) 全域時脈 `clk`，所有 FF 同步於正緣。 |
| **非同步 Reset** | `rst_n` 為低有效非同步 Reset，直接驅動所有 FF 的 reset 端。復位後立即進入 `IDLE`，`busy=0, done=0, dac=0`. |
| **Reset 抑制** | 若在 `BITn` 階段收到 `rst_n=0`，FSM 立即跳回 `IDLE`，先前的 `dac` 內容被清除，避免半完成的結果被輸出。 |
| **時脈門控** | 為降低功耗，`clk_en` 只在 `busy=1` 時啟動；在 `IDLE` 時關閉（使用 sky130 的時脈閘 cell）。 |

---

## 5. 功耗與面積考量  

| 項目 | 估算方式 | 估算結果 | 備註 |
|------|----------|----------|------|
| **動態功耗** | `P_dyn = α·C·Vdd²·f`，α≈0.5 (平均 50% 活躍)，C≈30 fF (所有 flip‑flop + combinational)，Vdd=1.8 V，f=50 MHz | **≈ 81 µW** | 以 sky130 標準單元為基礎，實測需 **待確認** |
| **靜態功耗** | 標準單元漏電流 ≈ 1 µA @1.8 V | **≈ 1.8 µW** | 待確認 |
| **總功耗** | 動態 + 靜態 | **≈ 83 µW** | 低功耗目標 |
| **邏輯面積** | 估算 2000 個 6‑T 標準單元，單元平均 0.01 mm² | **≈ 0.02 mm²** | 包含 scan chain |
| **DAC 陣列面積** | 8‑bit binary weighted capacitor，Cunit≈0.5 fF，金屬層佈局 ≈0.03 mm² | **≈ 0.03 mm²** | 待確認 |
| **總芯片佔用** | **≈ 0.05 mm²** |  | 佔用 sky130 典型 1 mm² macro 的 5% |

---

## 6
