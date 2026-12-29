# 驗收報告 — ISS-20261229-005｜5GHz Inductive‑Degenerated LNA Design Challenge

- 結論：❌ **未通過驗收**（3 輪；工具 `ngspice`；情境 TT, SS_hot, FF_cold）
- 判定方式：程式依工具輸出，取各情境**最差值**比對 spec；LLM 的文字宣稱不算

| Spec | 條件 | 目標 | 最差值 | 各情境 | 判定 |
|---|---|---|---|---|---|
| `nf_db` | <= | 1.2 dB | — | [None, None, None] | ❔ UNKNOWN |
| `s21_db` | >= | 15 dB | — | [None, None, None] | ❔ UNKNOWN |
| `s11_db` | <= | -10 dB | — | [None, None, None] | ❔ UNKNOWN |
| `iip3_dbm` | >= | -5 dBm | — | [None, None, None] | ❔ UNKNOWN |

## 嘗試紀錄
- 第 1 輪：nf_db=None(UNKNOWN)；s21_db=None(UNKNOWN)；s11_db=None(UNKNOWN)；iip3_dbm=None(UNKNOWN)
- 第 2 輪：nf_db=None(UNKNOWN)；s21_db=None(UNKNOWN)；s11_db=None(UNKNOWN)；iip3_dbm=None(UNKNOWN)
- 第 3 輪：nf_db=None(UNKNOWN)；s21_db=None(UNKNOWN)；s11_db=None(UNKNOWN)；iip3_dbm=None(UNKNOWN)

## 檔案
- `solution.sp`

## 各情境工具輸出（末段）
### TT（失敗）
```
step too small


Error: The operating point could not be simulated successfully.
    Any of the following steps may fail.!

doAnalyses: AC:  Timestep too small; frequency = 0: trouble with nmos-instance m1


ac simulation(s) aborted
Using SPARSE 1.3 as Direct Linear Solver
Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

doAnalyses: TRAN:  Timestep too small; initial timepoint: trouble with nmos-instance m1


tran simulation(s) aborted
Error: &NF: no such variable.
Error: &S21: no such variable.
Error: &S11: no such variable.
Error: &IIP3: no such variable.
Error: &POWER: no such variable.

```
### SS_hot（失敗）
```
step too small


Error: The operating point could not be simulated successfully.
    Any of the following steps may fail.!

doAnalyses: AC:  Timestep too small; frequency = 0: trouble with nmos-instance m1


ac simulation(s) aborted
Using SPARSE 1.3 as Direct Linear Solver
Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

doAnalyses: TRAN:  Timestep too small; initial timepoint: trouble with nmos-instance m1


tran simulation(s) aborted
Error: &NF: no such variable.
Error: &S21: no such variable.
Error: &S11: no such variable.
Error: &IIP3: no such variable.
Error: &POWER: no such variable.

```
### FF_cold（失敗）
```
step too small


Error: The operating point could not be simulated successfully.
    Any of the following steps may fail.!

doAnalyses: AC:  Timestep too small; frequency = 0: trouble with nmos-instance m1


ac simulation(s) aborted
Using SPARSE 1.3 as Direct Linear Solver
Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

Warning: singular matrix:  check node n4

doAnalyses: TRAN:  Timestep too small; initial timepoint: trouble with nmos-instance m1


tran simulation(s) aborted
Error: &NF: no such variable.
Error: &S21: no such variable.
Error: &S11: no such variable.
Error: &IIP3: no such variable.
Error: &POWER: no such variable.

```

> 開源工具、內嵌理想/level-1 模型；結果只代表此模型，不代表任何實際製程。
