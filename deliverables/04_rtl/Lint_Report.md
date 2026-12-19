# Lint Report（Verilator --lint-only -Wall）

- 最終使用的 RTL：**參考 RTL（LLM 版本未通過，fallback）**
- errors: 0，warnings: 0（無）

## 嘗試紀錄
- attempt 1: lint errors=0 warnings=0；黃金 TB=FAIL {'codes_tested': 257, 'mismatches': 257, 'latency_cycles': 65}
- attempt 1 失敗原因： ⏎ TIMEOUT vin=240 ⏎ TIMEOUT vin=241 ⏎ TIMEOUT vin=242 ⏎ TIMEOUT vin=243 ⏎ TIMEOUT vin=244 ⏎ TIMEOUT vin=245 ⏎ TIMEOUT vin=246 ⏎ TIMEOUT vin=247 ⏎ TIMEOUT vin=248 ⏎ TIMEOUT vin=249 ⏎ TIMEOUT vin=250 ⏎ TIMEOUT vin=251 ⏎ TIMEOUT vin=252 ⏎ TIMEOUT vin=253 ⏎ TIMEOUT vin=254 ⏎ TIMEOUT vin=255 ⏎ TIMEOUT vin=200 ⏎ RESULT codes_tested = 257 ⏎ RESULT mismatches = 257 ⏎ RESULT latency_cycles = 65 ⏎ tb_golden.sv:40: $finish called at 172300000 (1ps)
- attempt 2: lint errors=1 warnings=1；黃金 TB=FAIL {}
- attempt 2 失敗原因：               : ... note: In instance 'sar_ctrl' ⏎    21 |     reg       settle_phase;      ⏎       |               ^~~~~~~~~~~~ ⏎                        ... For warning description see https://verilator.org/warn/UNUSEDSIGNAL?v=5.020 ⏎                        ... Use "/* verilator lint_off UNUSEDSIGNAL */" and lint_on around source to disable this message. ⏎ %Error: Exiting due to 1 warning(s) ⏎  ⏎ lint 有 error
- attempt 3: lint errors=2 warnings=4；黃金 TB=FAIL {}
- attempt 3 失敗原因：zable: Circular combinational logic: 'sar_ctrl.bit_ptr' ⏎    18 |     reg [2:0] bit_ptr;            ⏎       |               ^~~~~~~ ⏎                     sar_ctrl.v:18:15:      Example path: sar_ctrl.bit_ptr ⏎                     sar_ctrl.v:45:5:      Example path: ALWAYS ⏎                     sar_ctrl.v:18:15:      Example path: sar_ctrl.bit_ptr ⏎ %Error: Exiting due to 1 error(s), 4 warning(s) ⏎  ⏎ lint 有 error

## 原始輸出
```
(無輸出＝乾淨)
```
