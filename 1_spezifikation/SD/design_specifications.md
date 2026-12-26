# Design Specifications – PWM-Generator

SD, Entwurf zur Freigabe. Eine Clock-Domain mit 50 MHz. Schnittstellen gemäss SD-CD, SD-DFD0 und SD-DD.

## DS-01 – reset_sync

Ports: clk, reset_n (in); rst (out), jeweils std_ulogic.

Zwei Flipflops werden bei reset_n = 0 asynchron auf 1 gesetzt. Bei jeder steigenden clk-Flanke wird 0 in die erste Stufe und der bisherige Wert der ersten Stufe in die zweite übernommen. rst ist der Ausgang der zweiten Stufe. Damit erfolgt die Aktivierung asynchron und die Freigabe nach zwei steigenden Flanken. Synchronisiererstufen als solche kennzeichnen und Timing prüfen.

## DS-02 – input_ctrl

Ports gemäss SD-DD: clk, rst, duty_set, freq_sel, apply_n; duty_req, freq_req, apply_req.

- Zwei Synchronisiererstufen je Schalterbit und KEY0. Schalter vor Betätigung stabil einstellen.
- Reset: Request-Daten 0, apply_req = 0, armed = 0. Synchronisiererpipeline zunächst zwei Takte füllen; danach erst einen gültigen losgelassenen KEY0 akzeptieren (armed = 1).
- Bei synchronisiertem KEY0 = 0 und armed = 1: duty_req = min(100, konvertierter duty_set); freq_req = konvertierter freq_sel; apply_req = 1; armed = 0.
- Sonst apply_req = 0; Request-Daten halten. Erst bei synchronisiertem KEY0 = 1 erneut scharf schalten.
- Hardwareentprellung gemäss Manual; keine zusätzliche Entprellung in Basisversion. Hardwaretest auf Mehrfachauslösung.
- pwm_core liest die stabilen Request-Daten am nächsten Takt mit apply_req = 1.

## DS-03 – pwm_core

Ports: clk, rst, duty_req, freq_req, apply_req; duty_active, pwm_out. Lokale Datentypen gemäss SD-DD.

Frequenzcode 0/1/2/3: step_ticks = 500000/50000/5000/500. Jeder Abschnitt dauert exakt step_ticks Takte; 100 Abschnitte pro Periode.

Reset asynchron: tick_cnt, phase_cnt, duty_active, freq_active, duty_pending, freq_pending, pending_valid, pwm_out auf 0. step_ticks wird aus freq_active abgeleitet.

An jeder steigenden Flanke:

1. Endbedingungen aus dem aktuellen Zustand bestimmen: step_end = tick_cnt = step_ticks - 1; period_end = step_end und phase_cnt = 99.
2. Folgezustand der Zähler: ohne step_end tick_cnt erhöhen; mit step_end tick_cnt = 0, phase_cnt erhöhen bzw. bei period_end auf 0 setzen.
3. Bei period_end: falls apply_req = 1, Request direkt aktivieren; sonst falls pending_valid = 1, Pending-Satz aktivieren; sonst aktive Werte halten. pending_valid löschen. Ausserhalb period_end: bei apply_req = 1 beide Pending-Werte speichern und pending_valid setzen; ansonsten halten.
4. pwm_out registriert aus Folgezustand berechnen: HIGH genau dann, wenn neuer phase_cnt < neues duty_active. Dadurch kein zusätzlicher Taktversatz bei Parametern oder Phase.

Reset hat Vorrang. Periodengrenzen existieren bei 0 und 100 Prozent. Ein Request bezeichnet das Ereignis am Eingang des pwm_core, nicht den mechanischen Tastendruck.

## DS-04 – display_ctrl

Ports: duty_active (natural range 0 to 100); hex_out (std_ulogic_vector(20 downto 0)). Rein kombinatorisch.

Hunderter = 1 bei 100, sonst 0. Rest = duty_active minus 100 bei 100, sonst duty_active. Zehner und Einer aus Rest bestimmen (z.B. feste Vergleiche mit 90,80,...,10 und Subtraktion). Keine variable Division erforderlich. Decoder fuer Segmentbits 6..0 (g..a), active-low:

| Ziffer | Code |
|---|---|
| 0 | 1000000 |
| 1 | 1111001 |
| 2 | 0100100 |
| 3 | 0110000 |
| 4 | 0011001 |
| 5 | 0010010 |
| 6 | 0000010 |
| 7 | 1111000 |
| 8 | 0000000 |
| 9 | 0010000 |

HEX2 -> hex_out(20 downto 14), HEX1 -> (13 downto 7), HEX0 -> (6 downto 0). Führende Nullen anzeigen. Resetwert 000 folgt aus duty_active = 0.

## DS-05 – pwm_top und pwm_pkg

Top-Level Ports exakt gemäss SD-CD. Vier Instanzen gemäss SD-DFD0 verbinden. clk an reset_sync, input_ctrl, pwm_core; rst an input_ctrl und pwm_core; display_ctrl ohne Takt und Reset. Package enthält gemeinsame Subtypen und Frequenzkonstanten. Keine zusätzliche Funktion im Top-Level. Physische Pins und I/O-Standards gemäss SD-CD, Quartus-Konfiguration später.

## Verifikation

- reset_sync: asynchrone Aktivierung, Freigabe nach zwei Flanken.
- input_ctrl: 0, 100, 101, 127; alle Frequenzcodes; gehaltene Taste, Reset mit gedrückter Taste, keine Übernahme allein durch Schalterwechsel.
- pwm_core: alle vier Frequenzen, 0/1/25/50/99/100 Prozent; exakte Taktzahl je Periode und HIGH-Dauer; mehrere Requests, gleichzeitige Grenze, Reset während HIGH und mit Pending-Satz.
- display_ctrl: alle 101 Werte gegen Referenzdecoder vergleichen.
- pwm_top: End-to-End Bedienablauf inkl. Anzeige und Periodengrenze; Hardwaretest, Quartus Timing und Ressourcen separat dokumentieren.

Quellen: eigene SA/SD; Terasic DE10-Lite User Manual V1.7, Kap. 3.2–3.4; FHNW AdvRTL1/2, SA/SD und CDC.
