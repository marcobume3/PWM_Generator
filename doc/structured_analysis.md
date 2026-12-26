# Strukturierte Analyse – PWM-Generator

**Marco Baumann | FHNW | Advanced RTL Design | HS26**  
Stand: Meilenstein SA/SD, 26.12.2026

## 1. Ziel und Systemgrenze

Auf dem DE10-Lite soll ein konfigurierbarer digitaler PWM-Generator realisiert werden. Frequenz und Tastverhältnis werden über Schalter eingestellt und mit einem Tastendruck bestätigt. Neue Einstellungen gelten gemeinsam ab der nächsten Periodengrenze. Das PWM-Signal wird über LEDR0 ausgegeben, das aktive Tastverhältnis auf drei 7-Segment-Anzeigen dargestellt. Die Systemgrenze umfasst die FPGA-Logik, nicht die physischen Bedienelemente. GPIO-Ausgabe und Frequenzmessung sind optionale Erweiterungen und nicht Bestandteil der Basisversion.

## 2. Anforderungen

Die folgende Übersicht fasst die vereinbarte Systemspezifikation zusammen. Die versionierte Datei [requirements.md](../1_spezifikation/requirements.md) bleibt für die vollständige Anforderungsdefinition massgebend.

| ID | Anforderung | Akzeptanzkriterium |
|---|---|---|
| REQ-01 | Digitales PWM-Signal | Binärer Ausgang mit periodischem Verhalten bei 0 < D < 100 % |
| REQ-02 | Tastverhältnis 0–100 % | Beide Grenzwerte und Zwischenwerte einstellbar |
| REQ-03 | Auflösung 1 Prozentpunkt | Alle 101 ganzzahligen Werte möglich |
| REQ-04 | Vier Frequenzen | 1, 10, 100 und 1000 Hz bei nominalem Systemtakt |
| REQ-05 | Einstellung über Schalter | SW6–SW0 und SW9–SW8 korrekt interpretiert |
| REQ-06 | Übernahme mittels KEY0 | Ohne Tastendruck keine neue Übernahme; einmal pro gültigem Druck |
| REQ-07 | Gemeinsame Aktivierung an Periodengrenze | Beide Parameter gelten ab derselben neuen Periode |
| REQ-08 | LED-Ausgabe | LEDR0 entspricht dem PWM-Signal |
| REQ-09 | Dezimalanzeige | HEX2–HEX0 zeigen 000 bis 100 des aktiven Werts |
| REQ-10 | Reset mittels KEY1 | 1 Hz, 0 %, LOW, Anzeige 000; vorgemerkte Werte verworfen |
| REQ-11 | 0 % | Dauerhaft LOW |
| REQ-12 | 100 % | Dauerhaft HIGH |
| REQ-13 | Keine verkürzten Perioden durch Parameterwechsel | Laufende Periode bleibt unverändert; Reset ausgenommen |
| REQ-14 | GPIO-Ausgabe | Optional, nicht implementiert im Basisumfang |
| REQ-15 | Frequenzmessung | Optional, nicht implementiert im Basisumfang |
| REQ-16 | Begrenzung ungültiger Werte | 101–127 werden bei Übernahme zu 100 % |

Frequenzwahl SW9–SW8: 00 = 1 Hz, 01 = 10 Hz, 10 = 100 Hz, 11 = 1000 Hz. Systemtakt nominal 50 MHz. Optimierungsziel für den späteren Entwurf: geringer Ressourcenbedarf (Area).

## 3. Context Diagram (CD)

```mermaid
flowchart LR
 S[Schalter] -->|Tastverhältnis-Sollwert| P((PWM-Generator<br/>FPGA-Logik))
 S -->|Frequenzwahl| P
 K[Taster] -->|Übernahme| P
 K -->|Reset| P
 C[Taktquelle] -->|Systemtakt| P
 P -->|PWM-Signal| L[LEDR0]
 P -->|Segmentsignale| H[HEX2–HEX0]
```

## 4. Data Flow Diagram (DFD0)

```mermaid
flowchart LR
 S[Schalter] -->|Tastverhältnis-Sollwert| P1((P1<br/>Einstellungen<br/>erfassen))
 S -->|Frequenzwahl| P1
 K[Taster] -->|Übernahme| P1
 K -->|Reset| P1
 K -->|Reset| P2((P2<br/>Parameter<br/>verwalten))
 K -->|Reset| P3((P3<br/>PWM-Signal<br/>erzeugen))
 C[Taktquelle] -->|Systemtakt| P3
 P1 -->|Übernommene Einstellungen| P2
 P2 -->|Aktive Frequenz| P3
 P2 -->|Aktives Tastverhältnis| P3
 P2 -->|Aktives Tastverhältnis| P4((P4<br/>Tastverhältnis<br/>anzeigen))
 P3 -->|Periodengrenze| P2
 P3 -->|PWM-Signal| L[LEDR0]
 P4 -->|Segmentsignale| H[HEX2–HEX0]
```

Die Prozesse arbeiten parallel. Die Darstellung beschreibt funktionale Datenflüsse und keine Ausführungsreihenfolge. Die konkrete Taktverteilung wird im SD festgelegt.

## 5. Data Dictionary (DD)

| Data Name | Type | Source | Sink | Description |
|---|---|---|---|---|
| Tastverhältnis-Sollwert | Ganzzahl 0–127 | Schalter | P1 | SW6–SW0; bei Übernahme auf 100 begrenzen |
| Frequenzwahl | Vier Stufen | Schalter | P1 | SW9–SW8; Frequenzcode gemäss Abschnitt 2 |
| Übernahme | Ereignis | Taster | P1 | KEY0; einmal pro gültiger Betätigung |
| Reset | Aktiv/inaktiv | Taster | P1, P2, P3 | KEY1; Vorrang vor Übernahme |
| Systemtakt | 50 MHz | Taktquelle | P3 | Zeitreferenz |
| PWM-Signal | Binärsignal | P3 | LEDR0 | HIGH während Einschaltdauer, sonst LOW |
| Segmentsignale | 3 × 7 Binärsignale | P4 | HEX2–HEX0 | Dreistellige Dezimalanzeige |
| Übernommene Einstellungen | Parametersatz mit Übernahmeereignis | P1 | P2 | Bestätigtes und begrenztes Tastverhältnis, Frequenz |
| Aktives Tastverhältnis | Ganzzahl 0–100 % | P2 | P3, P4 | Wirksamer Wert |
| Aktive Frequenz | 1, 10, 100, 1000 Hz | P2 | P3 | Wirksame Frequenz |
| Periodengrenze | Ereignis | P3 | P2 | Ende jeder Periode, auch bei 0 und 100 % |

## 6. Process Specifications (PSpec)

### P1 – Einstellungen erfassen

Eingänge: Tastverhältnis-Sollwert, Frequenzwahl, Übernahme, Reset. Ausgang: Übernommene Einstellungen.

Bei gültiger Betätigung von KEY0 und stabilen Schaltern werden beide Werte gemeinsam erfasst. Werte bis 100 bleiben unverändert, höhere Werte werden auf 100 begrenzt. Pro Druck wird genau ein Parametersatz weitergegeben. Änderungen der Schalter allein lösen keine Übernahme aus. Reset hat Vorrang; nach Reset ist eine neue Betätigung erforderlich.

### P2 – Parameter verwalten

Eingänge: Übernommene Einstellungen, Periodengrenze, Reset. Ausgänge: Aktives Tastverhältnis, Aktive Frequenz.

Neue Einstellungen werden vorgemerkt, bis die laufende Periode beendet ist. Mehrere Übernahmen ersetzen den vorgemerkten Satz; der letzte gültige Satz gewinnt. An der Periodengrenze werden beide Werte gemeinsam aktiv. Ein exakt gleichzeitig gültiger neuer Satz hat Vorrang vor einem älteren vorgemerkten Satz. Ohne neue Werte bleiben die aktiven Parameter erhalten. Reset verwirft vorgemerkte Einstellungen und setzt 0 % sowie 1 Hz.

### P3 – PWM-Signal erzeugen

Eingänge: Aktives Tastverhältnis, Aktive Frequenz, Systemtakt, Reset. Ausgänge: PWM-Signal, Periodengrenze.

Für Frequenz f und Tastverhältnis D gilt T = 1/f, T_HIGH = T × D/100 und T_LOW = T − T_HIGH. Bei 0 % ist der Ausgang LOW, bei 100 % HIGH. Interne Periodengrenzen werden auch dann erzeugt. Neue aktive Einstellungen bestimmen die neu beginnende Periode. Reset unterbricht den Betrieb und setzt den Ausgang auf LOW; nach Freigabe beginnt eine neue Periode mit Resetwerten.

### P4 – Tastverhältnis anzeigen

Eingang: Aktives Tastverhältnis. Ausgang: Segmentsignale.

Anzeige als dreistellige Dezimalzahl mit führenden Nullen. HEX2 ist die Hunderterstelle, HEX1 die Zehnerstelle und HEX0 die Einerstelle. Noch nicht aktive Einstellungen beeinflussen die Anzeige nicht. Nach Reset erscheint 000.

## 7. Konsistenz und geplante Verifikation

Die sieben externen und vier internen Datenflussarten wurden auf Namensgleichheit geprüft. Alle vier Prozesse besitzen eine PSpec. Die Funktionsprüfung auf Spezifikationsebene umfasst Reset, Eingabe ohne Übernahme, Grenzwerte, ungültige Eingaben, Frequenzwechsel, mehrere Requests, Übernahme an der Periodengrenze und Anzeige. Diese Prüfung ist kein Nachweis einer erfolgreichen RTL-Simulation.
