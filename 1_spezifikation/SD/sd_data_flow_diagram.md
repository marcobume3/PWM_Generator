# SD-DFD0 – PWM-Generator

Technische Zerlegung von pwm_top. Alle externen Ports entsprechen dem SD-CD.

```mermaid
flowchart LR
 C[MAX10_CLK1_50] -->|clk| R[reset_sync]
 C -->|clk| I[input_ctrl]
 C -->|clk| P[pwm_core]
 K1[KEY1] -->|reset_n| R
 K0[KEY0] -->|apply_n| I
 S[Schalter] -->|duty_set| I
 S -->|freq_sel| I
 R -->|rst| I
 R -->|rst| P
 I -->|duty_req| P
 I -->|freq_req| P
 I -->|apply_req| P
 P -->|duty_active| D[display_ctrl]
 P -->|pwm_out| L[LEDR0]
 D -->|hex_out| H[HEX2–HEX0]
```

## Instanzen

| Instanz | Aufgabe |
|---|---|
| reset_sync | Active-low Reset asynchron erfassen und synchron als active-high rst freigeben. |
| input_ctrl | KEY0 und Schalter synchronisieren; nach Freigabe des Tasters neu scharf schalten; pro Druck einen Request erzeugen; Sollwert begrenzen. |
| pwm_core | Pending- und aktive Parameter verwalten, PWM mit zwei Zählern erzeugen; bei Periodengrenze atomar aktualisieren. |
| display_ctrl | Aktives Tastverhältnis kombinatorisch in drei active-low 7-Segment-Codes umwandeln. |

## Interne Schnittstellen

| Signal | Typ | Quelle | Ziel | Bedeutung |
|---|---|---|---|---|
| rst | std_ulogic | reset_sync | input_ctrl, pwm_core | Active-high Reset |
| duty_req | natural range 0 to 100 | input_ctrl | pwm_core | Erfasstes Tastverhältnis |
| freq_req | natural range 0 to 3 | input_ctrl | pwm_core | Frequenzcode |
| apply_req | std_ulogic | input_ctrl | pwm_core | Gültiger Request, genau ein Systemtakt |
| duty_active | natural range 0 to 100 | pwm_core | display_ctrl | Aktiver Wert |

## Schnittstellenvertrag

- pwm_core erfasst duty_req und freq_req gemeinsam an einer steigenden clk-Flanke mit apply_req = 1. Beide Daten sind dabei stabil.
- Bei gleichzeitigem Request und Periodenende gewinnt der neue Request. Reset hat stets Vorrang.
- clk und rst sind getrennte Netze. display_ctrl ist kombinatorisch und benötigt weder clk noch rst.
- period_end, freq_active, tick_cnt, phase_cnt und die Pending-Register sind interne Signale von pwm_core, keine DFD0-Verbindungen.
- Hardwareentprellung gemäss Terasic DE10-Lite User Manual V1.7, Kapitel 3.3; zusätzliche digitale Entprellung vorerst nicht vorgesehen. Hardwaretest auf Mehrfachauslösung erforderlich.
