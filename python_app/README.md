# 🎧 Earphone Tracker — Python Windows Desktop App

Run this app **right now** on Windows — no Flutter needed.

## Run

```bash
cd python_app
pip install -r requirements.txt
python main.py
```

## Features
- Circular usage ring (today's hours vs goal)
- Live volume arc gauge (green → yellow → orange → red)
- Auto session tracking (detects earphone connect/disconnect)
- Weekly bar chart + volume trend
- Hearing safety alerts (popup when volume > 70% for 20 min)
- Settings: thresholds, quiet hours, daily goal

## Demo Mode
If your headphones aren't auto-detected, the app runs in **Demo Mode** — 
simulates a connected device so you can explore the full UI.

## Data
Stored locally in `earphone_data.db` (SQLite). No cloud, no account needed.
