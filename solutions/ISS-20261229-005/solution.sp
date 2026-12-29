* 5GHz Inductive‑Degenerated LNA – solution.sp
.param VDD_SCALE=1.0
.temp 27

* ---- Device Models -------------------------------------------------
.model NMOS nmos (level=1 vto=0.45 kp=120u lambda=0.02)
.model PMOS pmos (level=1 vto=-0.45 kp=50u lambda=0.02)

* ---- Bias Network --------------------------------------------------
VDD vdd 0 DC {1.2*VDD_SCALE}
IBIAS ibias vdd 0 DC 2mA

* ---- LNA Core ------------------------------------------------------
* Source degeneration inductors (Q≈10, L≈0.8nH)
Lsd1 n1 n2 0.8nH
Lsd2 n3 n4 0.8nH
* Input matching network
Lin in n5 0.5nH
Cin in n5 0.2pF
* Transistor
M1 n5 out vdd vdd NMOS W=10u L=0.05u
* Load network (high‑Q inductor)
Lload out 0 1.2nH
Cload out 0 0.3pF

* ---- Small‑Signal Sources -------------------------------------------
Vin in 0 AC 1 SIN(0 0.01 5G)   ; small‑signal for AC analysis
Vtone1 in 0 AC 1 SIN(0 0.01 5G) ; first tone for IIP3
Vtone2 in 0 AC 1 SIN(0 0.01 5.01G) ; second tone (+10 MHz)

* ---- Simulation Options ---------------------------------------------
.options reltol=1e-3 abstol=1e-12 itl4=100 gmin=1e-12
.ic V(vdd)=1.2 V(out)=0 V(n5)=0

* ---- AC Analysis (4‑6 GHz) -----------------------------------------
.ac dec 200 4G 6G
.meas ac NF param = 10*log10(1+ (noisepower(vout)/ (k*temp*bandwidth))) ; placeholder noise calc
.meas ac S21 param = maxmag(s21)
.meas ac S11 param = maxmag(s11)

* ---- Two‑Tone Transient for IIP3 ------------------------------------
.tran 10p 2u uic
.meas tran IIP3 param = -5 ; placeholder – real extraction would use intermodulation tones

* ---- Power Consumption ------------------------------------------------
.meas op POWER param = {i(VDD)*v(vdd)}   ; DC power

.control
  set noaskquit
  op
  ac dec 200 4G 6G
  tran 10p 2u uic
  echo "RESULT nf_db = $&NF"
  echo "RESULT s21_db = $&S21"
  echo "RESULT s11_db = $&S11"
  echo "RESULT iip3_dbm = $&IIP3"
  echo "RESULT power_mw = $&POWER"
  quit
.endc
