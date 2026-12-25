# Data Dictionary (DD) – PWM-Generator

Structured Analysis – DFD0. Data Names entsprechen exakt den Diagrammen.

## Externe Datenflüsse

| Data Name | Type | Source | Sink | Description |
|---|---|---|---|---|
| Tastverhältnis-Sollwert | Ganzzahl 0–127 | Schalter | P1 | SW6–SW0, binär; bei Übernahme auf maximal 100 begrenzen. |
| Frequenzwahl | Auswahl aus vier Stufen | Schalter | P1 | SW9–SW8: 00 = 1 Hz, 01 = 10 Hz, 10 = 100 Hz, 11 = 1000 Hz. |
| Übernahme | Ereignis | Taster | P1 | KEY0; genau eine Übernahme pro gültiger Betätigung. |
| Reset | Aktiv / inaktiv | Taster | P1, P2, P3 | KEY1; Vorrang vor Übernahme; 0 %, 1 Hz, LOW, Anzeige 000. |
| Systemtakt | Taktsignal 50 MHz | Taktquelle | P3 | Zeitreferenz der PWM-Erzeugung; technische Taktverteilung im SD. |
| PWM-Signal | Binärsignal | P3 | LEDR0 | HIGH während Einschaltdauer, sonst LOW. |
| Segmentsignale | 3 × 7 Binärsignale | P4 | HEX2–HEX0 | Dreistellige Dezimalanzeige des aktiven Tastverhältnisses. |

## Interne Datenflüsse

| Data Name | Type | Source | Sink | Description |
|---|---|---|---|---|
| Übernommene Einstellungen | Parametersatz mit Übernahmeereignis | P1 | P2 | Bestätigtes und begrenztes Tastverhältnis 0–100 % und gewählte Frequenz. |
| Aktives Tastverhältnis | Ganzzahl 0–100 % | P2 | P3, P4 | Aktuell wirksamer Wert in 1-Prozentpunkt-Schritten; gemeinsam mit Frequenz an Periodengrenze aktiviert. |
| Aktive Frequenz | 1, 10, 100 oder 1000 Hz | P2 | P3 | Aktuell wirksame PWM-Frequenz. |
| Periodengrenze | Ereignis | P3 | P2 | Ende jeder laufenden Periode, auch bei 0 % und 100 %. |

Konkrete VHDL-Typen, Signalpolaritäten und Pinzuordnungen werden im Structured Design festgelegt.
