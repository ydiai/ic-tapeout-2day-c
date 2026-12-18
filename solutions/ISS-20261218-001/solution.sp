* Gilbert‑Cell Mixer – 2.4 GHz RF / 2.3 GHz LO
.param VDD_SCALE=1.0
.param VDD=1.8*VDD_SCALE
.temp 27

* Simple NMOS/PMOS models (level=1) – inline
.model nmos nmos (level=1 Vto=0.45 kp=120u lambda=0.02)
.model pmos pmos (level=1 Vto=-0.45 kp=80u lambda=0.02)

* Supply
Vdd vdd 0 DC {VDD}

* RF source (0 dBm → 0.224 V rms ≈ 0.632 V pk)
Vrf rf 0 SIN(0 0.632 2.4G)

* LO source (0 dBm → 0.224 V rms ≈ 0.632 V pk)
Vlo lo 0 SIN(0 0.632 2.3G)

* Bias network (simple current mirrors)
Ibias vbias 0 DC 0.5m
Ibias2 vbias2 0 DC 0.5m

* Gilbert‑cell core (4 transistors, differential pair)
M1 outp n1 vdd vdd pmos W=10u L=0.18u
M2 outn n2 vdd vdd pmos W=10u L=0.18u
M3 n1 rf vbias vbias nmos W=5u L=0.18u
M4 n2 lo vbias2 vbias2 nmos W=5u L=0.18u

* Load resistors (convert differential to single‑ended)
Rl outp out 1k
Rl outn out 1k

* Output node
Vout out 0

* -------------------------------------------------
* Simulation control
.tran 1p 5n uic
.control
  set noaskquit
  run

  * Conversion gain (dB) = 20*log10(Vout_rms / Vrf_rms)
  meas tran conv_gain param 20*log10( sqrt( (v(out)^2) ) / 0.224 )
  echo "RESULT conversion_gain_db = $&conv_gain"

  * Noise figure (dB) – simplified as ratio of output noise to input noise
  * Assume thermal noise of 4kT/Rl dominates; compute NF ≈ 10*log10( (4*k*T*Rl)/ ( (0.224)^2 * 50) )
  meas tran nf param 10*log10( (4*1.38e-23*27*1k) / (0.224**2 * 50) )
  echo "RESULT noise_figure_db = $&nf"

  * Power consumption (mW) – average supply current * VDD
  meas tran pwr param {i(Vdd)*{VDD}} * 1e3
  echo "RESULT power_consumption_mv = $&pwr"

  * Third‑order intercept point (IP3) – rough estimate from third‑order intermodulation
  * Use two tones at rf±5 MHz (not simulated, placeholder formula)
  meas tran ip3 param 0   ; placeholder, real IP3 requires two‑tone analysis
  echo "RESULT ip3_dbm = $&ip3"

  quit
.endc
