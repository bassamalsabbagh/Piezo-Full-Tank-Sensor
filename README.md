# Piezo Full-Tank Sensor

A full-tank sensor that never touches the water. A piezo disk glued to the pump casing picks up its vibration. When the tank is full, the pump's pressure controller switches the pump off, the vibration collapses, and one fixed RMS threshold catches it.

**Team of two (with Nmair Rami Uais), ME0348 Sensors & Signals, German Jordanian University (Aug 2026). One fixed RMS threshold caught 4 of 4 pump shutdowns with no false alarms.**

![RMS of the three recordings against the same fixed threshold; each drops below it when the pump stops](images/repeatability.png)

## How it works

- **Sensor:** a 35 mm piezo disk bonded to the pump casing with structural adhesive.
- **Circuit:** two 100 kΩ resistors bias the disk at 2.5 V (mid-supply), and an LM358 buffers that node into the Arduino's A0. Drawn in KiCad.
- **Logging:** the Arduino streams `analogRead(A0)` over USB serial. MATLAB timestamps each reading as it arrives and saves 5-minute recordings.
- **Processing (MATLAB):** remove invalid samples and duplicate timestamps, interpolate onto a uniform 500 Hz analysis grid, subtract the baseline, apply a 4th-order Butterworth band-pass (3–200 Hz on that grid, zero-phase), then take the RMS over 0.5 s windows every 0.1 s.
- **Decision:** the threshold came from a separate calibration recording: the geometric mean of its running and stopped RMS, √(8.746 × 0.841) = 2.712 ADC RMS. The code uses that fixed value. A shutdown is declared when 3 RMS values in a row fall below it (the first 20 s of start-up are ignored).

## Results

| Trial | Condition | Running RMS | Off RMS | Ratio | Result |
|---|---|---:|---:|---:|---|
| Validation | Full-tank shutdown | 9.557 | 0.955 | 10.0 : 1 | Detected |
| Main final | Full-tank shutdown | 6.566 | 0.331 | 19.9 : 1 | Detected |
| Additional 1 | Full-tank shutdown | 14.140 | 0.802 | 17.6 : 1 | Detected |
| Additional 2 | Full-tank shutdown | 4.004 | n/a | n/a | Detected |
| Normal operation | Pump never stops | 13.995 | – | – | No alarm |

RMS in ADC counts. 4 true positives, 1 true negative, no false alarms. The calibration recording set the threshold and is not scored. In Additional 2 the pump stopped too close to the end of the recording to measure the off level.

## Limits

- The PC timestamped each reading when it arrived, so the exact ADC sample times are unknown. The 500 Hz grid is for processing only, so the report's FFT and PSD plots are qualitative, not measured frequencies.
- It detects the pump stopping and infers a full tank from that. It does not measure the water level, and anything else that stops the pump would look the same.
- Five trials with one no-shutdown control: a proof of concept.

## Files

The code is the report's appendix, unchanged.

| File | What it does |
|---|---|
| [`arduino/piezo_logger/piezo_logger.ino`](arduino/piezo_logger/piezo_logger.ino) | Listing 1: reads A0 and prints each value over serial at 115200 baud |
| [`matlab/logPiezoSerial.m`](matlab/logPiezoSerial.m) | Listing 2: logs the serial stream for 300 s, timestamps each value on the PC and saves it to Excel |
| [`matlab/processPiezoHostTimestamped.m`](matlab/processPiezoHostTimestamped.m) | Listing 3: resampling, band-pass filter, RMS and the fixed-threshold detector |
| [`matlab/data/`](matlab/data) | The calibration, validation and main recordings (`Time_s`, `ADC_Reading`) |

## Run it

In MATLAB, from the `matlab` folder (needs the Signal Processing Toolbox):

```matlab
R = processPiezoHostTimestamped('data/piezo_finalresult.xlsx');
R.tDetected                          % detected shutdown time (s)
plot(R.rmsTime, R.rms), yline(2.712, '--')
```

To record, flash the Arduino sketch, set your port in `logPiezoSerial.m` (it uses COM7) and run it.
