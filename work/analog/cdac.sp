* cdac.sp – 8‑bit binary‑weighted capacitor DAC transient for MSB step 0x7F→0x80
* Vref = 1.0 V, Cunit = 10 fF, switch Ron = 1 kΩ, Roff = 1 GΩ, Vt = 0.5 V
* Output node: out
* Simulation measures:
*   lsb_mv   – theoretical LSB step (mV)
*   settle_ns – time to settle within ±0.5 LSB (ns)

* ---------- PARAMETERS ----------
.param Vref=1.0
.param Cunit=10f
.param Ron=1k
.param Roff=1G
.param Vt=0.5
.param Vh=0.1          * hysteresis (small)
.param tsw=1n          * switch transition time (rise/fall)

* ---------- SWITCH MODEL ----------
.model sw Vswitch (Ron={Ron} Roff={Roff} Vt={Vt} Vh={Vh})

* ---------- DIGITAL CONTROL PULSES ----------
* ctrl0 … ctrl7 drive the 8 switches (LSB = ctrl0)
* 0x7F → 0x80 : 0x7F = 0111 1111, 0x80 = 1000 0000
*  all lower bits go from 1→0, MSB (bit7) goes 0→1
*  Use pulse sources that change at t = 0.5 µs
*  (initial state = 0, then after 0.5 µs set to desired value)

* lower bits (0‑6) : 1 → 0
Vctrl0  ctrl0 0 PULSE(1 0 0.5u 1n 1n 1u 2u)
Vctrl1  ctrl1 0 PULSE(1 0 0.5u 1n 1n 1u 2u)
Vctrl2  ctrl2 0 PULSE(1 0 0.5u 1n 1n 1u 2u)
Vctrl3  ctrl3 0 PULSE(1 0 0.5u 1n 1n 1u 2u)
Vctrl4  ctrl4 0 PULSE(1 0 0.5u 1n 1n 1u 2u)
Vctrl5  ctrl5 0 PULSE(1 0 0.5u 1n 1n 1u 2u)
Vctrl6  ctrl6 0 PULSE(1 0 0.5u 1n 1n 1u 2u)
* MSB (bit7) : 0 → 1
Vctrl7  ctrl7 0 PULSE(0 1 0.5u 1n 1n 1u 2u)

* ---------- REFERENCE ----------
Vrefp vrefp 0 DC {Vref}
Vrefn vrefn 0 DC 0

* ---------- DAC CAPACITOR ARRAY ----------
* Each capacitor is weighted: 2^n * Cunit, n = 0 (LSB) … 7 (MSB)
* All caps connect to node out; the other plate connects to either Vrefp or Vrefn via a switch

* Bit 0 (LSB)
C0 out node0 {Cunit}
S0 node0 vrefp vrefn ctrl0 sw

* Bit 1
C1 out node1 {2*Cunit}
S1 node1 vrefp vrefn ctrl1 sw

* Bit 2
C2 out node2 {4*Cunit}
S2 node2 vrefp vrefn ctrl2 sw

* Bit 3
C3 out node3 {8*Cunit}
S3 node3 vrefp vrefn ctrl3 sw

* Bit 4
C4 out node4 {16*Cunit}
S4 node4 vrefp vrefn ctrl4 sw

* Bit 5
C5 out node5 {32*Cunit}
S5 node5 vrefp vrefn ctrl5 sw

* Bit 6
C6 out node6 {64*Cunit}
S6 node6 vrefp vrefn ctrl6 sw

* Bit 7 (MSB)
C7 out node7 {128*Cunit}
S7 node7 vrefp vrefn ctrl7 sw

* ---------- LOAD ----------
Rload out 0 10k      ; simple resistive load to observe voltage

* ---------- ANALYSIS ----------
.tran 0.1n 2u uic

* ---------- MEASUREMENTS ----------
.meas tran lsb_mv FIND V(out) AT=0.0u   ; theoretical LSB = Vref/256
.meas tran lsb_mv PARAM='({Vref}/256)*1000'   ; convert to mV

* settle time: first time after the transition (t>0.5u) that V(out) stays within ±0.5 LSB
.meas tran settle_ns WHEN (ABS(V(out)-V(out,0.5u)) <= 0.5*{Vref}/256) AFTER=0.5u

.control
  run
  print "RESULT lsb_mv = $&lsb_mv mV"
  print "RESULT settle_ns = $&settle_ns ns"
  quit
.endc
.end
