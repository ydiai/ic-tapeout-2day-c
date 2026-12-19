# SPICE Report（ngspice，內嵌理想元件；無 PDK 類比模型）

| 量測 | 規格 | 模擬值 | 判定 |
|---|---|---|---|
| lsb_mv | between [3.7, 4.1] mV | — | UNKNOWN |
| settle_ns | <= 20 ns | — | UNKNOWN |

## ngspice log（末段）
```

Note: No compatibility mode selected!


Circuit: * cdac.sp – 8‑bit binary‑weighted capacitor dac transient for msb step 0x7f→0x80

warning, model type mismatch in line
    s0 node0 vrefp vrefn ctrl0 sw
warning, model type mismatch in line
    s1 node1 vrefp vrefn ctrl1 sw
warning, model type mismatch in line
    s2 node2 vrefp vrefn ctrl2 sw
warning, model type mismatch in line
    s3 node3 vrefp vrefn ctrl3 sw
warning, model type mismatch in line
    s4 node4 vrefp vrefn ctrl4 sw
warning, model type mismatch in line
    s5 node5 vrefp vrefn ctrl5 sw
warning, model type mismatch in line
    s6 node6 vrefp vrefn ctrl6 sw
warning, model type mismatch in line
    s7 node7 vrefp vrefn ctrl7 sw
Netlist line no. 14:
Undefined parameter [hysteresis]
Netlist line no. 14:
 Expression err: 0.1 * hysteresis (small)
Netlist line no. 14:
 Formula() error.
      |.param vh=0.1 * hysteresis (small)| : |vh|=|0.1 * hysteresis (small)|
Netlist line no. 15:
Undefined parameter [switch]
Netlist line no. 15:
 Expression err: 1n * switch transition time (rise/fall)
Netlist line no. 15:
 Formula() error.
      |.param tsw=1n * switch transition time (rise/fall)| : |tsw|=|1n * switch transition time (rise/fall)|
Netlist line no. 18:
Undefined parameter [vh]
Netlist line no. 18:
Cannot compute substitute

ERROR: fatal error in ngspice, exit(1)

```

> 判定由程式依 ngspice 輸出計算；此為行為/理想元件層級，不代表任何製程。
