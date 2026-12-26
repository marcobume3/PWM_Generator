# SD-Context-Diagram – PWM-Generator

Systemgrenze: FPGA-Top-Level `pwm_top` (MAX 10 10M50DAF484C7G). Die externe Funktionalität der SA bleibt unverändert.

```mermaid
flowchart LR
 S[Schalter] -->|duty_set| P((pwm_top))
 S -->|freq_sel| P
 K0[KEY0] -->|apply_n| P
 K1[KEY1] -->|reset_n| P
 C[MAX10_CLK1_50] -->|clk| P
 P -->|pwm_out| L[LEDR0]
 P -->|hex_out| H[HEX2–HEX0]
```

## Technische Schnittstellen

| Port | Richtung | VHDL-Typ | Board-Zuordnung | Bedeutung |
|---|---|---|---|---|
| clk | in | std_ulogic | MAX10_CLK1_50 | 50 MHz |
| duty_set | in | unsigned(6 downto 0) | SW6–SW0 | Binär, 0–127 |
| freq_sel | in | unsigned(1 downto 0) | SW9–SW8 | Frequenzcode 0–3 |
| apply_n | in | std_ulogic | KEY0 | Gedrückt = 0 |
| reset_n | in | std_ulogic | KEY1 | Reset aktiv = 0 |
| pwm_out | out | std_ulogic | LEDR0 | HIGH = LED an |
| hex_out | out | std_ulogic_vector(20 downto 0) | HEX2–HEX0 | Segment aktiv = 0 |

## Pin-Zuordnung

| Port/Bit (aufsteigend) | FPGA-Pins in gleicher Reihenfolge | I/O-Standard |
|---|---|---|
| clk | P11 | 3.3-V LVTTL |
| duty_set(0–6) | C10, C11, D12, C12, A12, B12, A13 | 3.3-V LVTTL |
| freq_sel(0–1) | B14, F15 | 3.3-V LVTTL |
| apply_n | B8 | 3.3 V SCHMITT TRIGGER |
| reset_n | A7 | 3.3 V SCHMITT TRIGGER |
| pwm_out | A8 | 3.3-V LVTTL |
| hex_out(0–6): HEX0 | C14, E15, C15, C16, E16, D17, C17 | 3.3-V LVTTL |
| hex_out(7–13): HEX1 | C18, D18, E18, B16, A17, A18, B17 | 3.3-V LVTTL |
| hex_out(14–20): HEX2 | B20, A20, B19, A21, B21, C22, B22 | 3.3-V LVTTL |

Je Ziffer entspricht das niedrigste Bit Segment 0. Dezimalpunkte und übrige Board-Ausgänge liegen ausserhalb der funktionalen Schnittstelle; sichere Behandlung unbenutzter Pins wird in Quartus festgelegt.

## Designhinweise

- `apply_n` und `reset_n` sind physische active-low Eingänge. Der aufbereitete interne Reset `rst` ist davon zu unterscheiden.
- KEY0 und KEY1 sind laut Hersteller hardwareseitig entprellt. Zusätzliche digitale Entprellung vorerst nicht vorgesehen; Hardwaretest erforderlich.
- KEY0 und Schalter werden synchronisiert; Reset wird asynchron aktiviert und synchron freigegeben.
- Keine optionalen GPIO-Funktionen in der Basisversion.

## Quellen

Terasic, DE10-Lite User Manual, V1.7, 17.10.2022, Kapitel 3.2–3.4, Tabellen 3-2 bis 3-6. Eigene SA und SD-Entscheidungen.
