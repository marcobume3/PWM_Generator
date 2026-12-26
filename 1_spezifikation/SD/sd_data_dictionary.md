# SD-Data Dictionary – PWM-Generator

Ebene: SD-DFD0, pwm_top. Alle Signalnamen entsprechen dem freigegebenen SD-CD und SD-DFD0. Bitbreiten für natural sind minimale theoretische Breiten, keine gemessenen Syntheseresultate.

## Externe Schnittstellen

| Data Name | Type | Bit | Source | Sink | Description |
|---|---|---:|---|---|---|
| clk | std_ulogic | 1 | MAX10_CLK1_50 | reset_sync, input_ctrl, pwm_core | 50 MHz, steigende Flanke, 20 ns. |
| duty_set | unsigned(6 downto 0) | 7 | SW6–SW0 | input_ctrl | Asynchron, 0–127, SW0 LSB, vor Tastendruck stabil einstellen. |
| freq_sel | unsigned(1 downto 0) | 2 | SW9–SW8 | input_ctrl | Asynchron, Frequenzcode 0–3, SW8 LSB. |
| apply_n | std_ulogic | 1 | KEY0 | input_ctrl | Active-low, hardwareentprellt laut Manual, synchronisieren. |
| reset_n | std_ulogic | 1 | KEY1 | reset_sync | Active-low, asynchrone Aktivierung. |
| pwm_out | std_ulogic | 1 | pwm_core | LEDR0 | Active-high, Reset = 0, vorzugsweise registriert für glitchfreie Ausgabe. |
| hex_out | std_ulogic_vector(20 downto 0) | 21 | display_ctrl | HEX2–HEX0 | Active-low, Bits 6:0 HEX0, 13:7 HEX1, 20:14 HEX2; je niedrigstes Bit Segment 0. |

## Interne Modulverbindungen

| Data Name | Type | Bit | Source | Sink | Description |
|---|---|---:|---|---|---|
| rst | std_ulogic | 1 | reset_sync | input_ctrl, pwm_core | Active-high, asynchron setzen, synchron freigeben. |
| duty_req | natural range 0 to 100 | 7 | input_ctrl | pwm_core | Bestätigter, begrenzter Sollwert; Resetwert 0. |
| freq_req | natural range 0 to 3 | 2 | input_ctrl | pwm_core | Bestätigter Frequenzcode; Resetwert 0. |
| apply_req | std_ulogic | 1 | input_ctrl | pwm_core | Active-high, ein Takt gültig; Resetwert 0. |
| duty_active | natural range 0 to 100 | 7 | pwm_core | display_ctrl | Aktiver Sollwert; Resetwert 0, Änderungen nur an Periodengrenze oder Reset. |

## Frequenzcodierung

| Code | Frequenz | step_ticks |
|---|---:|---:|
| 00 / 0 | 1 Hz | 500000 |
| 01 / 1 | 10 Hz | 50000 |
| 10 / 2 | 100 Hz | 5000 |
| 11 / 3 | 1000 Hz | 500 |

## Schnittstellenvertrag

- input_ctrl stellt die beiden Request-Daten zusammen mit apply_req stabil bereit; pwm_core übernimmt sie an einer steigenden clk-Flanke mit apply_req = 1.
- Bei mehreren Requests gewinnt der letzte. Bei gleichzeitigem Request und Periodenende gewinnt der neue Request. Reset hat Vorrang.
- Nach Reset muss KEY0 gültig losgelassen und erneut gedrückt werden. Synchronisiererpipeline nach Reset zunächst füllen, bevor Freigabe erkannt wird.
- Schalter müssen vor Übernahme stabil sein; unabhängige 2-FF-Synchronisierer garantieren keine atomare Mehrbitübertragung bei gleichzeitigem Umschalten.
- Keine zusätzliche digitale Entprellung in der Basisversion; Hardwaretest auf Mehrfachauslösung.

## Lokale Signale pwm_core (Vorbereitung Design Specification, nicht Teil des DFD0)

| Signal | Typ | Bit | Bedeutung / Reset |
|---|---|---:|---|
| tick_cnt | natural range 0 to 499999 | 19 | Systemtakte innerhalb eines Abschnitts; 0 |
| phase_cnt | natural range 0 to 99 | 7 | Abschnitt innerhalb der Periode; 0 |
| step_ticks | natural range 500 to 500000 | 19 | Abschnittslänge aus freq_active; 500000 bei Reset |
| freq_active | natural range 0 to 3 | 2 | Aktiver Frequenzcode; 0 |
| duty_pending | natural range 0 to 100 | 7 | Vorgemerkter Sollwert; 0 |
| freq_pending | natural range 0 to 3 | 2 | Vorgemerkter Frequenzcode; 0 |
| pending_valid | std_ulogic | 1 | Vorgemerkter Satz gültig; 0 |
| period_end | std_ulogic | 1 | Kombinatorische Endbedingung: phase_cnt = 99 und tick_cnt = step_ticks - 1; während Reset inaktiv. |

Die registrierte PWM-Ausgabe muss aus dem Folgezustand von Phase und aktiven Parametern abgeleitet werden, damit an der Periodengrenze kein zusätzlicher Taktversatz entsteht.

## Referenzen

- Eigene SA/SD-Projektdateien.
- Terasic DE10-Lite User Manual, V1.7, 17.10.2022, Kapitel 3.2–3.4.
