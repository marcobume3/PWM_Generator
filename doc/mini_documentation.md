# Konfigurierbarer PWM-Generator auf dem DE10-Lite

**Mini-Dokumentation | Marco Baumann | FHNW | Advanced RTL Design | HS26**

Version 1.0 | Abgabeentwurf

## 1. Einleitung

Im Rahmen des Advanced-RTL-Auftrags wurde ein konfigurierbarer PWM-Generator auf dem DE10-Lite entwickelt. Ziel war die Durchführung des vollständigen FPGA-Designflows von der Spezifikation bis zur Hardwarevalidierung [1].

Das Projekt verbindet einen überschaubaren Funktionsumfang mit Entwurfsfragen zu Zeitsteuerung, Synchronisierung, Parameterübernahme, Ressourcenbedarf und Konfigurierbarkeit. Besonderer Wert wurde auf eine einfache, modulare und nachvollziehbare RTL-Architektur gelegt.

## 2. Zusammenfassung

Der realisierte PWM-Generator unterstützt vier Frequenzstufen (1, 10, 100 und 1000 Hz) sowie ein Tastverhältnis von 0 bis 100 % in Schritten von einem Prozentpunkt. Die Bedienung erfolgt über Schalter und Taster. Das PWM-Signal wird über LEDR0 ausgegeben und das aktive Tastverhältnis auf drei Siebensegmentanzeigen dargestellt.

Die PWM-Periode wird in 100 gleich lange Abschnitte zerlegt. Dadurch kann die PWM-Erzeugung mit einer einfachen Zähler- und Vergleichsstruktur ohne laufende Division oder variable Multiplikation realisiert werden.

Die funktionale Verifikation erfolgte mit fünf selbstprüfenden Testbenches in QuestaSim. Alle fünf Testbenches wurden erfolgreich ausgeführt. Die anschliessende Realisierung in Quartus Prime Standard Edition ergab einen Ressourcenbedarf von 166 Logic Elements und 81 Registern. Die maximale Taktfrequenz beträgt gemäss Timing Analyzer im Slow-85-°C-Modell 134.9 MHz.

Das Design wurde erfolgreich auf dem DE10-Lite programmiert und anhand von 15 qualitativen Hardwaretests validiert. Alle vorgesehenen Hardwaretests zeigten nach einer Wiederholung von HW-04 das erwartete Verhalten.

## 3. Zielsetzung und Abgrenzung

Neue Einstellungen werden durch KEY0 bestätigt und gemeinsam an der nächsten Periodengrenze aktiviert. Eingabewerte über 100 werden auf 100 % begrenzt.

KEY1 setzt das System in folgenden Grundzustand zurück:

- PWM-Frequenz: 1 Hz
- Tastverhältnis: 0 %
- PWM-Ausgang: LOW
- Anzeige: 000

Primäres Optimierungsziel ist ein geringer Ressourcenbedarf (Area) bei ausreichendem Timing für den 50-MHz-Systemtakt. Ergänzend stehen die einfache Konfigurierbarkeit und die konsistente Parameterübernahme im Vordergrund.

Eine zusätzliche GPIO-Ausgabe und eine Frequenzmessung wurden als optionale Erweiterungen betrachtet, jedoch nicht implementiert. Die Basisversion erfüllt den festgelegten Funktionsumfang.

## 4. Design Flow und Entwicklungsumgebung

Der Entwurf folgt der SA/SD-Methode [2,3] und durchlief anschliessend sämtliche wesentlichen Schritte der FPGA-Entwicklung:

1. Anforderungsdefinition
2. Structured Analysis
3. Structured Design
4. RTL-Implementierung
5. Funktionale Verifikation
6. Synthese
7. Place & Route
8. Timing-Analyse
9. FPGA-Programmierung
10. Hardwarevalidierung
11. ATTL-Auswertung

### 4.1 Entwicklungsumgebung

| Komponente | Umgebung |
|---|---|
| RTL-Entwicklung | Windows und Linux mit VS Code |
| Betriebssystem für FPGA-Tools | Fedora 43, x86_64 |
| Hardwarebeschreibung | VHDL-2008 |
| Simulator | QuestaSim 2023.1, 64-Bit |
| Synthese und Implementierung | Quartus Prime Standard Edition 22.1std.0, Build 915 |
| FPGA-Board | Terasic DE10-Lite |
| FPGA | MAX 10, 10M50DAF484C7G |
| Programmierung | USB-Blaster über JTAG |
| Versionsverwaltung | Git und GitHub |

Das öffentliche Repository enthält die eigenen Projektdateien, jedoch keine Unterrichtsunterlagen:

https://github.com/marcobume3/PWM_Generator

Der erfolgreich implementierte und erstmals auf Hardware validierte Projektstand wurde mit Commit `74621cc` versioniert.

## 5. Structured Analysis

Die vollständige Structured Analysis ist in *Ein potenziell unsicherer Link wurde entfernt.* dokumentiert. Sie enthält Requirements, Context Diagram (CD), Data Flow Diagram (DFD0), Data Dictionary (DD) und Process Specifications (PSpec).

Die Systemgrenze umfasst die FPGA-Logik. Die vier funktionalen Prozesse erfassen Einstellungen, verwalten Parameter, erzeugen PWM und zeigen das aktive Tastverhältnis an.

Die Trennung zwischen übernommenen und aktiven Parametern gewährleistet definierte Parameterwechsel.

## 6. Structured Design

### 6.1 Systempartitionierung

Eine monolithische Implementierung erschwert die modulare Verifikation. Eine direkte Zuordnung der vier SA-Prozesse zu vier Modulen erfordert eine zusätzliche Schnittstelle für die zeitkritische Parameteraktivierung.

Gewählt wurde deshalb eine modulare Architektur mit gemeinsamem PWM-Kern für P2 und P3 sowie separater Eingabe-, Anzeige- und Resetlogik.

| Modul | Funktion |
|---|---|
| pwm_top | Strukturelle Verbindung |
| reset_sync | Reset-Aufbereitung nach AASD |
| input_ctrl | Synchronisierung und Validierung, Übernahmeimpuls |
| pwm_core | Pending-/Active-Register und PWM-Zähler |
| display_ctrl | Kombinatorische Dezimal- und Segmentumwandlung |
| pwm_pkg | Konstanten und Subtypes, keine Hardwareinstanz |
| de10_lite_top | Board-spezifische Schnittstelle |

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

Das System verwendet eine einzige Clock-Domain mit 50 MHz und keine abgeleiteten Taktsignale.

Der interne Reset ist active-high, KEY1 active-low. Die Reset-Aufbereitung erfolgt nach dem Prinzip Asynchronous Assertion, Synchronous Deassertion (AASD). Asynchrone Eingänge werden mittels Zwei-Flipflop-Synchronisierern aufbereitet [3].

Die Schalter müssen vor der Übernahme stabil sein. Laut Herstellerhandbuch besitzen die Taster eine hardwareseitige Entprellung [5]. Auf eine zusätzliche digitale Entprellung wurde verzichtet. Bei den durchgeführten Hardwaretests wurde keine unerwartete Parameterübernahme beobachtet.

### 6.3 PWM-Algorithmus und Variantenvergleich

Die klassische Architektur zählt alle Takte einer PWM-Periode und vergleicht den Zähler mit der HIGH-Dauer. Gewählt wurde stattdessen die Unterteilung jeder PWM-Periode in 100 gleich lange Abschnitte mittels Tick- und Phasenzähler.

Die Anzahl Systemtakte pro Abschnitt beträgt:

N_step = 50'000'000 / (100 × f_PWM)

| Frequenz | Periodendauer | Takte/Abschnitt | Takte/Periode |
|---:|---:|---:|---:|
| 1 Hz | 1 s | 500'000 | 50'000'000 |
| 10 Hz | 100 ms | 50'000 | 5'000'000 |
| 100 Hz | 10 ms | 5'000 | 500'000 |
| 1000 Hz | 1 ms | 500 | 50'000 |

Das PWM-Signal ist HIGH, wenn phase_cnt kleiner als duty_active ist. Die Grenzfälle 0 und 100 % ergeben sich direkt aus dieser Vergleichsoperation.

Der registrierte PWM-Ausgang verwendet den Folgezustand. Ein gleichzeitig gültiger Request an der Periodengrenze gewinnt gegenüber bereits vorgemerkten Einstellungen. Reset besitzt die höchste Priorität.

| Kriterium | Klassische Architektur | Gewählte Architektur |
|---|---|---|
| Zählerbreite | 26 Bit | 19 + 7 Bit |
| PWM-Komparator | 26 Bit | 7 Bit |
| Schwellwertberechnung | Erforderlich | Entfällt |
| Frequenz-/Auflösungsflexibilität | Hoch | Passende Teilungsverhältnisse erforderlich |

Die gewählte Architektur vermeidet einen breiten PWM-Komparator und die frequenzabhängige Berechnung einer HIGH-Schwelle. Zusätzliche Zähler-Endbedingungen benötigen jedoch ebenfalls Logik.

Ein absoluter Flächenvorteil gegenüber der klassischen Architektur wurde nicht durch Vergleichssynthesen nachgewiesen.

### 6.4 Board-Schnittstellen

Das Zielgerät ist der MAX 10 10M50DAF484C7G mit einem nominalen Systemtakt von 50 MHz.

Die Pinbelegung wurde aus der FHNW-Board-Referenz abgeleitet und für die Siebensegmentanzeigen einschliesslich der Dezimalpunkte anhand des Herstellerhandbuchs überprüft [5].

| Signal | FPGA-Pins je Bit aufsteigend |
|---|---|
| MAX10_CLK1_50 | P11 |
| SW0–SW9 | C10, C11, D12, C12, A12, B12, A13, A14, B14, F15 |
| KEY0–KEY1 | B8, A7 |
| LEDR0–LEDR9 | A8, A9, A10, B10, D13, C13, E14, D14, A11, B11 |
| HEX0 | C14, E15, C15, C16, E16, D17, C17, D15 |
| HEX1 | C18, D18, E18, B16, A17, A18, B17, A16 |
| HEX2 | B20, A20, B19, A21, B21, C22, B22, A19 |
| HEX3 | F21, E22, E21, C19, C20, D19, E17, D22 |
| HEX4 | F18, E20, E19, J18, H19, F19, F20, F17 |
| HEX5 | J20, K20, L18, N18, M20, N19, N20, L19 |

Für die Taster wird der I/O-Standard 3.3 V Schmitt Trigger verwendet. Die übrigen Ports verwenden 3.3-V LVTTL. Die Ausgangstreiberstärke der LEDs und Anzeigen beträgt 4 mA.

Die LEDs sind active-high, die Siebensegmentanzeigen active-low. Nicht verwendete LEDs, Anzeigen und Dezimalpunkte werden definiert ausgeschaltet.

Weiterführende Entwurfsunterlagen:

- *Ein potenziell unsicherer Link wurde entfernt.*
- *Ein potenziell unsicherer Link wurde entfernt.*
- *Ein potenziell unsicherer Link wurde entfernt.*
- *Ein potenziell unsicherer Link wurde entfernt.*

## 7. RTL-Implementierung

Die RTL-Implementierung besteht aus sieben VHDL-Dateien im Verzeichnis `2_vhdl`. Die sechs ursprünglichen Dateien bilden das funktionale Gesamtsystem. Eine zusätzliche Datei übernimmt die Board-spezifische Verdrahtung.

### 7.1 Package und Datentypen

*Ein potenziell unsicherer Link wurde entfernt.* definiert gemeinsame Konstanten und eingeschränkte Subtypes.

- t_duty: 0–100
- t_freq_code: 0–3
- t_phase_cnt: 0–99
- t_tick_cnt: 0–499'999

Die Konstantentabelle c_step_ticks enthält 500'000, 50'000, 5'000 und 500.

Divisionen in Konstantenausdrücken benötigen keinen laufenden Hardware-Divider. Das Package muss vor den davon abhängigen Modulen kompiliert werden.

### 7.2 Reset-Synchronisierung

*Ein potenziell unsicherer Link wurde entfernt.* implementiert zwei Flipflops. reset_n = 0 setzt beide asynchron auf 1.

Nach Freigabe des Resets wird pro steigender Taktflanke eine 0 durchgeschoben. rst fällt nach der zweiten Flanke. Dadurch wird eine synchrone Freigabe des internen Resets erreicht.

Das Reset-Verhalten wurde in der funktionalen Simulation und durch Betätigung von KEY1 auf der Hardware bestätigt. Der Einschaltzustand ohne explizite Reset-Betätigung wurde nicht separat systematisch validiert.

### 7.3 Eingangskontrolle

*Ein potenziell unsicherer Link wurde entfernt.* verwendet drei parallele Prozesse:

- p_sync synchronisiert zehn Eingangsbits über je zwei Flipflops.
- p_valid wartet nach Reset auf gültige Synchronisiererstufen.
- p_capture erfasst und begrenzt die Parameter.

armed wird erst bei losgelassenem KEY0 gesetzt und nach einem gültigen Druck gelöscht.

apply_req ist einen Systemtakt (20 ns) aktiv. duty_req und freq_req werden gleichzeitig registriert. Die Eingangssynchronisierer selbst besitzen keinen Reset.

Die Stabilität der Schalter vor der Übernahme ist weiterhin Voraussetzung für einen konsistenten Parametersatz.

### 7.4 PWM-Kern

*Ein potenziell unsicherer Link wurde entfernt.* bildet die Abschnittslänge aus c_step_ticks(freq_active).

step_end erkennt tick_cnt = step_ticks − 1. period_end erkennt zusätzlich phase_cnt = 99.

p_pwm verwaltet Zähler und Register in einem sequentiellen Prozess mit asynchronem Reset.

Neue Requests werden vorgemerkt, ausser bei gleichzeitigem Periodenende. In diesem Fall werden sie direkt aktiv. Pending_valid wird an jeder Periodengrenze gelöscht. Die zuletzt erfassten Parameter gewinnen.

Die Variablen v_phase, v_duty und v_freq werden bei jeder Taktflanke aus dem aktuellen Zustand initialisiert und danach angepasst. Anders als Signalzuweisungen wirken Variablenzuweisungen sofort innerhalb des Prozesses.

Dadurch kann der PWM-Ausgang anhand des neuen Phasen- und Parameterzustands registriert werden. Die aktiven Parameter und der registrierte PWM-Ausgang werden an derselben Taktflanke aktualisiert.

Auch bei einem Tastverhältnis von 0 oder 100 % laufen die Periodenzähler weiter.

### 7.5 Anzeige

*Ein potenziell unsicherer Link wurde entfernt.* ist rein kombinatorisch.

Der Hunderter wird bei 100 gesetzt, die Zehnerstelle durch feste Vergleiche bestimmt. Die Einerstelle entspricht dem Rest minus zehnmal Zehnerstelle.

Die Multiplikation mit 10 ist konstant. Der Quartus-Ressourcenbericht bestätigt, dass für das gesamte Design keine dedizierten Multiplikatoren verwendet werden.

decode_digit liefert active-low Segmentcodes in der Bitreihenfolge gfedcba.

Die drei Codes werden zusammengefügt. Die Anzeige folgt duty_active einschliesslich führender Nullen.

Alle 101 möglichen Anzeigewerte wurden mit einer selbstprüfenden Testbench überprüft.

### 7.6 Funktionales Top-Level

*Ein potenziell unsicherer Link wurde entfernt.* nutzt Component Declarations, interne Signale und benannte Port Maps. Es enthält keinen eigenen Prozess.

Die Instanzen i_reset_sync, i_input_ctrl, i_pwm_core und i_display_ctrl entsprechen dem SD-DFD0.

rst wird an input_ctrl und pwm_core verteilt. display_ctrl benötigt keinen Takt oder Reset.

Die internen Verbindungen sind rst, duty_req, freq_req, apply_req und duty_active.

### 7.7 Board-spezifisches Top-Level

*Ein potenziell unsicherer Link wurde entfernt.* verbindet das funktionale Gesamtsystem mit den physischen Schnittstellen des DE10-Lite.

Es übernimmt folgende Aufgaben:

- Zuordnung des 50-MHz-Systemtakts.
- Zuordnung der Schalter und Taster.
- Ausgabe des PWM-Signals auf LEDR0.
- Aufteilung der Segmentsignale auf HEX0–HEX2.
- Deaktivierung der unbenutzten LEDs und Anzeigen.
- Deaktivierung sämtlicher Dezimalpunkte.

Das Modul besitzt keine zusätzlichen Register und enthält keine eigenständige PWM-Funktionslogik.

### 7.8 Theoretischer Registerbedarf

| Modul | Registerbits | Herleitung |
|---|---:|---|
| pwm_pkg | 0 | Konstanten und Typen |
| reset_sync | 2 | Zwei Resetstufen |
| input_ctrl | 33 | 20 Synchronisierung + 2 Valid + 1 Armed + 7 Duty + 2 Frequenz + 1 Request |
| pwm_core | 46 | 19 Tick + 7 Phase + 7 Active Duty + 2 Active Frequency + 7 Pending Duty + 2 Pending Frequency + 1 Valid + 1 PWM |
| display_ctrl | 0 | Kombinatorisch |
| pwm_top | 0 | Strukturell |
| de10_lite_top | 0 | Strukturell |
| Gesamt | 81 | Theoretische Abschätzung |

Die theoretische Abschätzung von 81 Registerbits stimmt exakt mit dem späteren Gesamtresultat aus Quartus überein. Die modulbezogenen Einzelwerte wurden nicht separat durch einen Ressourcenbericht bestätigt.

## 8. Funktionale Verifikation

### 8.1 Verifikationsmethodik

Die rechnerische Entwurfsprüfung umfasste die 404 nominalen Frequenz-/Tastverhältnis-Kombinationen, die erforderlichen Bitbreiten und die Schnittstellenkonsistenz.

Die eigentliche funktionale Verifikation erfolgte anschliessend mit fünf selbstprüfenden VHDL-Testbenches in QuestaSim. Assertions überprüfen das erwartete Verhalten automatisch.

Die sechs funktionalen RTL-Dateien wurden am 30. Dezember 2026 erfolgreich mit VHDL-2008 kompiliert. Es wurden keine Kompilierungsfehler oder Warnungen festgestellt.

### 8.2 Testbench-Ergebnisse

| Testbench | Prüfumfang | Ergebnis |
|---|---|---|
| reset_sync_tb | Asynchrone Aktivierung, Freigabe nach zwei Taktflanken | Bestanden |
| input_ctrl_tb | 512 Schalterkombinationen, Übernahmeimpulse, Wertebegrenzung | Bestanden |
| display_ctrl_tb | Alle 101 Anzeigewerte und Segmentcodes | Bestanden |
| pwm_core_tb | Vier Frequenzen, Grenzwerte, Impulsdauern, Parameterwechsel, Reset | Bestanden |
| pwm_top_tb | Integration von Eingabe, PWM, Anzeige und Reset | Bestanden |

Alle fünf Testbenches wurden gemäss den protokollierten Testdurchführungen erfolgreich abgeschlossen.

Die Reset-Testbench meldete PASS bei 51 ns. Die Freigabe des internen Resets erfolgte nach zwei steigenden Taktflanken.

Die PWM-Testbench überprüft die Periodendauern und HIGH-Zeiten anhand unabhängiger zeitlicher Sollwerte. Parameterwechsel an Periodengrenzen und Grenzfälle bei 0 und 100 % werden ebenfalls berücksichtigt.

Eine vollständige kombinatorische Abdeckung sämtlicher PWM-Testparameter sowie eine quantitative Code-Coverage wurden nicht nachgewiesen.

### 8.3 Automatisierung

Die Testbenches und Simulationsskripte befinden sich im Ordner *Ein potenziell unsicherer Link wurde entfernt.*.

| Skript | Funktion |
|---|---|
| compile.do | Kompilierung der funktionalen RTL-Dateien |
| run_one.do | Gemeinsame Simulationslogik |
| sim_reset_sync.do | Reset-Test |
| sim_input_ctrl.do | Eingangstest |
| sim_display_ctrl.do | Anzeigetest |
| sim_pwm_core.do | PWM-Test |
| sim_pwm_top.do | Integrationstest |
| run_all.do | Vorgesehene gemeinsame Testausführung |

Die tatsächliche Verifikation erfolgte durch die einzelnen Simulationsskripte.

## 9. Synthese, Place & Route und Timing-Analyse

### 9.1 Projektkonfiguration

Die FPGA-Realisierung erfolgte mit Quartus Prime Standard Edition 22.1std.0, Build 915.

| Einstellung | Wert |
|---|---|
| Projektname | pwm_generator |
| Revision | de10_lite_top |
| Top-Level | de10_lite_top |
| Device | 10M50DAF484C7G |
| VHDL-Standard | VHDL-2008 |
| Systemtakt | 50 MHz |
| Timing Constraint | 20 ns |
| Physische I/O-Pins | 71 |

Projektdateien:

- *Ein potenziell unsicherer Link wurde entfernt.*
- *Ein potenziell unsicherer Link wurde entfernt.*
- *Ein potenziell unsicherer Link wurde entfernt.*
- *Ein potenziell unsicherer Link wurde entfernt.*

### 9.2 Herausforderungen bei der Implementierung

Die erste vollständige Kompilierung scheiterte beim Fitter aufgrund einer inkompatiblen Slew-Rate-Einstellung.

Die Kombination aus 3.3-V LVTTL, 4 mA Ausgangstreiberstärke und expliziter Slew Rate 1 wurde für die vorgesehenen Ausgangspins nicht akzeptiert.

Durch Entfernen der expliziten Slew-Rate-Zuweisung wurde das Problem behoben. Die physische Pinbelegung, die I/O-Standards und der VHDL-Code blieben unverändert.

### 9.3 Kompilierungsergebnisse

| Arbeitsschritt | Fehler | Warnungen | Dauer |
|---|---:|---:|---:|
| Analysis & Synthesis | 0 | 42 | 7 s |
| Fitter | 0 | 1 | 9 s |
| Assembler | 0 | 0 | 2 s |
| Timing Analyzer | 0 | 0 | 3 s |
| Vollständige Kompilierung | 0 | 43 | ca. 24 s |

Die Warnungen betreffen überwiegend bewusst konstante Ausgänge, den unbenutzten Schalter SW7 sowie die elektrischen Anforderungen an die MAX-10-Eingänge.

Die vollständige Kompilierung wurde erfolgreich abgeschlossen.

*Ein potenziell unsicherer Link wurde entfernt.*

*Abbildung 1: Tatsächliche Ressourcen- und Implementierungsergebnisse nach Place & Route.*

### 9.4 Timing-Analyse

Die SDC-Datei definiert den Systemtakt clk_50 mit einer Periodendauer von 20 ns.

| Timing-Kriterium | Slow 85 °C | Slow 0 °C | Fast 0 °C |
|---|---:|---:|---:|
| Setup Slack | 12.587 ns | 13.215 ns | 16.913 ns |
| Hold Slack | 0.347 ns | 0.311 ns | 0.152 ns |
| Recovery Slack | 17.808 ns | 17.964 ns | 18.955 ns |
| Removal Slack | 1.134 ns | 1.039 ns | 0.487 ns |
| Minimum Pulse Width Slack | 9.631 ns | 9.646 ns | 9.326 ns |

Alle ausgewiesenen Slack-Werte sind positiv. Die analysierten Pfade erfüllen damit die zeitlichen Anforderungen.

Die maximale Taktfrequenz im Slow-85-°C-Modell beträgt gemäss Fmax Summary 134.9 MHz.

*Ein potenziell unsicherer Link wurde entfernt.*

*Abbildung 2: Maximale ausgewiesene Taktfrequenz im Slow-1200-mV-85-°C-Modell.*

### 9.5 Timing-Abdeckung

| Eigenschaft | Setup | Hold |
|---|---:|---:|
| Illegal Clocks | 0 | 0 |
| Unconstrained Clocks | 0 | 0 |
| Unconstrained Input Ports | 11 | 11 |
| Unconstrained Input Port Paths | 12 | 12 |
| Unconstrained Output Ports | 19 | 19 |
| Unconstrained Output Port Paths | 126 | 126 |

Die externen Schalter und Taster sind asynchron zum Systemtakt. Die LEDs und Siebensegmentanzeigen besitzen keinen externen synchronen Empfänger.

Die nicht vollständig spezifizierten externen Timing-Pfade sind deshalb grundsätzlich plausibel. Eine vollständige Timing-Abdeckung wurde jedoch nicht nachgewiesen. Auf pauschale False-Path-Ausnahmen wurde verzichtet.

*Ein potenziell unsicherer Link wurde entfernt.*

*Abbildung 3: Übersicht der nicht vollständig spezifizierten Timing-Pfade.*

### 9.6 Metastabilität und elektrische Randbedingungen

Quartus erkannte elf Synchronizer-Ketten mit einer minimalen Länge von zwei Registern. Die kleinste ausgewiesene verfügbare Settling Time beträgt 33.288 ns.

Ein quantitativer MTBF-Wert wurde nicht ermittelt.

Die Fitter-Warnung 169177 verweist auf die elektrischen Anforderungen für MAX-10-Schnittstellen gemäss Intel AN 447. Die verwendeten I/O-Standards orientieren sich an der Board-Referenz. Eine separate elektrische Untersuchung beziehungsweise Messung wurde nicht durchgeführt.

### 9.7 FPGA-Konfigurationsdatei

Der Assembler erzeugte erfolgreich die FPGA-Konfigurationsdatei:

*Ein potenziell unsicherer Link wurde entfernt.*

Die Datei besitzt eine Grösse von 3'216'573 Bytes und wurde zusammen mit den Quartus-Ergebnisberichten versioniert.

## 10. ATTL-Analyse

### 10.1 Area

Das primäre Optimierungsziel des Projekts ist ein geringer Ressourcenbedarf bei ausreichender Leistungsfähigkeit.

| Ressource | Verwendet | Verfügbar |
|---|---:|---:|
| Logic Elements | 166 | 49'760 |
| Register | 81 | – |
| I/O-Pins | 71 | 360 |
| Memory Bits | 0 | 1'677'312 |
| Embedded Multiplier (9 Bit) | 0 | 288 |
| PLLs | 0 | 4 |
| UFM Blocks | 0 | 1 |
| ADC Blocks | 0 | 2 |

Die Logikauslastung beträgt weniger als 1 %. Die tatsächliche Registerzahl von 81 entspricht exakt der theoretischen Abschätzung.

Der geringe Ressourcenbedarf wird insbesondere durch folgende Entwurfsentscheidungen erreicht:

- Gemeinsamer PWM-Kern für sämtliche Frequenzstufen.
- Beschränkte Wertebereiche durch Subtypes.
- Zweistufige Zählerstruktur mit 7-Bit-PWM-Komparator.
- Keine laufende Division oder variable Multiplikation.
- Kombinatorische Anzeigelogik.
- Verzicht auf zusätzliche Taktdomänen.

Ein absolutes Flächenoptimum wurde nicht durch Vergleichssynthesen nachgewiesen.

### 10.2 Timing

Die geforderte Systemtaktfrequenz beträgt 50 MHz. Quartus weist im Slow-85-°C-Modell eine maximale Taktfrequenz von 134.9 MHz aus.

Dies zeigt eine deutliche Timing-Reserve für die analysierten Pfade. Der kleinste Setup Slack beträgt 12.587 ns und der kleinste Hold Slack 0.152 ns.

Zusätzliche Pipeline-Stufen oder eine komplexere Architektur zur Erhöhung der maximalen Taktfrequenz sind für die Aufgabenstellung nicht erforderlich.

Die maximale Taktfrequenz ist ein Ergebnis der statischen Timing-Analyse und keine Hardwaremessung.

### 10.3 Throughput

Da der PWM-Generator keinen klassischen Datenstrom verarbeitet, wird der Durchsatz funktional anhand der PWM-Perioden und der maximalen Parameteraktivierungsrate betrachtet.

Die Zustandsverarbeitung erfolgt mit dem Systemtakt von 50 MHz. Der registrierte PWM-Ausgang kann grundsätzlich an jeder steigenden Systemtaktflanke aktualisiert werden.

| PWM-Frequenz | PWM-Perioden/s | Systemtakte/Periode | Dauer eines 1-%-Abschnitts |
|---:|---:|---:|---:|
| 1 Hz | 1 | 50'000'000 | 10 ms |
| 10 Hz | 10 | 5'000'000 | 1 ms |
| 100 Hz | 100 | 500'000 | 100 µs |
| 1000 Hz | 1000 | 50'000 | 10 µs |

Die Werte ergeben sich analytisch aus der vorgesehenen Taktfrequenz und der PWM-Architektur.

Die Parameteraktivierung ist auf maximal einen neuen Parametersatz pro PWM-Periode beschränkt. Bei mehreren Requests innerhalb derselben Periode gewinnt der zuletzt vorgemerkte Parametersatz.

### 10.4 Latency

Die Latenz zwischen Betätigung des Übernahmetasters und Aktivierung der neuen Parameter setzt sich aus der Eingangssynchronisierung, der Parametererfassung und dem Warten auf die nächste Periodengrenze zusammen.

Die Eingangssynchronisierung und Parametererfassung benötigen nur wenige Systemtaktzyklen. Die Wartezeit bis zur Periodengrenze dominiert die Gesamtlatenz.

| Aktive Frequenz | Maximale periodengrenzenbedingte Wartezeit |
|---:|---:|
| 1 Hz | 1 s |
| 10 Hz | 100 ms |
| 100 Hz | 10 ms |
| 1000 Hz | 1 ms |

Massgebend ist die bisher aktive PWM-Frequenz. Bei einem Wechsel von 1 Hz auf 1000 Hz kann die Aktivierung beispielsweise bis zu rund einer Sekunde zuzüglich Eingangsverarbeitung dauern.

Die Werte sind analytische Obergrenzen für die periodengrenzenbedingte Wartezeit eines nicht überschriebenen Requests. Eine exakte Ende-zu-Ende-Latenzmessung wurde nicht durchgeführt.

Die zusätzliche Latenz wird bewusst akzeptiert, um laufende PWM-Perioden nicht durch spontane Parameteränderungen zu verkürzen oder zu verlängern.

### 10.5 Zielkonflikte

| Entwurfsentscheidung | Vorteil | Nachteil |
|---|---|---|
| Gemeinsamer PWM-Kern | Geringer Ressourcenbedarf | Nur ein PWM-Kanal |
| Zweistufige Zählerstruktur | Einfacher PWM-Vergleich | Feste Auflösung |
| Vier Frequenzstufen | Einfache Konfigurierbarkeit | Keine stufenlose Frequenzwahl |
| Eingangssynchronisierung | Reduziertes Metastabilitätsrisiko | Zusätzliche Register und Latenz |
| Pending-/Active-Register | Konsistente Parameterwechsel | Zusätzlicher Speicherbedarf |
| Periodensynchrone Übernahme | Definierte PWM-Perioden | Frequenzabhängige Latenz |
| Verzicht auf Pipelining | Einfache Architektur | Potenziell geringere Fmax |

Die Architektur stellt einen zweckmässigen Kompromiss zwischen Ressourcenbedarf, Timing, Durchsatz und Latenz dar [4].

Da sowohl der Ressourcenbedarf als auch die Timing-Ergebnisse für die Aufgabenstellung ausreichend sind, wurde auf zusätzliche RTL-Optimierungen verzichtet.

## 11. Hardwarevalidierung

### 11.1 FPGA-Programmierung

Das DE10-Lite wurde über USB-Blaster und JTAG mit der erzeugten SOF-Datei programmiert.

Unter Fedora musste zunächst eine udev-Regel für den USB-Blaster eingerichtet werden. Nach erneutem Anschliessen des Boards konnte Quartus auf die JTAG-Schnittstelle zugreifen.

Die FPGA-Programmierung wurde erfolgreich durchgeführt.

*Ein potenziell unsicherer Link wurde entfernt.*

*Abbildung 4: Programmierung des DE10-Lite mit der erzeugten SOF-Datei.*

### 11.2 Systematische Hardwaretests

| Test-ID | Prüffall | Tatsächliche Beobachtung | Ergebnis |
|---|---|---|---|
| HW-01 | Reset | Grundzustand wie erwartet | Bestanden |
| HW-02 | Schalteränderung ohne Übernahme | Einstellung bleibt unverändert | Bestanden |
| HW-03 | 50 % bei 1 Hz | 050, gleichmässiges Blinken | Bestanden |
| HW-04 | 25 % bei 1 Hz | 025, LED kürzer an als aus | Bestanden nach Wiederholung |
| HW-05 | 75 % bei 1 Hz | 075, LED länger an als aus | Bestanden |
| HW-06 | 0 % | 000, LED aus | Bestanden |
| HW-07 | 100 % | 100, LED dauerhaft an | Bestanden |
| HW-08 | Eingabewert 101 | 100, LED dauerhaft an | Bestanden |
| HW-09 | Eingabewert 127 | 100, LED dauerhaft an | Bestanden |
| HW-10 | 50 % bei 10 Hz | 050, schnelles Blinken | Bestanden |
| HW-11 | 50 % bei 100 Hz | 050, visuell kontinuierliches Leuchten | Bestanden |
| HW-12 | 50 % bei 1000 Hz | 050, visuell kontinuierliches Leuchten | Bestanden |
| HW-13 | Reset während Betrieb | 000, LED aus | Bestanden |
| HW-14 | Unbenutzter Schalter SW7 | 050, unverändertes Blinken | Bestanden |
| HW-15 | Unbenutzte Ausgänge | Wie erwartet ausgeschaltet | Bestanden |

Bei HW-04 wurde zunächst der Wert 027 angezeigt. Nach erneuter Kontrolle und Einstellung der Schalter wurde der erwartete Wert 025 angezeigt. Das erwartete Verhältnis der Einschalt- und Ausschaltdauer wurde anschliessend bestätigt. Ein reproduzierbarer Designfehler wurde nicht festgestellt.

### 11.3 Beurteilung der Hardwarevalidierung

Alle 15 vorgesehenen qualitativen Hardwaretests wurden erfolgreich abgeschlossen.

Da kein Oszilloskop zur Verfügung stand, wurden die Frequenzen und Impulsdauern auf der Hardware nicht quantitativ gemessen.

Insbesondere können 100 Hz und 1000 Hz anhand der LED nicht zuverlässig unterschieden werden. Die Beobachtungen sind mit dem erwarteten Verhalten konsistent, stellen jedoch keinen exakten Frequenznachweis dar.

Die quantitative Überprüfung der Periodendauern und Impulsbreiten erfolgte in der funktionalen Simulation.

## 12. User Manual

### 12.1 Inbetriebnahme

1. DE10-Lite über USB mit dem Computer verbinden.
2. Quartus Programmer öffnen.
3. USB-Blaster als Hardware auswählen.
4. JTAG-Modus auswählen.
5. de10_lite_top.sof hinzufügen.
6. Program/Configure aktivieren.
7. Start anklicken und erfolgreiche Programmierung abwarten.
8. KEY1 drücken und loslassen.

Nach dem Reset zeigt das System 000 an. LEDR0 ist ausgeschaltet, die aktive Frequenz beträgt 1 Hz.

Die SOF-Konfiguration ist flüchtig. Nach einer Unterbrechung der Stromversorgung muss das Design erneut geladen werden.

### 12.2 Bedienelemente

| Bedienelement | Funktion |
|---|---|
| SW0–SW6 | Tastverhältnis als Binärzahl |
| SW7 | Unbenutzt |
| SW8–SW9 | Frequenzauswahl |
| KEY0 | Einstellungen übernehmen |
| KEY1 | Reset |
| LEDR0 | PWM-Ausgang |
| HEX2–HEX0 | Aktives Tastverhältnis |
| LEDR1–LEDR9 | Ausgeschaltet |
| HEX3–HEX5 | Ausgeschaltet |

### 12.3 Tastverhältnis einstellen

Das Tastverhältnis wird über SW6–SW0 binär eingestellt. SW0 ist das niederwertigste Bit.

| Schalter | Binärgewicht |
|---|---:|
| SW0 | 1 |
| SW1 | 2 |
| SW2 | 4 |
| SW3 | 8 |
| SW4 | 16 |
| SW5 | 32 |
| SW6 | 64 |

Beispiele:

| Tastverhältnis | Schalter nach oben |
|---:|---|
| 0 % | Keine |
| 1 % | SW0 |
| 25 % | SW4, SW3, SW0 |
| 50 % | SW5, SW4, SW1 |
| 75 % | SW6, SW3, SW1, SW0 |
| 99 % | SW6, SW5, SW1, SW0 |
| 100 % | SW6, SW5, SW2 |

Eingabewerte von 101 bis 127 werden auf 100 % begrenzt.

### 12.4 Frequenz einstellen

| SW9 | SW8 | Frequenz |
|---:|---:|---:|
| 0 | 0 | 1 Hz |
| 0 | 1 | 10 Hz |
| 1 | 0 | 100 Hz |
| 1 | 1 | 1000 Hz |

0 entspricht der unteren, 1 der oberen Schalterstellung.

### 12.5 Einstellungen übernehmen

1. Gewünschtes Tastverhältnis einstellen.
2. Gewünschte Frequenz einstellen.
3. Schalter stabil lassen.
4. KEY0 drücken und loslassen.
5. Auf die nächste Periodengrenze warten.

Die Anzeige zeigt stets das aktive und nicht das lediglich eingestellte Tastverhältnis.

Beispiel: Für 75 % bei 100 Hz werden SW6, SW3, SW1, SW0 und SW9 nach oben gestellt. Alle übrigen Schalter bleiben unten. Nach Betätigung von KEY0 und Erreichen der nächsten Periodengrenze zeigt die Anzeige 075.

Bei einer zuvor aktiven Frequenz von 1 Hz kann die Parameterübernahme bis zu rund einer Sekunde dauern.

## 13. Schlussfolgerungen und Erkenntnisse

Der vollständige FPGA-Designflow wurde von der Spezifikation bis zur erfolgreichen Hardwarevalidierung durchgeführt.

Die gewählte modulare Architektur erleichterte die funktionale Verifikation und ermöglichte die klare Trennung zwischen funktionalem Design und Board-spezifischer Verdrahtung.

Die Unterteilung der PWM-Periode in 100 Abschnitte ermöglichte eine einfache Arithmetik und reduzierte die notwendige Breite des PWM-Komparators. Besonders bemerkenswert ist die Übereinstimmung zwischen theoretischem und tatsächlichem Registerbedarf von 81 Registern.

Mit 166 Logic Elements beansprucht der PWM-Generator weniger als 1 % der verfügbaren Logikressourcen. Die statische Timing-Analyse weist im untersuchten Slow-85-°C-Modell eine maximale Taktfrequenz von 134.9 MHz aus.

Die Evaluation zeigt, dass eine problemgerechte Architektur gegenüber einer unnötig komplexen Implementierung vorteilhaft sein kann. Nicht jede Verbesserung von Timing oder Latenz ist für die konkrete Anwendung erforderlich.

Während der Implementierung zeigte sich zudem, dass erfolgreiche RTL-Simulation und Synthese allein noch keine erfolgreiche FPGA-Realisierung garantieren. Elektrische Pin-Einstellungen, Gerätekompatibilität und USB-Zugriffsrechte mussten separat berücksichtigt werden.

Alle fünf funktionalen Testbenches und alle 15 qualitativen Hardwaretests wurden erfolgreich abgeschlossen. Das festgelegte Basisdesign wurde realisiert und auf dem DE10-Lite praktisch überprüft.

Als weiterführende Arbeiten wären eine quantitative Hardwaremessung, eine detaillierte Prüfung der Timing-Ausnahmen, eine MTBF-Auswertung und eine optionale GPIO-Ausgabe beziehungsweise Frequenzmessung denkbar.

## 14. Quellen

[1] FHNW, Advanced RTL Design, Auftrag dst, HS26.

[2] FHNW, AdvRTL1, System Design Methode, Folien 27–34, 41–45, 51–63.

[3] FHNW, AdvRTL2, Clock Domain Crossings und Reset.

[4] FHNW, AdvRTL4, ATTL-Optimierung.

[5] Terasic, DE10-Lite User Manual, Kapitel 3.2–3.4, Tabellen 3-2 bis 3-6.

[6] Eigene SA-/SD-Projektdateien und RTL-Quellcode.

[7] Eigene QuestaSim-Testbenches und Simulationsresultate.

[8] Eigene Quartus-Synthese-, Fitter- und Timing-Berichte vom 30.12.2026, gespeichert im Verzeichnis 5_results.

[9] Eigene Hardwarevalidierung, Testprotokoll HW-01 bis HW-15.

## Abgabe-Checkliste

- [ ] Strukturierte Analyse als PDF exportieren.
- [ ] Mini-Dokumentation V1.0 als PDF exportieren.
- [x] VHDL-Quellcode erstellt und versioniert.
- [x] Funktionale Verifikation durchgeführt.
- [x] Synthese und Place & Route durchgeführt.
- [x] Timing-Analyse durchgeführt und Einschränkungen dokumentiert.
- [x] FPGA-Konfigurationsdatei SOF erzeugt.
- [x] Hardwarevalidierung durchgeführt.
- [x] ATTL-Analyse erstellt.
- [x] Quartus-Resultate und Screenshots gesichert.
- [ ] Finalen Quellcode-ZIP beziehungsweise Abgabelink bereitstellen.
- [ ] Finale Konsistenz- und Vollständigkeitsprüfung.
- [ ] Abgabe einreichen.

**Abgabetermin: 03.01.2027, 12:00 Uhr.**