# Architecture — 8-bit SAR ADC 數位控制器（SAR logic）

# 8‑bit SAR ADC 數位控制器 Architecture Document  
**IP 名稱**：`sar_ctrl`  
**設計單位**：IC 設計部 – 數位子系統組  
**PDK**：SkyWater 130 nm (sky130A)  
**時脈**：20 ns (50 MHz)  
**文件版本**：v1.0 – 2026‑12‑19  

---

## 1. 系統框圖  

```mermaid
graph LR
    A[clk / rst_n] --> B[sar_ctrl]
    B --> C[Comparator (cmp)]
    B --> D[Capacitive DAC (dac[7:0])]
    B --> E[Result Register (result[7:0])]
    B --> F[Control Flags (busy, done)]
    C --> B
    D --> B
```

* **SAR Logic (`sar_ctrl`)** – 本文件的核心，產生 `dac` 試探碼、控制 `busy/done`、以及最終 `result`。  
* **Comparator** – 外部模擬比較器，輸出 `cmp`（1 表示 `Vin ≥ Vdac`）。  
* **Capacitive DAC** – 8‑bit電容陣列，由 `sar_ctrl` 直接驅動 `dac`。  
* **取樣開關** – 於外部實作，於 `start` 觸發時將 `Vin` 取樣至比較器輸入。  

---

## 2. SAR FSM  

### 2.1 狀態圖  

```mermaid
stateDiagram-v2
    [*] --> IDLE : rst_n=0 / start=0
    IDLE --> SET_MSB : start=1
    SET_MSB --> SETTLE : 
    SETTLE --> SAMPLE : settle_done=1
    SAMPLE --> UPDATE : cmp_valid=1
    UPDATE --> SETTLE : bit>0
    UPDATE --> DONE : bit==0
    DONE --> IDLE : done_pulse
    IDLE --> IDLE : rst_n=0
    SET_MSB --> IDLE : rst_n=0
    SETTLE --> IDLE : rst_n=0
    SAMPLE --> IDLE : rst_n=0
    UPDATE --> IDLE : rst_n=0
```

### 2.2 狀態轉移表  

| 當前狀態 | 輸入條件                               | 下一狀態 | 輸出/內部動作                                    |
|----------|----------------------------------------|----------|---------------------------------------------------|
| **IDLE** | `rst_n = 0`                            | IDLE     | `busy←0, done←0, dac←0, result←0`                |
|          | `rst_n = 1` & `start = 1`              | SET_MSB  | `busy←1, bit_cnt←7, dac←8'h80`                    |
|          | 其他                                   | IDLE     | 保持 `busy=0`                                    |
| **SET_MSB** | 任意                                 | SETTLE   | `settle_cnt←1`（1 個時鐘）                        |
| **SETTLE** | `settle_cnt = 0`                       | SAMPLE   | 無                                                |
|          | `settle_cnt > 0`                       | SETTLE   | `settle_cnt←settle_cnt-1`                         |
| **SAMPLE**| `cmp` 已有效（1 個時鐘）               | UPDATE   | 依 `cmp` 更新 `dac` 第 `bit_cnt` 位元             |
| **UPDATE**| `bit_cnt > 0`                          | SETTLE   | `bit_cnt←bit_cnt-1`、`settle_cnt←1`               |
|          | `bit_cnt = 0`                          | DONE     | `result←dac`、`done←1` (1‑cycle pulse)            |
| **DONE** | 任意                                   | IDLE     | `busy←0, done←0` (pulse 已送出)                  |

* **settle_cnt** 為 1，符合「每個 bit 先經 1 個 settle cycle」的規範。  
* **bit_cnt** 從 7 (MSB) 下降至 0 (LSB)。  

---

## 3. 資料路徑與 Critical Path  

### 3.1 資料路徑概述  

```
clk ──► sar_ctrl (FSM) ──► dac[7:0] ──► Capacitive DAC ──► Comparator ──► cmp ──► sar_ctrl
```

* **FSM → dac**：在 `UPDATE` 狀態，根據 `cmp` 產生 `dac` 的位元翻轉或保持。此路徑僅為 1‑bit MUX + 寄存器寫入。  
* **dac → Comparator**：電容式 DAC 產生模擬電壓，經取樣開關送至比較器。此為模擬路徑，非 RTL 計時考量。  
* **Comparator → cmp**：外部模擬元件，假設 1‑ns 延遲（在 20 ns 時鐘內可視為同步）。  

### 3.2 Critical Path (RTL)  

| 起點          | 終點          | 主要元件                     | 預估延遲 (typ) |
|---------------|---------------|------------------------------|----------------|
| FSM state register (rising edge) | `dac` register write | D‑FF + 1‑bit MUX (bit update) | ≈ 0.8 ns |
| `dac` register → comparator input (模擬) | `cmp` capture (next rising edge) | DAC settle + comparator propagation | ≈ 5 ns (模擬) |
| `cmp` → FSM next state logic | FSM state register | combinational decode | ≈ 0.6 ns |

**RTL Critical Path** 為 **≈ 1.4 ns**，遠低於 20 ns 時鐘週期，滿足時序裕度。  

---

## 4. 時脈 / Reset 策略  

| 信號 | 類型 | 說明 |
|------|------|------|
| `clk` | 正向觸發時鐘 | 50 MHz，週期 20 ns |
| `rst_n` | **非同步低有效** reset | 任何時刻拉低即刻將 FSM 及所有暫存器回到 `IDLE` 狀態；同步釋放後，下一個上升沿進入 `IDLE`。 |
| `start` | 1‑cycle 脈衝 | 必須在 `idle` 時才被接受；若在 `busy` 期間出現，會被忽略。 |

**Reset 影響**  
* `busy←0, done←0, dac←0, result←0, state←IDLE` 於 `rst_n` 下降沿立即完成。  
* 任何正在進行的 settle / sample 週期會被中斷，保證系統可在任意時刻安全復位。  

---

## 5. 功耗與面積考量  

| 項目 | 估算方式 | 估算結果 (typ) |
|------|----------|----------------|
| **靜態功耗** | Sky130 標準單元漏電流 (≈ 0.5 µA/MOS) × 2000 個單元 | ≈ 1 µW |
| **動態功耗** | `P_dyn = α·C·V²·f`，α≈0.5 (平均切換因子)，C≈30 fF/bit (寄存器+MUX)，Vdd=1.2 V，f=50 MHz | ≈ 0.54 mW |
| **總功耗** | 靜態 + 動態 | ≈ 0.55 mW |
| **面積** | 標準單元平均 0.02 µm²/門，估計 1800 門 | ≈ 36 µm² |
| **功耗/面積比** | 0.55 mW / 36 µm² | ≈ 15 µW/µm² |

* 以上數值均以 **typical** PDK 參數計算，**待確認**（實際佈局後需使用 PEX/RC extraction）。  

---

## 6. 可測試性 (DFT) 考量  

| DFT 功能 | 實作方式 | 目的 |
|----------|----------|------|
| **Scan Chain** | 為所有寄存器（state, bit_cnt, settle_cnt, dac, result, busy, done）加入 `scan_in/scan_out` 端口，使用 `scan_enable` 控制。 | 允許全序列掃描測試，覆蓋 100 % 觸發點。 |
| **Built‑In Self‑Test (BIST) 模式** | 透過額外 `bist_en` 端口，內建 8‑bit線性掃描產生 `start` 並檢查 `result` 是否等於預期碼表。 | 在晶片測試階段快速驗證 SAR 控制器功能。 |
| **觀測點 (OBS)** | 在 `dac`、`result`、`busy`、`done` 旁加入可選的 `obs_*` 端口，僅在 DFT 版位時啟用。 | 方便晶片測試時的波形捕捉。 |
| **Clock Gating** | 於 `idle` 時關閉 `clk` 供給 FSM（使用 `clk_en`
