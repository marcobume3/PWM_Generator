# Context Diagram (CD) – PWM-Generator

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

Systemgrenze: FPGA-Logik. Schalter SW6–SW0: Tastverhältnis; SW9–SW8: Frequenzwahl. KEY0: Übernahme; KEY1: Reset. Systemtakt: 50 MHz.
