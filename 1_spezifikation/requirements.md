# Systemspezifikation – PWM_Generator

**Version:** 1.0 | **Datum:** 25.12.2026

## 1. Ziel und Abgrenzung

Das System erzeugt auf dem DE10-Lite ein digitales PWM-Signal mit einstellbarer Frequenz und einstellbarem Tastverhältnis. Der Benutzer bedient das System über Schalter und Taster. Eine LED visualisiert das Signal, eine 7-Segment-Anzeige zeigt das aktive Tastverhältnis. Das Grundprojekt benötigt weder externe Messhardware noch eine Frequenzmessung.

## 2. Externe Schnittstellen

| Bedienelement | Funktion |
|---|---|
| 50-MHz-Systemtakt | Zeitreferenz |
| SW0–SW6 | Tastverhältnis als vorzeichenlose Binärzahl, SW0 niederwertigstes Bit |
| SW7 | Reserve, ohne Funktion |
| SW8–SW9 | Frequenzauswahl |
| KEY0 | Einstellungen übernehmen |
| KEY1 | Reset |
| LEDR0 | PWM-Ausgang |
| HEX2–HEX0 | Aktives Tastverhältnis dezimal, dreistellig mit führenden Nullen |
| HEX3–HEX5 | Reserve, dunkel |

Die Bezeichnungen sind logische Board-Schnittstellen. Physische FPGA-Pins werden im Structured Design anhand der Board-Dokumentation verifiziert.

| SW9 | SW8 | Sollfrequenz | Periodendauer |
|---|---|---|---|
| 0 | 0 | 1 Hz | 1 s |
| 0 | 1 | 10 Hz | 100 ms |
| 1 | 0 | 100 Hz | 10 ms |
| 1 | 1 | 1 kHz | 1 ms |

## 3. Funktionale Anforderungen und Akzeptanzkriterien

| ID | Anforderung | Akzeptanzkriterium |
|---|---|---|
| REQ-01 | Digitales PWM-Signal erzeugen. | Ausgang besitzt ausschliesslich die logischen Zustände LOW und HIGH im regulären Betrieb. |
| REQ-02 | Tastverhältnis 0–100 % ermöglichen. | Alle ganzzahligen Sollwerte im Bereich sind zulässig. |
| REQ-03 | Auflösung von einem Prozentpunkt gewährleisten. | HIGH-Zeit entspricht dem aktiven Prozentwert der Periodendauer beim nominalen Referenztakt. |
| REQ-04 | Vier Frequenzstufen anbieten. | Periodendauer entspricht der Tabelle bei nominalem Referenztakt. |
| REQ-05 | Parameter über Schalter einstellen. | Binärwert und Frequenzcode werden gemäss Schnittstellentabelle interpretiert. |
| REQ-06 | Einstellungen nur durch KEY0 übernehmen. | Schalteränderungen allein ändern aktive oder bereits vorgemerkte Parameter nicht. Ein Tastendruck erfasst bei stabilen Schaltern genau einen Parametersatz. |
| REQ-07 | Parameter gemeinsam an der nächsten Periodengrenze aktivieren. | Beide Parameter wechseln gleichzeitig; bei mehreren gültigen Übernahmen vor der Grenze gilt der zuletzt erfasste Satz. Periodengrenzen bestehen auch bei 0 und 100 %. |
| REQ-08 | PWM über LEDR0 visualisieren. | LEDR0 folgt dem logischen PWM-Signal. |
| REQ-09 | Aktives Tastverhältnis anzeigen. | HEX2–HEX0 zeigen stets den aktiven Prozentwert als 000 bis 100, nicht den bloss gewählten Wert. |
| REQ-10 | Reset durch KEY1 ermöglichen. | Reset hat Vorrang, verwirft vorgemerkte Einstellungen und setzt Frequenz auf 1 Hz, Tastverhältnis auf 0 %, Ausgang auf LOW und Anzeige auf 000. Nach Freigabe ist eine neue Übernahme erforderlich. |
| REQ-11 | 0 % korrekt erzeugen. | Ausgang bleibt dauerhaft LOW, solange 0 % aktiv sind. |
| REQ-12 | 100 % korrekt erzeugen. | Ausgang bleibt dauerhaft HIGH, solange 100 % aktiv sind. |
| REQ-13 | Störungsfreie Parameteraktivierung gewährleisten. | Eine Konfigurationsänderung verkürzt keine laufende Periode; Reset ist ausdrücklich ausgenommen. |
| REQ-16 | Ungültige Tastverhältnisse begrenzen (A1). | Eingabewerte 101–127 werden bei Übernahme auf 100 % begrenzt. |

## 4. Nichtfunktionale Anforderungen und Optimierungsziele

- Zielplattform: DE10-Lite mit MAX10-FPGA; nominaler Systemtakt 50 MHz.
- Timing-Ziel: Setup- und Hold-Anforderungen des korrekt eingeschränkten 50-MHz-Designs erfüllen.
- Ressourcenbedarf minimieren; Logic Elements und Register anhand realer Quartus-Berichte dokumentieren. Nach Möglichkeit zwei funktional gleichwertige Architekturen vergleichen.
- Aktivierungslatenz: nach gültiger Erfassung höchstens eine laufende PWM-Periode; Eingangserfassung und Entprellung werden im SD separat spezifiziert.
- Modulare, synthesefähige VHDL-Implementierung und selbstprüfende Testbench.

## 5. Optionale Erweiterungen

- REQ-14: PWM-Ausgabe über GPIO.
- REQ-15: Integrierte Frequenzmessung, gegebenenfalls mit Anzeige und externem Eingang. Bei 0 % und 100 % sind keine periodischen Ausgangsflanken messbar.

Diese Erweiterungen sind nicht Bestandteil der Pflichtfunktion und werden nur bei ausreichender verbleibender Zeit umgesetzt.

## 6. Verifikation und Abnahme

Für jede Pflichtanforderung wird mindestens ein Testfall definiert. Die Simulation prüft Soll-/Ist-Zeiten, Grenzwerte (0, 1, 50, 99, 100, 101 und 127 % Eingabewert), alle Frequenzstufen, Parameterwechsel, wiederholte Übernahmen und Reset. Hardwaretests prüfen Bedienung, Anzeige und sichtbares LED-Verhalten; exakte Zeitwerte werden in der Simulation und gegebenenfalls mit interner Signalerfassung geprüft. Synthese-, Fitting- und Timing-Berichte sowie Hardwarebeobachtungen werden separat dokumentiert. Diese Spezifikation enthält keine bereits erzielten Testergebnisse.

## 7. Methodische Grundlagen

FHNW Advanced RTL: Aufgabenstellung HS26, AdvRTL1 (SA/SD), AdvRTL3 (FPGA), AdvRTL4 (ATTL), AdvRTL5 (Verifikation), VHDL Design Rules und VHDL Verification Rules. Die Unterrichtsunterlagen selbst sind nicht Teil des öffentlichen Repositorys.
