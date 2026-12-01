# Bike Coach (Garmin Connect IQ data field)

A simple indoor-bike coach for the Garmin Instinct 3 AMOLED and a crank cadence sensor (e.g. Magene S3+ in cadence mode).

<img src="docs/screenshot.png" alt="Bike Coach on the Instinct 3 AMOLED simulator: time, cadence and heart rate over the beach photo" width="320">

**Screen:** ride time, cadence (green = on target, orange = under) and heart rate (red = over the ceiling), on a beach picture in a 1-field layout (turn it off with the *Beach background* setting).

Before building, run `python tools/make_beach.py` for the built-in drawn beach, or `python tools/make_beach.py --photo C:/path/your.jpg` to use your own photo. The repo includes the vacation beach photo (`resources/drawables/beach.png`, already dimmed), so it builds as is. Re-run the script only to change the picture.

| Alert | Rule (defaults) | You feel / see |
|---|---|---|
| Spin faster | Cadence under target for 15 s, repeats every minute | three long buzzes + high tone, **SPIN 80+** |
| Too hard | Heart rate above 132 for 20 s, repeats every minute | long double buzz + low tone, **EASY** |

No alerts during the first 3 minutes (warm-up), when you stop pedaling (under 30 rpm) or while paused.
The cadence target starts at 80 and rises 2 rpm for every full week since your first ride, up to 88.

## How to use

1. Copy `bin/BikeCoach-instinct3amoled45mm.prg` to the watch's `GARMIN\Apps` folder and unplug.
2. **Bike Indoor → hold MENU → Settings → Data Screens** → add a screen with **1 field** → **Connect IQ → Bike Coach**.
3. Ride. Alerts play even when another data screen is showing.

## Settings (Garmin Connect app → device → Activities & Apps → Bike Coach → Settings)

| Setting | Default |
|---|---|
| Max heart rate | 132 (top of Zone 2) |
| Cadence target, week 1 | 80 |
| Add to target each week | 2 |
| Highest cadence target | 88 |

## Build and test

```
monkeyc -f monkey.jungle -d instinct3amoled45mm -o bin/BikeCoach-instinct3amoled45mm.prg -y developer_key.der
monkeyc -f monkey.jungle -d instinct3amoled50mm -o bin/test.prg -y developer_key.der -t
monkeydo bin/test.prg instinct3amoled50mm /t
```
