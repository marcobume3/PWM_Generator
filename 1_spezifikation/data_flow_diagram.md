# Data Flow Diagram (DFD0) – PWM-Generator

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

Die Prozesse beschreiben Funktionen, keine Ausführungsreihenfolge. Die konkrete Taktverteilung wird im SD festgelegt.
