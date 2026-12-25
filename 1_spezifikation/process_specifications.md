# Process Specifications (PSpec) – PWM-Generator

**Version:** 1.0 (Entwurf zur Freigabe)  
**Ebene:** Structured Analysis, DFD0

Die vier Prozessspezifikationen beschreiben das funktionale Verhalten unabhängig von der späteren RTL-Architektur. Alle Datenflussnamen entsprechen dem Data Dictionary der SA.

## P1 – Einstellungen erfassen

**Zweck:** Benutzereingaben als gültigen Parametersatz erfassen.

**Eingänge:** Tastverhältnis-Sollwert, Frequenzwahl, Übernahme, Reset.

**Ausgang:** Übernommene Einstellungen.

**Verhalten:**

1. Änderungen an den Schaltern allein lösen keine Übernahme aus.
2. Bei einer gültigen Betätigung von KEY0 und stabilen Schaltern werden Tastverhältnis-Sollwert und Frequenzwahl gemeinsam erfasst.
3. Tastverhältnis-Sollwerte von 0 bis 100 werden unverändert übernommen; Werte von 101 bis 127 werden auf 100 begrenzt.
4. Die Frequenzwahl wird entsprechend der Systemspezifikation interpretiert: 00 = 1 Hz, 01 = 10 Hz, 10 = 100 Hz, 11 = 1000 Hz.
5. Pro Tastendruck wird genau ein gültiger Parametersatz als Übernommene Einstellungen an P2 weitergegeben. Ein dauerhaft gedrückter Taster löst keine wiederholte Übernahme aus.
6. Reset hat Vorrang und verhindert eine Übernahme. Nach Reset ist eine neue Betätigung erforderlich.

**Beispiel:** Tastverhältnis-Sollwert 115, Frequenzwahl 10, gültige Übernahme: Parametersatz 100 %, 100 Hz.

**Requirements:** REQ-02 bis REQ-06, REQ-10, REQ-16.

## P2 – Parameter verwalten

**Zweck:** Übernommene und aktive Einstellungen voneinander trennen.

**Eingänge:** Übernommene Einstellungen, Periodengrenze, Reset.

**Ausgänge:** Aktives Tastverhältnis, Aktive Frequenz.

**Verhalten:**

1. Ein neu übernommener Parametersatz wird vorgemerkt, verändert aber nicht sofort die aktiven Einstellungen.
2. An der nächsten Periodengrenze werden beide vorgemerkten Werte gemeinsam aktiv.
3. Ohne vorgemerkte Einstellungen bleiben die aktiven Werte unverändert.
4. Bei mehreren gültigen Übernahmen vor der Periodengrenze gilt der zuletzt erfasste Satz.
5. Reset hat Vorrang, verwirft vorgemerkte Einstellungen und setzt das aktive Tastverhältnis auf 0 % und die aktive Frequenz auf 1 Hz.
6. Das aktive Tastverhältnis wird P3 und P4 bereitgestellt; die aktive Frequenz wird P3 bereitgestellt.

**Präzisierung für das SD:** Bei zeitgleicher gültiger Übernahme und Periodengrenze soll der neue Satz für die beginnende Periode gelten. Eine erst danach gültige Übernahme gilt an der folgenden Grenze. Die technische Umsetzung dieser Regel wird im SD festgelegt.

**Beispiel:** Aktuell 25 % bei 10 Hz, neu übernommen 75 % bei 100 Hz: Die laufende 10-Hz-Periode bleibt unverändert. Erst die nächste Periode beginnt mit 75 % bei 100 Hz.

**Requirements:** REQ-06, REQ-07, REQ-10, REQ-13.

## P3 – PWM-Signal erzeugen

**Zweck:** Ein periodisches digitales Signal entsprechend den aktiven Einstellungen erzeugen.

**Eingänge:** Aktives Tastverhältnis, Aktive Frequenz, Systemtakt, Reset.

**Ausgänge:** PWM-Signal, Periodengrenze.

**Verhalten:**

1. Die Periodendauer T entspricht dem Kehrwert der aktiven Frequenz: T = 1/f.
2. Für ein aktives Tastverhältnis D in Prozent ist das PWM-Signal zu Beginn jeder Periode während T_HIGH = T × D/100 HIGH, anschliessend während T_LOW = T − T_HIGH LOW.
3. Bei 0 % bleibt das PWM-Signal LOW; bei 100 % bleibt es HIGH. Interne Periodengrenzen werden auch in beiden Sonderfällen weiterhin gemeldet.
4. Jede abgeschlossene Periode erzeugt genau ein Ereignis Periodengrenze für P2.
5. Neue aktive Einstellungen bestimmen die neu beginnende Periode. Eine reguläre Parameteränderung verkürzt keine laufende Periode.
6. Reset unterbricht den Betrieb, setzt den PWM-Ausgang auf LOW und startet nach Freigabe eine neue Periode mit den Reset-Einstellungen.
7. Das PWM-Signal wird an LEDR0 ausgegeben.

**Beispiel:** Bei 10 Hz und 25 % beträgt T = 100 ms, T_HIGH = 25 ms und T_LOW = 75 ms.

**Requirements:** REQ-01 bis REQ-04, REQ-07, REQ-08, REQ-10 bis REQ-13.

## P4 – Tastverhältnis anzeigen

**Zweck:** Das aktive Tastverhältnis für den Benutzer sichtbar machen.

**Eingang:** Aktives Tastverhältnis.

**Ausgang:** Segmentsignale.

**Verhalten:**

1. Das aktive Tastverhältnis von 0 bis 100 wird als dreistellige Dezimalzahl mit führenden Nullen dargestellt.
2. HEX2 zeigt die Hunderterstelle, HEX1 die Zehnerstelle und HEX0 die Einerstelle.
3. Die Anzeige folgt ausschliesslich dem aktiven Tastverhältnis. Noch nicht bestätigte oder nur vorgemerkte Einstellungen verändern sie nicht.
4. Nach Reset zeigt die Anzeige 000, da P2 das aktive Tastverhältnis auf 0 % setzt. P4 benötigt auf SA-Ebene keinen separaten Reset-Datenfluss.

**Beispiele:** 0 → 000; 7 → 007; 25 → 025; 100 → 100.

**Requirements:** REQ-09, REQ-10.

## Übergang zum Structured Design

Die technischen Signalnamen, Polaritäten, Taktverteilung, Entprellung, Synchronisierung, Datentypen, Zähler und Register werden im SD festgelegt. Das Zusammenspiel von P2 und P3 ist insbesondere an der Periodengrenze zu verifizieren. Optionale GPIO-Ausgabe und Frequenzmessung sind nicht Bestandteil dieser PSpec.
