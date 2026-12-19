# Piezo Full-Tank Sensor

**Vibration-based indirect pump-shutdown detection for water-tank full-status monitoring.**
ME0348 Sensors & Signals, German Jordanian University (Aug 2026).  
Built by Bassam AlSabbagh and Nmair Uais.

In the test system, an electronic pressure controller switches the water pump off when the tank is full and cut-off pressure builds. This project detects that shutdown from outside the pump. A 35 mm piezoelectric disk bonded to the pump casing senses its vibration. While the pump runs, the casing vibrates strongly. When the pump stops, the vibration drops to the background noise level. Nothing touches the water.

The full tank is detected **indirectly**: the system detects the pump shutdown, not the water level.

**Result:** one fixed RMS threshold detected all 4 independent full-tank shutdowns. It gave no false alarm in a control run where the pump never stopped.

## How it works

```mermaid
flowchart LR
  A[Pump vibration] --> B[35 mm piezo disk] --> C[LM358 bias / buffer] --> D[Arduino Uno<br>10-bit ADC]
  D -- USB serial --> E[MATLAB<br>filter, RMS, threshold] --> F[Pump shutdown<br>= tank full]
```

1. The running pump (motor, impeller and water flow) makes the casing vibrate.
2. The piezo disk on the casing turns that vibration into an electrical signal.
3. The disk sits on a 2.5 V mid-supply bias node, and an LM358 buffers that node into the Arduino's A0 pin.
4. The Arduino Uno reads A0 with its 10-bit ADC (about 4.89 mV per count) and sends each reading over USB serial at 115200 baud.
5. MATLAB stores each reading with the time it arrived (`Time_s`).
6. MATLAB filters the signal, computes its RMS and compares it with a fixed threshold. When the RMS stays below the threshold, the pump has stopped, so the tank is full.

## Circuit

| Part | Value | What it does |
|---|---|---|
| R2, R5 | 100 kΩ each | Divider that sets the mid-supply bias, V<sub>ref</sub> ≈ 2.5 V (about 2.49 V with R3's loading) |
| R3 | 10 MΩ | Bleed resistor across the piezo disk that discharges built-up charge |
| LM358 (U1A), R4, R1 | 1 MΩ, 100 kΩ | Buffers the bias node into A0 with about unity gain; both the + input and R1 go to V<sub>ref</sub> |

The schematic was drawn in KiCad. The prototype has no input protection (no TVS or Schottky clamp) on the piezo.

## Signal processing

Following the report's Section 4.5, in the order [`processPiezoHostTimestamped.m`](matlab/processPiezoHostTimestamped.m) runs them:

1. Remove invalid samples and duplicate timestamps.
2. Interpolate onto a uniform 500 Hz analysis grid.
3. Subtract the DC baseline: the median of the first 1.5 s.
4. Band-pass filter: 4th-order Butterworth, 3–200 Hz, zero-phase (`filtfilt`).
5. RMS over 0.5 s windows (250 samples), updated every 0.1 s.
6. Declare a shutdown when 3 RMS values in a row are below **T = 2.712 ADC RMS**. The first 20 s of start-up are skipped.

**The threshold** comes from the Calibration recording, which ran steadily at 8.746 ADC RMS and dropped to 0.841 after shutdown. T is the geometric mean of the two: √(8.746 × 0.841) = 2.712. It was then used unchanged on every other recording.

## Experiments

There are 6 recordings, each about 5 minutes long:

- **Calibration** (1 full-tank shutdown) sets the threshold only, so it is not scored.
- **Full-tank shutdown trials** (4: Validation, Main Final, Additional 1 and 2) run until the pressure controller cuts the pump off.
- **Normal operation** (1) has the pump running the whole time, to check for false alarms.

Each shutdown trial was labelled by watching the pressure controller cut off during the test.

## Results

![RMS over time for the Calibration, Validation and Main Final recordings, with the fixed threshold. Each drops below it when the pump stops.](images/repeatability.png)

<sub>RMS over time for the first three recordings against the fixed threshold (report Figure 8).</sub>

| Recording | Condition | Detected shutdown (s) | Running RMS | Off RMS | Ratio | Result |
|---|---|---:|---:|---:|---:|---|
| Calibration | Full-tank shutdown | 281.665 | 8.470 | 0.841 | 10.07 | Sets the threshold, not scored |
| Validation | Full-tank shutdown | 271.865 | 9.557 | 0.955 | 10.01 | True positive |
| Main Final | Full-tank shutdown | 291.369 | 6.566 | 0.331 | 19.85 | True positive |
| Additional 1 | Full-tank shutdown | 295.649 | 14.140 | 0.802 | 17.64 | True positive |
| Additional 2 | Full-tank shutdown | 297.049 | 4.004 | N/A | N/A | True positive |
| Normal operation | No shutdown | – | 13.995 | N/A | N/A | True negative |

RMS values are in ADC counts. Over the 5 independent trials there were **4 true positives, 1 true negative, 0 false positives and 0 false negatives**. That is 4/4 shutdowns detected and no false alarm.

- Additional 2 stopped too close to the end of its recording to measure the off level.
- The Calibration running RMS in the table (8.470) uses the same pre-shutdown window as the other rows. The 8.746 behind the threshold comes from its steady-running stretch instead.

## Limitations

- **Indirect:** it measures pump vibration, not water level. A power cut or a dry-run cut-off would also look like a full tank.
- **Timing:** MATLAB timestamped each reading when it arrived, not when the Arduino sampled it. The 500 Hz grid is only for processing, so the report's FFT and PSD plots are qualitative, not measured frequencies.
- **No synchronised shutdown signal:** the controller's cut-off was observed but not recorded. Each shutdown was matched as an event, but the exact detection delay is unknown.
- **Small dataset:** there was only one no-shutdown control, so the false-alarm result is preliminary.
- **Mounting:** the disk isn't calibrated to m/s², and its signal depends on the adhesive bond. A weak bond lowers the signal and could cause a false shutdown.
- **Offline:** `filtfilt` runs on recorded data. Live use would need causal filtering on the microcontroller.

## Files

The code is the report's appendix, unchanged.

| File | What it does |
|---|---|
| [`arduino/piezo_logger/piezo_logger.ino`](arduino/piezo_logger/piezo_logger.ino) | Appendix A, Listing 1: reads A0 and prints each value over serial at 115200 baud |
| [`matlab/logPiezoSerial.m`](matlab/logPiezoSerial.m) | Appendix B, Listing 2: logs the serial stream for 300 s, timestamps each value on the PC and saves it to Excel |
| [`matlab/processPiezoHostTimestamped.m`](matlab/processPiezoHostTimestamped.m) | Appendix B, Listing 3: the processing steps above and the shutdown detector |
| [`matlab/data/`](matlab/data) | The Calibration, Validation and Main Final recordings: `Time_s` (arrival time, s) and `ADC_Reading` (0–1023) |

## Run it

In MATLAB, from the `matlab` folder (needs the Signal Processing Toolbox):

```matlab
R = processPiezoHostTimestamped('data/piezo_finalresult.xlsx');
R.tDetected                          % detected shutdown time (s)
plot(R.rmsTime, R.rms), yline(2.712, '--')
```

To record, flash the Arduino sketch, set your port in `logPiezoSerial.m` (it uses COM7) and run it.

## License

All rights reserved. You may read this project here, but not use, copy, change or share it without written permission from both authors. See [LICENSE](LICENSE).
