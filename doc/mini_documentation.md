# Konfigurierbarer PWM-Generator auf dem DE10-Lite

**Mini-Dokumentation | Marco Baumann | FHNW | Advanced RTL Design | HS26**

Version 0.2 – RTL-Quellcode erstellt; Kompilierung, Simulation, Synthese und Hardwarevalidierung ausstehend.

## 1. Einleitung

Im Rahmen des Advanced-RTL-Auftrags wird ein konfigurierbarer PWM-Generator auf dem DE10-Lite entwickelt. Ziel ist der vollständige FPGA-Designflow von der Spezifikation bis zur Hardwarevalidierung [1]. Das Projekt verbindet einen überschaubaren Funktionsumfang mit Entwurfsfragen zu Zeitsteuerung, Synchronisierung, Parameterübernahme und Ressourcenbedarf.

## 2. Zusammenfassung

Der Generator unterstützt vier Frequenzstufen (1, 10, 100 und 1000 Hz) sowie ein Tastverhältnis von 0 bis 100 % in Schritten von einem Prozentpunkt. Die Bedienung erfolgt über Schalter und Taster. Das PWM-Signal wird über LEDR0 ausgegeben und das aktive Tastverhältnis auf drei 7-Segment-Anzeigen dargestellt. Die Periode wird in 100 gleich lange Abschnitte zerlegt. Alle sechs VHDL-Dateien sind erstellt. Die rechnerische Entwurfsprüfung umfasst 404 Frequenz-Tastverhältnis-Kombinationen; die RTL-Funktion ist noch nicht durch Simulation nachgewiesen.

## 3. Zielsetzung und Abgrenzung

Neue Einstellungen werden durch KEY0 bestätigt und gemeinsam an der nächsten Periodengrenze aktiviert. Werte über 100 werden begrenzt. KEY1 setzt das System auf 1 Hz, 0 %, LOW und Anzeige 000 zurück. Optimierungsziel ist Area bei ausreichendem Timing für 50 MHz. GPIO-Ausgabe und Frequenzmessung sind optionale Erweiterungen ausserhalb der Basisversion.

## 4. Design Flow und Entwicklungsumgebung

Der Entwurf folgt SA/SD [2,3], danach RTL-Implementierung, funktionale Verifikation, Synthese, Place & Route, Timing-Analyse, Programmierung und Hardwaretest. Entwicklung: Windows mit VS Code; vorgesehen für Simulation und FPGA-Toolchain: Linux mit QuestaSim und Quartus. Git dient zur Versionsverwaltung. Das öffentliche Repository enthält eigene Projektdateien, keine Unterrichtsunterlagen: https://github.com/marcobume3/PWM_Generator. SA und SD sind committed; die RTL-Dateien sind erstellt, der aktuelle RTL-Commit ist noch nicht bestätigt.

## 5. Structured Analysis

Die vollständige SA ist in [structured_analysis.md](structured_analysis.md) dokumentiert. Sie enthält Requirements, CD, DFD0, DD und PSpec. Die Systemgrenze umfasst die FPGA-Logik. Die vier funktionalen Prozesse erfassen Einstellungen, verwalten Parameter, erzeugen PWM und zeigen das aktive Tastverhältnis an. Die Trennung zwischen übernommenen und aktiven Parametern gewährleistet definierte Parameterwechsel.

## 6. Structured Design

### 6.1 Systempartitionierung

Eine monolithische Implementierung erschwert die modulare Verifikation. Eine direkte Zuordnung der vier SA-Prozesse zu vier Modulen erfordert eine zusätzliche Schnittstelle für die zeitkritische Parameteraktivierung. Gewählt wurde eine modulare Architektur mit gemeinsamem PWM-Kern für P2 und P3 sowie separater Eingabe-, Anzeige- und Resetlogik.

| Modul | Funktion |
|---|---|
| pwm_top | Strukturelle Verbindung |
| reset_sync | Reset-Aufbereitung nach AASD |
| input_ctrl | Synchronisierung und Validierung, Übernahmeimpuls |
| pwm_core | Pending-/Active-Register und PWM-Zähler |
| display_ctrl | Kombinatorische Dezimal- und Segmentumwandlung |
| pwm_pkg | Konstanten und Subtypes, keine Hardwareinstanz |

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

Eine Clock-Domain mit 50 MHz, keine abgeleiteten Takte. Reset intern active-high, KEY1 active-low; AASD und Zwei-Flipflop-Synchronisierer gemäss [3]. Schalter müssen vor Übernahme stabil sein. Laut Herstellerhandbuch sind die Taster hardwareseitig entprellt [5]. Zusätzliche digitale Entprellung ist vorerst nicht vorgesehen; Einmaligkeit der Übernahme am Board prüfen.

### 6.3 PWM-Algorithmus und Variantenvergleich

Die klassische Architektur zählt alle Takte einer Periode und vergleicht den Zähler mit der HIGH-Dauer. Gewählt ist die Unterteilung in 100 Abschnitte mit tick_cnt und phase_cnt. N_step = 50'000'000 / (100 × f_PWM).

| Frequenz | Periodendauer | Takte/Abschnitt | Takte/Periode |
|---:|---:|---:|---:|
| 1 Hz | 1 s | 500'000 | 50'000'000 |
| 10 Hz | 100 ms | 50'000 | 5'000'000 |
| 100 Hz | 10 ms | 5'000 | 500'000 |
| 1000 Hz | 1 ms | 500 | 50'000 |

PWM ist HIGH, wenn phase_cnt < duty_active. Die Grenzfälle 0 und 100 % ergeben sich direkt. Der registrierte Ausgang verwendet den Folgezustand. Ein gleichzeitig gültiger Request an der Periodengrenze gewinnt gegenüber Pending; Reset hat höchste Priorität.

| Kriterium | Klassisch | Gewählt |
|---|---|---|
| Zählerbreite | 26 Bit | 19 + 7 Bit |
| PWM-Komparator | 26 Bit | 7 Bit |
| Schwellwertberechnung | Erforderlich | Entfällt |
| Frequenz-/Auflösungsflexibilität | Hoch | Passende Teilungsverhältnisse erforderlich |

Der Area-Vorteil bleibt eine Hypothese, da zusätzliche Zähler-Endbedingungen Logik benötigen. Ein quantitativer Vergleich erfordert Synthese [4].

### 6.4 Board-Schnittstellen

Zielgerät MAX 10 10M50DAF484C7G, nominal 50 MHz. Pinbelegung gemäss bisherigem SD-CD und Herstellerhandbuch [5]; vor QSF-Erstellung erneut abgleichen.

| Port | Board | FPGA-Pins je Bit aufsteigend |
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

Taster: 3.3 V Schmitt Trigger; übrige verwendete Ports: 3.3-V LVTTL. LED active-high, Segmente active-low. Unbenutzte Pins werden in Quartus behandelt. Details: [SD-CD](../1_spezifikation/SD/sd_context_diagram.md), [SD-DFD0](../1_spezifikation/SD/sd_data_flow_diagram.md), [SD-DD](../1_spezifikation/SD/sd_data_dictionary.md), [Design Specifications](../1_spezifikation/SD/design_specifications.md).

## 7. RTL-Implementierung

Die erste RTL-Version besteht aus sechs Dateien im Verzeichnis `2_vhdl`. Der Entwurf wurde auf Codeebene geprüft; Kompilierung und Elaboration stehen aus.

### 7.1 Package und Datentypen

[pwm_pkg.vhd](../2_vhdl/pwm_pkg.vhd) definiert gemeinsame Konstanten und eingeschränkte Subtypes. t_duty umfasst 0–100, t_freq_code 0–3, t_phase_cnt 0–99, t_tick_cnt 0–499'999. Die Konstantentabelle c_step_ticks enthält 500'000, 50'000, 5'000 und 500. Divisionen in Konstantenausdrücken benötigen keinen laufenden Hardware-Divider. Das Package muss zuerst kompiliert werden.

### 7.2 Reset-Synchronisierung

[reset_sync.vhd](../2_vhdl/reset_sync.vhd) implementiert zwei Flipflops. reset_n = 0 setzt beide asynchron auf 1. Nach Freigabe wird pro steigender Taktflanke eine 0 durchgeschoben; rst fällt nach der zweiten Flanke. Die Initialisierung auf 1 soll einen definierten Einschaltreset ermöglichen; Umsetzung in Quartus und am Board noch prüfen.

### 7.3 Eingangskontrolle

[input_ctrl.vhd](../2_vhdl/input_ctrl.vhd) verwendet drei parallele Prozesse: p_sync synchronisiert zehn Eingangsbits über je zwei Flipflops; p_valid wartet nach Reset auf gültige Synchronisiererstufen; p_capture erfasst und begrenzt die Parameter. armed wird erst bei losgelassenem KEY0 gesetzt und nach einem gültigen Druck gelöscht. apply_req ist einen Takt (20 ns) aktiv, duty_req und freq_req werden gleichzeitig registriert. Die Eingangssynchronisierer selbst besitzen keinen Reset. Stabilität der Schalter vor Übernahme ist weiterhin Voraussetzung.

### 7.4 PWM-Kern

[pwm_core.vhd](../2_vhdl/pwm_core.vhd) bildet die Abschnittslänge aus c_step_ticks(freq_active). step_end erkennt tick_cnt = step_ticks − 1; period_end zusätzlich phase_cnt = 99. Beide sind kombinatorisch. p_pwm verwaltet Zähler und Register in einem sequentiellen Prozess mit asynchronem Reset. Neue Requests werden vorgemerkt, ausser bei gleichzeitigem Periodenende: dort werden sie direkt aktiv. Pending_valid wird an jeder Periodengrenze gelöscht. Die zuletzt erfassten Parameter gewinnen.

Die Variablen v_phase, v_duty und v_freq werden bei jeder Taktflanke aus dem aktuellen Zustand initialisiert und danach angepasst. Anders als Signalzuweisungen wirken Variablenzuweisungen sofort innerhalb des Prozesses. Dadurch kann der PWM-Ausgang aus dem neuen Zustand registriert werden:

```vhdl
if v_phase < v_duty then
    pwm_out <= '1';
else
    pwm_out <= '0';
end if;
```

So stimmen der neue Parameterzustand und der PWM-Ausgang an derselben Taktflanke überein. Auch bei 0 und 100 % laufen die Periodenzähler weiter.

### 7.5 Anzeige

[display_ctrl.vhd](../2_vhdl/display_ctrl.vhd) ist rein kombinatorisch. Der Hunderter wird bei 100 gesetzt, die Zehnerstelle durch feste Vergleiche bestimmt. Die Einerstelle ist Rest minus zehnmal Zehnerstelle. Die Multiplikation mit 10 ist konstant; die tatsächliche Syntheseoptimierung bleibt zu prüfen. decode_digit liefert aktive-low Codes in Bitreihenfolge gfedcba. Die drei Codes werden mit & zusammengefügt. Die Anzeige folgt duty_active, einschliesslich führender Nullen. Alle zehn Segmentcodes und die Dezimalumwandlung für 101 Werte wurden rechnerisch geprüft, nicht per RTL-Simulation.

### 7.6 Top-Level und Kompilierung

[pwm_top.vhd](../2_vhdl/pwm_top.vhd) nutzt Component Declarations, interne Signale und benannte Port Maps. Es enthält keinen eigenen Prozess. Die Instanzen i_reset_sync, i_input_ctrl, i_pwm_core und i_display_ctrl entsprechen dem SD-DFD0. rst wird an input_ctrl und pwm_core verteilt; display_ctrl benötigt keinen Takt oder Reset. Die internen Verbindungen sind rst, duty_req, freq_req, apply_req und duty_active.

Kompilierungsreihenfolge: pwm_pkg, reset_sync, input_ctrl, pwm_core, display_ctrl, pwm_top. Die vollständige Kompilierung und Bindung der Komponenten wird in QuestaSim geprüft.

### 7.7 Theoretischer Registerbedarf

| Modul | Registerbits | Herleitung |
|---|---:|---|
| pwm_pkg | 0 | Konstanten und Typen |
| reset_sync | 2 | Zwei Resetstufen |
| input_ctrl | 33 | 20 Synchronisierung + 2 Valid + 1 Armed + 7 Duty + 2 Frequenz + 1 Request |
| pwm_core | 46 | 19 Tick + 7 Phase + 7 Active Duty + 2 Active Frequency + 7 Pending Duty + 2 Pending Frequency + 1 Valid + 1 PWM |
| display_ctrl | 0 | Kombinatorisch |
| pwm_top | 0 | Strukturell |
| Gesamt | 81 | Theoretische Abschätzung |

Die kombinatorische Logik ist nicht eingerechnet. Quartus kann Register optimieren oder zusätzliche Ressourcen verwenden. Keine gemessenen Syntheseergebnisse.

## 8. Funktionale Verifikation

Entwurfsprüfung: 404 nominale Frequenz-/Duty-Kombinationen, Bitbreiten und Schnittstellennamen; rechnerische Prüfung der Anzeige. Geplant sind selbstprüfende Testbenches mit Assertions.

| Testbench | Prüfumfang | Status |
|---|---|---|
| reset_sync_tb | Asynchrone Aktivierung, Freigabe nach zwei Flanken | Ausstehend |
| input_ctrl_tb | Ohne KEY0 keine Übernahme; gehaltene Taste; Reset; 101–127 begrenzen; alle Frequenzcodes | Ausstehend |
| pwm_core_tb | Vier Frequenzen, 0/1/25/50/99/100 %, exakte Zykluszahlen, Pending, gleichzeitiger Request und Reset | Ausstehend |
| display_ctrl_tb | Alle 101 Werte und Segmentcodes | Ausstehend |
| pwm_top_tb | End-to-End, Anzeige und PWM nach Übernahme und Reset | Ausstehend |

Zu ergänzen: QuestaSim-Version, Skripte, Testfälle mit Requirement-Zuordnung, Assertions, Waveforms und Pass/Fail. Rechnerische Prüfungen sind kein Nachweis erfolgreicher RTL-Simulation.

## 9. Synthese und Place & Route – ausstehend

Zu dokumentieren: Quartus-Version, Device, QSF/SDC, Fitter-Status und SOF-Datei. Taktsoll 20 ns. Timing inklusive Reset-Recovery und synchroner Pfade prüfen; Ausnahmen nur für begründete asynchrone Pfade.

## 10. ATTL-Analyse

| Metrik | Ziel / Erwartung | Quartus-Ergebnis |
|---|---|---|
| Area | 81 theoretische Registerbits; 7-Bit-PWM-Komparator | Ausstehend |
| DSP / Speicher | Für PWM-Kern nicht erforderlich | Ausstehend |
| Timing | 50 MHz; kein negativer Setup-/Hold-Slack | Ausstehend |
| Throughput | Kontinuierliche PWM bei aktiver Frequenz | Ausstehend |
| Latency | Höchstens eine laufende Periode ab gültigem Request, ohne Reset | Ausstehend |

## 11. Hardwarevalidierung – ausstehend

Nach Programmierung per USB-Blaster/JTAG: Reset, LED bei 0 und 100 %, sichtbares Blinken bei 1 Hz, Schalterübernahme, Anzeige und Grenzwerte prüfen. LED-Helligkeit ist kein präziser Frequenznachweis. Ohne Oszilloskop kann bei Bedarf SignalTap zur digitalen Prüfung der Taktzahlen eingesetzt werden. Beobachtungen und Abweichungen nachtragen.

## 12. User Manual (Soll-Bedienung)

1. FPGA mit der später erzeugten SOF-Datei konfigurieren.
2. KEY1 drücken: Anzeige 000, LED aus, Frequenz 1 Hz.
3. SW6–SW0 binär einstellen (SW0 = LSB).
4. SW9–SW8 einstellen: 00 = 1 Hz, 01 = 10 Hz, 10 = 100 Hz, 11 = 1000 Hz.
5. Schalter stabil lassen, KEY0 drücken und loslassen. Neue Werte gelten ab nächster Periodengrenze.
6. HEX2–HEX0 zeigen das aktive Tastverhältnis; LEDR0 gibt PWM aus.

Beispiel: 75 % = 1001011 binär, 100 Hz = Frequenzcode 10. Nach Aktivierung Anzeige 075. Werte über 100 werden begrenzt. Bedienung nach Hardwaretest bestätigen.

## 13. Schlussfolgerungen und Erkenntnisse

Eine problemgerechte Auflösung vereinfacht die PWM-Arithmetik. Die modulare Umsetzung macht Schnittstellen und Zuständigkeiten nachvollziehbar. Die Folgezustandsberechnung mit Variablen verhindert konzeptionell einen zusätzlichen Taktversatz bei der registrierten PWM-Ausgabe. Die tatsächliche Eignung der Architektur wird erst nach Simulation, Synthese und Hardwaretest bewertet.

## 14. Quellen

[1] FHNW, Advanced RTL Design, Auftrag dst, HS26.  
[2] FHNW, AdvRTL1, System Design Methode, Folien 27–34, 41–45, 51–63.  
[3] FHNW, AdvRTL2, Clock Domain Crossings und Reset, Folien 12, 19–20, 59–67.  
[4] FHNW, AdvRTL4, ATTL-Optimierung.  
[5] Terasic, DE10-Lite User Manual, V1.7, 17.10.2022, Kapitel 3.2–3.4, Tabellen 3-2 bis 3-6.  
[6] Eigene SA-/SD-Projektdateien und RTL-Quellcode.

## Abgabe-Checkliste

- [ ] Strukturierte Analyse als PDF (Inhalt erstellt)
- [ ] Mini-Dokumentation als PDF (Version 0.2 vorhanden)
- [ ] VHDL-Quellcode als ZIP (RTL erstellt, Verifikation ausstehend)
- [ ] FPGA-Konfigurationsdatei SOF
- [ ] Resultate und finale Konsistenzprüfung

Abgabetermin: 03.01.2027, 12:00 Uhr [1].
