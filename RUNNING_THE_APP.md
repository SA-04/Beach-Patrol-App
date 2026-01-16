# Running the Beach Patrol App

## Quick Start

### Running on iPhone (Real Device)

```bash
./run_on_iphone.sh
```

**What it does:**
1. Automatically detects your Mac's IP address on current WiFi
2. Passes it to the app as the API server address
3. Runs the app on your connected iPhone

**Requirements:**
- iPhone connected via USB
- Mac connected to WiFi (not Ethernet)
- Backend server running: `cd backend && uvicorn app.main:app --host 0.0.0.0 --reload`

---

### Running on iOS Simulator

```bash
./run_on_simulator.sh
```

**What it does:**
1. Uses `localhost` as the API server (simulator is on same machine)
2. Runs the app on iOS Simulator

**Requirements:**
- iOS Simulator open
- Backend server running: `cd backend && uvicorn app.main:app --reload`

---

## How It Works

### The Problem:
Your Mac's IP address changes every time you switch WiFi networks:
- Home WiFi: `192.168.8.65`
- University WiFi: `10.102.45.123`
- Coffee Shop: `192.168.1.156`

The app needs to know where to find the backend server!

### The Solution:
The script automatically:
1. Detects current IP: `ipconfig getifaddr en0`
2. Passes to Flutter: `--dart-define=API_HOST=192.168.8.65`
3. App reads at runtime: `String.fromEnvironment('API_HOST')`

---

## Manual Commands (If Scripts Don't Work)

### Get Your Mac's IP:
```bash
ipconfig getifaddr en0
```

### Run on iPhone with IP:
```bash
flutter run -d 00008030-001D34DC1120802E --dart-define=API_HOST=192.168.8.65
```
(Replace `192.168.8.65` with your actual IP)

### Run on Simulator:
```bash
flutter run
```

---

## Troubleshooting

### Script says "Could not detect Mac IP address"
**Cause:** Not connected to WiFi (might be on Ethernet or no connection)

**Solution:**
1. Make sure WiFi is on and connected
2. Or manually run: `flutter run -d 00008030-001D34DC1120802E --dart-define=API_HOST=YOUR_IP_HERE`

### Sync fails even with correct IP
**Cause:** iPhone and Mac on different WiFi networks

**Solution:**
- Both devices must be on the **same WiFi network**
- Or use iPhone hotspot and connect Mac to it

### Backend server not reachable
**Cause:** Backend not running or not accessible

**Solution:**
1. Start backend: `cd backend && uvicorn app.main:app --host 0.0.0.0 --reload`
2. Check it's running: `curl http://localhost:8000/health`
3. Make sure using `--host 0.0.0.0` (not just `--reload`)

---

## Hot Reload (While App Running)

Once the app is running, you can make code changes and:

**Hot Reload (fast, preserves state):**
- Press `r` in terminal

**Hot Restart (slower, resets state):**
- Press `R` in terminal

**Quit:**
- Press `q` in terminal

---

## For Production (Future)

When deploying for real field use, you'll need to:
1. Deploy backend to cloud (AWS, Heroku, etc.)
2. Get a domain name (e.g., `beach-patrol-api.herokuapp.com`)
3. Update `api_service.dart` to use the domain
4. No need for IP detection anymore!
