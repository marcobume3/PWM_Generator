# Konfigurierbarer PWM-Generator auf dem DE10-Lite

**Mini-Dokumentation | Marco Baumann | FHNW | Advanced RTL Design | HS26**  
Version 0.1, 26.12.2026 – Meilenstein SA/SD abgeschlossen; Implementierung und Hardwarevalidierung ausstehend.

## 1. Einleitung

Im Rahmen des Advanced-RTL-Auftrags wird ein digitales System auf dem DE10-Lite entworfen und realisiert. Ziel des Auftrags ist, den vollständigen FPGA-Designflow von der Spezifikation über RTL und Verifikation bis zur Synthese, Timing-Analyse und Hardwarevalidierung durchzuführen [1]. Als Projekt wurde ein konfigurierbarer PWM-Generator gewählt. Er bietet einen überschaubaren Funktionsumfang, lässt jedoch Entwurfsentscheidungen zu Zeitsteuerung, Synchronisierung, Parameterübernahme und Ressourcenbedarf zu.

## 2. Zusammenfassung

Der technische Entwurf sieht einen PWM-Generator mit vier Frequenzen (1, 10, 100, 1000 Hz) sowie 0–100 % Tastverhältnis in 1-Prozentpunkt-Schritten vor. Die Bedienung erfolgt mit Schaltern und Tastern, die Ausgabe über eine LED und drei 7-Segment-Anzeigen. Die gewählte Architektur unterteilt die PWM-Periode in 100 gleich lange Abschnitte. Dadurch entfällt eine laufende Multiplikation oder Division im PWM-Kern. Die SA und das SD wurden abgeschlossen und in Git versioniert. Eine rechnerische Prüfung bestätigte die exakte Darstellbarkeit aller 404 Frequenz-Tastverhältnis-Kombinationen bei nominalen 50 MHz. Aussagen zur tatsächlichen Funktion, Auslastung und Timing sind erst nach Implementierung und Verifikation möglich.

## 3. Zielsetzung und Abgrenzung

Die konfigurierbare Basisversion soll neue Parameter nur auf Tastendruck und gemeinsam an einer Periodengrenze aktivieren. Ungültige Tastverhältnisse werden auf 100 % begrenzt. Nach Reset gelten 1 Hz, 0 %, LOW und Anzeige 000. Der Schwerpunkt der ATTL-Optimierung liegt auf Area bei ausreichendem Timing für 50 MHz. GPIO-Ausgabe und Frequenzmessung sind optionale Erweiterungen.

## 4. Design Flow und Entwicklungsumgebung

Der Entwurf folgt der SA/SD-Methode [2,3]: funktionale Analyse, Systempartitionierung, technischer Entwurf, modulare VHDL-Implementierung, funktionale Verifikation, Synthese und Place & Route, Timing-Analyse, Programmierung und Hardwaretest. Die Entwicklung erfolgt mit VS Code unter Windows; für Simulation und FPGA-Toolchain ist Linux mit QuestaSim und Quartus vorgesehen. Git dient zur Versionsverwaltung; das öffentliche Repository enthält eigene Projektdateien, keine Unterrichtsunterlagen. Projekt: https://github.com/marcobume3/PWM_Generator. Die SA und SD sind committed; weitere Toolresultate sind noch ausstehend.

## 5. Structured Analysis

Die vollständige Analyse wird separat in [structured_analysis.md](structured_analysis.md) dokumentiert. Sie enthält Requirements, CD, DFD0, DD und PSpec. Die Systemgrenze umfasst die FPGA-Logik. Vier funktionale Prozesse erfassen Benutzereingaben, verwalten Parameter, erzeugen PWM und stellen das aktive Tastverhältnis dar. Die Trennung zwischen übernommenen und aktiven Parametern gewährleistet einen definierten Wechsel an Periodengrenzen.

## 6. Structured Design

### 6.1 Systempartitionierung

Eine monolithische Implementierung wurde wegen der erschwerten modularen Verifikation verworfen. Eine direkte Zuordnung der vier SA-Prozesse zu vier Modulen hätte eine zusätzliche Schnittstelle für die zeitkritische Parameteraktivierung benötigt. Gewählt wurde eine modulare Architektur, in der P2 und P3 gemeinsam in pwm_core realisiert werden. Die anderen Funktionen bleiben getrennt; eine Reset-Aufbereitung wird ergänzt.

| Modul | Funktion |
|---|---|
| pwm_top | Strukturelle Verbindung der Module und Board-Ports |
| reset_sync | Asynchrone Reset-Aktivierung, synchrone Freigabe |
| input_ctrl | Synchronisierung und Validierung der Eingaben, einmaliger Übernahmeimpuls |
| pwm_core | Pending-/Active-Register, PWM-Erzeugung mit zwei Zählern |
| display_ctrl | Kombinatorische Dezimalumwandlung und Segmentdecoder |
| pwm_pkg | Gemeinsame Konstanten und Datentypen, keine Hardwareinstanz |

### 6.2 Architektur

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

Alle sequentiellen Module nutzen eine einzige Clock-Domain mit 50 MHz. Es werden keine abgeleiteten Takte erzeugt. Der interne Reset ist active-high, der externe KEY1 active-low. AASD und Zwei-Flipflop-Synchronisierer entsprechen dem CDC-Konzept aus [3]. Schalter müssen vor Übernahme stabil sein. Laut Herstellerhandbuch sind die Taster hardwareseitig entprellt; ein zusätzlicher digitaler Entprellzähler wird vorerst nicht vorgesehen [5]. Die tatsächliche Einmaligkeit der Übernahme ist am Board zu prüfen.

### 6.3 PWM-Algorithmus und Variantenvergleich

Eine klassische Architektur zählt alle Takte der Periode und vergleicht den Zähler mit einer berechneten HIGH-Dauer. Bei 1 Hz sind 26 Zählerbits erforderlich. Die gewählte Architektur zählt stattdessen Systemtakte pro 1-%-Abschnitt (tick_cnt) sowie die Abschnittsnummer 0–99 (phase_cnt). Die Abschnittslänge beträgt N_step = 50'000'000 / (100 × f_PWM).

| f_PWM | T | Takte pro Abschnitt | Takte pro Periode |
|---:|---:|---:|---:|
| 1 Hz | 1 s | 500'000 | 50'000'000 |
| 10 Hz | 100 ms | 50'000 | 5'000'000 |
| 100 Hz | 10 ms | 5'000 | 500'000 |
| 1000 Hz | 1 ms | 500 | 50'000 |

Der Ausgang ist HIGH, wenn phase_cnt < duty_active. Für 25 % sind dies die Abschnitte 0–24. Die Grenzfälle 0 und 100 % ergeben sich direkt aus dem Vergleich. Der registrierte Ausgang wird aus dem Folgezustand berechnet. An der Periodengrenze werden Frequenz und Tastverhältnis gemeinsam übernommen. Ein gleichzeitig gültiger Request hat Vorrang vor vorgemerkten Werten; Reset hat höchste Priorität.

| Kriterium | Klassischer Zähler | Gewählte Architektur |
|---|---|---|
| Zählerbreite | 26 Bit | 19 + 7 Bit |
| PWM-Komparator | 26 Bit | 7 Bit |
| Schwellwertberechnung | Erforderlich | Entfällt |
| Frequenz-/Auflösungsflexibilität | Hoch | Auf passende Teilungsverhältnisse begrenzt |

Der Vorteil beim Ressourcenbedarf ist eine Entwurfshypothese; zwei Zähler und zusätzliche Endbedingungen können Ressourcen kosten. Ein quantitativer Vorteil muss durch Synthese nachgewiesen werden [4].

### 6.4 Board-Schnittstellen

Zielgerät: MAX 10 10M50DAF484C7G, nominal 50 MHz. Board-Pins und I/O-Standards stammen aus dem DE10-Lite User Manual [5], Tabellen 3-2 bis 3-6.

| Port | Board | FPGA-Pins (aufsteigend je Bit) |
|---|---|---|
| clk | MAX10_CLK1_50 | P11 |
| duty_set | SW0–SW6 | C10, C11, D12, C12, A12, B12, A13 |
| freq_sel | SW8–SW9 | B14, F15 |
| apply_n | KEY0 | B8 |
| reset_n | KEY1 | A7 |
| pwm_out | LEDR0 | A8 |
| hex_out(6:0) | HEX0 | C14, E15, C15, C16, E16, D17, C17 |
| hex_out(13:7) | HEX1 | C18, D18, E18, B16, A17, A18, B17 |
| hex_out(20:14) | HEX2 | B20, A20, B19, A21, B21, C22, B22 |

Taster: 3.3 V Schmitt Trigger; übrige verwendete Ports: 3.3-V LVTTL. LEDR0 ist active-high, die 7-Segment-Anzeigen active-low. Die sichere Behandlung unbenutzter Pins wird in Quartus festgelegt.

Technische Detaildefinitionen finden sich in [SD-CD](../1_spezifikation/SD/sd_context_diagram.md), [SD-DFD0](../1_spezifikation/SD/sd_data_flow_diagram.md), [SD-DD](../1_spezifikation/SD/sd_data_dictionary.md) und [Design Specifications](../1_spezifikation/SD/design_specifications.md).

## 7. RTL-Implementierung – ausstehend

Vorgesehen: pwm_pkg.vhd, reset_sync.vhd, input_ctrl.vhd, pwm_core.vhd, display_ctrl.vhd, pwm_top.vhd. Module einzeln entwickeln und prüfen; danach strukturell integrieren. Nach Implementierung werden hier wesentliche Codeentscheidungen, Abweichungen vom SD und der geprüfte Git-Stand ergänzt.

## 8. Funktionale Verifikation

Die Schnittstellennamen, Bitbreiten und nominalen Frequenz-/Duty-Kombinationen wurden auf Entwurfsebene geprüft. Die rechnerische Überprüfung aller 404 Kombinationen ist keine RTL-Simulation. Geplant sind selbstprüfende Testbenches mit Assertions.

| Testgruppe | Erwartung | Beobachtung |
|---|---|---|
| Reset | LOW, 0 %, 1 Hz, Anzeige 000; Freigabe synchron | Ausstehend |
| Eingabe | Ohne KEY0 keine Übernahme; pro Druck ein Request | Ausstehend |
| Begrenzung | 101–127 werden zu 100 % | Ausstehend |
| PWM | Exakte Zykluszahlen und HIGH-Zeiten bei vier Frequenzen; 0/1/25/50/99/100 % | Ausstehend |
| Parameterwechsel | Keine verkürzte Periode, letzter Request gewinnt | Ausstehend |
| Gleichzeitigkeit | Reset gewinnt; neuer Request an Grenze wird direkt aktiv | Ausstehend |
| Anzeige | Alle 101 Werte korrekt | Ausstehend |

Zu ergänzen: QuestaSim-Version, Testbench-Dateien, Assertions, Waveforms, Pass/Fail und Requirement-Zuordnung.

## 9. Synthese und Place & Route – ausstehend

Nach Durchführung in Quartus werden Version, Device, QSF/SDC, Fitter-Status und SOF-Datei dokumentiert. Taktsoll: 20 ns. Timing muss inklusive Reset-Recovery und synchroner Pfade geprüft werden; Ausnahmen nur für begründete asynchrone Pfade.

## 10. ATTL-Analyse

| Metrik | Ziel / theoretische Erwartung | Quartus-Ergebnis |
|---|---|---|
| Area: Logic Elements, Register | Ressourcenarm; PWM-Komparator 7 Bit | Ausstehend |
| DSP / Speicher | Für PWM-Kern nicht erforderlich | Ausstehend |
| Timing | 50 MHz; kein negativer Setup-/Hold-Slack | Ausstehend |
| Throughput | PWM kontinuierlich bei aktiver Frequenz | Ausstehend |
| Latency | Request bis Aktivierung höchstens eine laufende Periode (ab gültigem Request, ohne Reset) | Ausstehend |

Die Architektur wurde noch nicht synthetisiert; keine tatsächlichen Ressourcenwerte oder Timing-Resultate liegen vor.

## 11. Hardwarevalidierung – ausstehend

Nach Programmierung per USB-Blaster/JTAG werden Reset, LED bei 0 und 100 %, sichtbares Blinken bei 1 Hz, Schalterübernahme, Anzeige und Grenzwerte geprüft. Bei hohen Frequenzen ist die LED-Helligkeit lediglich eine qualitative Beobachtung und kein präziser Frequenznachweis. Ohne Oszilloskop kann bei Bedarf SignalTap zur digitalen Prüfung der Taktzahlen verwendet werden. Testbedingungen, Beobachtungen und Abweichungen sind nachzutragen.

## 12. User Manual (Soll-Bedienung)

1. FPGA mit der später erzeugten SOF-Datei konfigurieren.
2. KEY1 drücken: Anzeige 000, LED aus, Frequenz 1 Hz.
3. SW6–SW0 binär einstellen (SW0 = LSB).
4. SW9–SW8 einstellen: 00 = 1 Hz, 01 = 10 Hz, 10 = 100 Hz, 11 = 1000 Hz.
5. Schalter stabil lassen, KEY0 drücken und loslassen. Die neuen Werte werden an der nächsten Periodengrenze aktiv.
6. HEX2–HEX0 zeigen das aktive Tastverhältnis; LEDR0 gibt PWM aus.

Beispiel: 75 % = 1001011 binär; für 100 Hz Frequenzcode 10 wählen. Nach Übernahme zeigt die Anzeige 075. Werte über 100 werden begrenzt. Diese Anleitung beschreibt den Entwurf und wird nach dem Hardwaretest bestätigt oder angepasst.

## 13. Schlussfolgerungen und Erkenntnisse

Der Abschluss der SA/SD zeigt, dass eine problemgerechte Auflösung die PWM-Arithmetik vereinfachen kann. Die explizite Trennung von vorgemerkten und aktiven Parametern erlaubt eine eindeutige Definition von Grenzfällen. Die tatsächliche Eignung der Architektur, der Ressourcenbedarf sowie allfällige Verbesserungen werden erst nach Simulation und Hardwarevalidierung abschliessend bewertet.

## 14. Quellen

[1] FHNW, Advanced RTL Design, Auftrag dst, HS26.  
[2] FHNW, AdvRTL1, System Design Methode, Folien 27–34, 41–45, 51–63.  
[3] FHNW, AdvRTL2, Clock Domain Crossings und Reset, insbesondere Folien 12, 19–20, 59–67.  
[4] FHNW, AdvRTL4, ATTL-Optimierung.  
[5] Terasic, DE10-Lite User Manual, V1.7, 17.10.2022, Kapitel 3.2–3.4 und Tabellen 3-2 bis 3-6.  
[6] Eigene versionierte SA-/SD-Projektdateien.

## Abgabe-Checkliste

- [ ] Strukturierte Analyse als PDF (Inhalt erstellt, Schlussredaktion und Export ausstehend)
- [ ] Mini-Dokumentation als PDF (Entwurf vorhanden)
- [ ] VHDL-Quellcode als ZIP
- [ ] FPGA-Konfigurationsdatei SOF
- [ ] Resultate und finale Konsistenzprüfung

Abgabetermin: 03.01.2027, 12:00 Uhr [1].
