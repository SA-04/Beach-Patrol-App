# Beach Patrol App - Demo Walkthrough

## Quick Start Demo (5 Minutes)

This walkthrough demonstrates the complete Beach Patrol workflow from starting a patrol to syncing data with the server.

---

## Prerequisites

### Start Backend Server
```bash
cd backend
source venv/bin/activate
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

**Verify server is running:**
- Open browser: http://localhost:8000/health
- Should see: `{"status":"healthy"}`
- Interactive API docs: http://localhost:8000/docs

### Start Flutter App
```bash
cd beach_patrol_app
flutter run
```

**Note:** For GPS simulation in iOS Simulator:
- Go to: **Features → Location → City Bicycle Ride** (simulates movement)
- Or use: **Features → Location → Custom Location** (set specific coordinates)

---

## Demo Scenario: North Island Beach Patrol

You are a volunteer conducting a seabird mortality survey at Muriwai Beach, Auckland.

**Patrol Details:**
- **Location**: Muriwai Beach, Auckland
- **Date**: Today
- **Weather**: Sunny with light winds
- **Expected Duration**: 20-30 minutes (5 minutes for demo)
- **Target Species**: Various seabirds including Little Blue Penguins, Yellow-eyed Penguins, Gannets

---

## Walkthrough Steps

### Step 1: Launch App & View Dashboard

**Actions:**
1. Open the Beach Patrol app
2. You'll see the **Dashboard** screen

**What You'll See:**
- App title: "Beach Patrol"
- "Start New Patrol" button (blue, prominent)
- List of previous patrols (if any)
- Sync button in the top right (cloud icon)

**Key Features to Point Out:**
- Clean, professional interface
- Previous patrols show date, distance, observation count
- Sync status indicators (orange = pending, green = synced)

---

### Step 2: Start a New Patrol

**Actions:**
1. Tap **"Start New Patrol"** button
2. You'll be taken to the **Active Patrol** screen

**What Happens:**
- GPS tracking starts automatically
- Timer begins counting
- Current location is recorded

**What You'll See:**
- Large "End Patrol" button at top
- Real-time stats:
  - Duration (counting up: 00:00:01, 00:00:02...)
  - Distance (in km, updating as you move)
  - Observation count (starts at 0)
- "Add Bird Observation" button (green, with camera icon)
- GPS tracking indicator (blue icon)

**Demo Tip:**
- Mention: "The app is now tracking the GPS route in real-time"
- If in simulator: "In the simulator, we can simulate movement using Features → Location → City Bicycle Ride"

---

### Step 3: Add First Bird Observation

**Scenario:** You spot a dead Little Blue Penguin on the beach.

**Actions:**
1. Tap **"Add Bird Observation"** button
2. **Add Observation** screen opens

**Fill in the Form:**

**Species:**
1. Tap "Select Species" field
2. Search bar appears with all NZ seabird species
3. Type: "Little Blue"
4. Select: **"Little Blue Penguin / Kororā"**

**Count:**
1. Shows increment/decrement buttons
2. Tap **+** button to set count to **1**

**Condition:**
1. Tap "Select Condition" dropdown
2. Choose: **"Dead"**

**Photo:**
1. Tap **"Take Photo"** button
2. Choose:
   - **"From Camera"** (on real device) - Camera opens, take photo
   - **"From Gallery"** (in simulator) - Select any photo
3. Photo preview appears in the form

**Notes:**
1. Tap "Notes (optional)" field
2. Enter: "Found on high tide line, appears recently deceased, no visible injuries"

**Location:**
- GPS coordinates are captured automatically
- Shown at bottom of form: "Location: -36.8349, 174.4517" (example)

**Actions:**
3. Tap **"Save Observation"** button
4. Returns to Active Patrol screen

**What You'll See:**
- Observation count increased to **1**
- Success message: "Observation saved"

---

### Step 4: Add Second Bird Observation

**Scenario:** You spot two healthy Little Blue Penguins near rocks.

**Actions:**
1. Tap **"Add Bird Observation"** again

**Fill in the Form:**
- **Species**: "Little Blue Penguin / Kororā"
- **Count**: **2** (tap + button twice)
- **Condition**: **"Alive"**
- **Photo**: Take/select another photo
- **Notes**: "Pair observed near rocks, appeared healthy and active"

2. Tap **"Save Observation"**

**What You'll See:**
- Observation count now shows **2**
- Both observations are being stored offline

---

### Step 5: Add Third Observation (Different Species)

**Scenario:** You find a deceased Gannet.

**Actions:**
1. Tap **"Add Bird Observation"**

**Fill in the Form:**
- **Species**: Search for **"Australasian Gannet / Tākapu"**
- **Count**: **1**
- **Condition**: **"Dead"**
- **Photo**: Take/select photo
- **Notes**: "Adult gannet, possible fishing line entanglement"

2. Tap **"Save Observation"**

**What You'll See:**
- Observation count: **3**

**Demo Tip:**
- Highlight: "All this data is being stored locally on the device, so the app works completely offline"

---

### Step 6: Simulate Movement (Optional)

**For iOS Simulator:**
1. Go to **Features → Location → City Bicycle Ride**
2. Watch the distance counter increase
3. GPS points are being recorded every few seconds

**For Real Device:**
1. Walk around (even just 50-100 meters)
2. Watch the distance update in real-time

**Demo Tip:**
- "The app is continuously tracking the patrol route with GPS coordinates"
- "Every 10 meters or 30 seconds, a GPS point is recorded"

---

### Step 7: End the Patrol

**Actions:**
1. Tap **"End Patrol"** button (red, at top)
2. **End Patrol** dialog appears

**Fill in Final Details:**

**Weather:**
- Tap "Weather" dropdown
- Select: **"Sunny"**

**Beach Conditions:**
- Tap "Beach Conditions" field
- Enter: "Clean, light wave activity, moderate wind"

**Notes (optional):**
- Enter: "Excellent visibility, beach well-maintained, observed increased penguin activity compared to last survey"

3. Tap **"End Patrol"** button in dialog

**What Happens:**
- GPS tracking stops
- Total distance calculated
- Patrol saved to local database
- Returns to **Dashboard**

**What You'll See:**
- New patrol appears at top of list
- Shows:
  - Today's date
  - Distance traveled (e.g., "0.33 km")
  - Number of observations (3)
  - Sync status: **Pending** (orange cloud icon)
- Success message: "Patrol ended and saved"

---

### Step 8: View Patrol Details

**Actions:**
1. Tap on the patrol you just created
2. **Patrol Detail** screen opens

**What You'll See:**

**Header Card:**
- Date: "Sunday, Jan 12, 2026" (example)
- Start time: "10:30"
- End time: "10:42"
- Duration: "0h 12m"
- Weather: "Sunny"

**Statistics Card:**
- Distance: "0.33 km"
- Observations: "3"
- GPS Points: "26" (varies based on patrol length)

**Bird Observations Section:**
- Lists all 3 observations
- Each shows:
  - Photo thumbnail
  - Species name
  - Count
  - Time of observation
  - Condition
  - Notes

**Route Information Card:**
- GPS Points Recorded: 26
- Start coordinates: -36.834900, 174.451700
- End coordinates: -36.835200, 174.452100

**Notes Card:**
- Shows the patrol notes you entered

**Top Right Icons:**
- Sync status icon (orange upload = pending sync)
- Delete icon (trash can)

**Demo Tips:**
- "This is a comprehensive summary of the entire patrol"
- "All photos are stored locally with GPS coordinates"
- "The patrol can be deleted if needed, both from device and server"

---

### Step 9: Sync Data to Server

**Actions:**
1. Tap back arrow to return to **Dashboard**
2. Tap **Sync button** (cloud icon in top right)
3. Sync process begins

**What Happens:**
The app uploads in this sequence:
1. Creates patrol on server
2. Uploads GPS route points
3. Uploads all 3 photos
4. Uploads observation data with photo references
5. Marks patrol as "synced" in local database

**What You'll See:**
- Loading indicator appears
- Progress messages may flash briefly
- Success message: "All patrols synced successfully" (or "Synced 1 of 1 patrols")
- Patrol sync status changes to **Synced** (green checkmark)

**Behind the Scenes (Mention in Demo):**
- Photos uploaded with proper MIME types (image/jpeg)
- GPS coordinates sent as JSON array
- All data linked by patrol ID on server
- Local database updated with server IDs

**Console/Log Output (if showing):**
```
flutter: Successfully uploaded 26 GPS points
flutter: Photo upload response: 200
flutter: Photo uploaded successfully: 20260112_103500_1768127691978.jpg
flutter: Successfully uploaded 3 observations
```

**Backend Server Logs:**
```
INFO: 127.0.0.1:50740 - "POST /api/v1/patrols/" 201 Created
INFO: 127.0.0.1:50741 - "POST /api/v1/patrols/15/gps" 201 Created
INFO: 127.0.0.1:50742 - "POST /api/v1/photos/upload" 200 OK
INFO: 127.0.0.1:50743 - "POST /api/v1/observations/bulk" 201 Created
```

---

### Step 10: Verify Data on Server

**Actions:**
1. Open browser
2. Go to: http://localhost:8000/docs
3. View the FastAPI interactive documentation

**Demonstrate API:**

**Get Patrol:**
1. Find: **GET /api/v1/patrols/{patrol_id}**
2. Click "Try it out"
3. Enter patrol_id: **15** (or whatever ID was created)
4. Click "Execute"
5. Shows patrol data in JSON format

**View Uploaded Photos:**
1. Open file explorer
2. Navigate to: `backend/uploads/photos/`
3. Shows uploaded photo files with timestamps

**Demo Tip:**
- "All data is now on the server and can be accessed via the REST API"
- "Photos are stored in the uploads folder with timestamped filenames"
- "The data could be exported, analyzed, or integrated with other systems"

---

### Step 11: Delete Patrol (Optional)

**Scenario:** Demonstrate the delete functionality.

**Actions:**
1. In the app, tap on a synced patrol
2. Tap **Delete icon** (trash can, top right)
3. Confirmation dialog appears:
   - "This will delete the patrol from both your device and the server. This action cannot be undone."
4. Tap **"Delete"** button (red)

**What Happens:**
- App sends DELETE request to server
- Server deletes:
  - Patrol record
  - All GPS points (cascade delete)
  - All observations (cascade delete)
  - All photo files from filesystem
- App deletes patrol from local database
- Returns to dashboard

**What You'll See:**
- Success message: "Patrol deleted from device and server"
- Patrol removed from list
- Green background on success message

**Backend Server Logs:**
```
Deleted photo: uploads/photos/20260112_103500_1768127691978.jpg
Deleted photo: uploads/photos/20260112_103800_1768127692145.jpg
Deleted photo: uploads/photos/20260112_104200_1768127692378.jpg
INFO: 127.0.0.1:50752 - "DELETE /api/v1/patrols/15" 204 No Content
```

**Demo Tip:**
- "Notice that the server also deleted the patrol and all associated files"
- "This ensures data consistency between device and server"

---

## Advanced Demo Features

### Multiple Patrols
1. Create 2-3 patrols with different observations
2. Show dashboard with multiple entries
3. Demonstrate filtering/viewing different patrols

### Offline Functionality
1. Stop the backend server
2. Create a new patrol with observations
3. Try to sync - shows error message
4. Restart server
5. Sync succeeds - demonstrates offline-first architecture

### GPS Simulation Locations (iOS Simulator)
- **City Bicycle Ride**: Realistic movement along roads
- **City Run**: Faster movement simulation
- **Freeway Drive**: Very fast movement (less realistic for beach patrol)
- **Custom Location**: Set specific coordinates (e.g., Muriwai Beach: -36.8349, 174.4517)

### Species Search
1. Open Add Observation
2. Tap "Select Species"
3. Show search functionality:
   - Type "penguin" - shows all penguin species
   - Type "petrel" - shows all petrel species
   - Demonstrates full NZ seabird database

---

## Demo Script (Condensed - 2 Minutes)

For quick demonstrations:

1. **"I'll show you the complete Beach Patrol workflow."**
2. **Start Patrol**: "Tap to start - GPS tracking begins automatically."
3. **Add Observation**: "Found a dead penguin - select species, take photo, add notes."
4. **Add Second**: "Two more alive - quick entry with photos."
5. **End Patrol**: "Stop tracking, add weather notes, calculate distance."
6. **View Details**: "Complete patrol summary with all observations and GPS data."
7. **Sync**: "Upload everything to server - works offline, syncs when ready."
8. **Success**: "All data now on server, patrol marked as synced."

**Time:** ~2 minutes
**Observations:** 2-3
**Demonstrates:** Full workflow, offline capability, photo capture, GPS tracking, server sync

---

## Demo Talking Points

### For Technical Audience
- "Built with Flutter for cross-platform capability, currently optimized for iOS"
- "Offline-first architecture using SQLite for local data persistence"
- "RESTful FastAPI backend with SQLAlchemy ORM"
- "Geolocator package for continuous GPS tracking every 10 meters"
- "Photo uploads with proper MIME type detection and server-side storage"
- "Bidirectional sync with cascade deletion for data consistency"

### For Non-Technical Audience
- "The app works completely offline - no internet required during patrols"
- "GPS automatically tracks your route so you don't have to think about it"
- "Photos are automatically tagged with location and time"
- "All your data syncs to the server when you're ready"
- "Professional patrol summaries show your complete monitoring effort"

### For Conservation/Science Audience
- "Standardized data collection for seabird mortality monitoring"
- "GPS-tagged observations enable spatial analysis"
- "Photo documentation provides verification and additional data"
- "Consistent data format enables integration with existing databases"
- "Offline capability ensures no data loss in remote locations"

---

## Troubleshooting During Demo

### "GPS distance is always 0"
- **Cause**: iOS Simulator uses fixed location by default
- **Fix**: Features → Location → City Bicycle Ride
- **Explain**: "In simulator we need to simulate movement; on real device this would track automatically"

### "Camera not available"
- **Cause**: iOS Simulator doesn't have camera
- **Fix**: Use "From Gallery" option
- **Explain**: "On a real device, you'd take photos directly; simulator lets us choose from library"

### "Sync failed"
- **Cause**: Backend server not running
- **Fix**: Start backend server
- **Explain**: "This demonstrates the offline capability - data stays safe locally until server is available"

### "Photos not uploading"
- **Cause**: MIME type issue (should be fixed)
- **Fix**: Check console logs
- **Explain**: "We've implemented proper MIME type detection for reliable photo uploads"

---

## Post-Demo Questions & Answers

### Q: "Does this work on Android?"
**A:** "The app is built with Flutter, so it's Android-ready. We've focused on iOS for this initial version, but Android support would just require testing and minor permission adjustments."

### Q: "How much data does a patrol use?"
**A:** "Very little - GPS points are just coordinates (~50 bytes each). Photos are the largest part, typically 500KB-2MB each. A typical patrol with 3-5 observations might be 3-5MB total."

### Q: "Can multiple people use the same backend?"
**A:** "Yes, the backend is designed as a centralized server. Multiple volunteers can sync to the same server, and data could be organized by user (would need to add authentication)."

### Q: "What happens if I delete the app?"
**A:** "Synced patrols are safe on the server. Unsynced patrols would be lost, which is why we encourage syncing after each patrol."

### Q: "Can I export the data?"
**A:** "The backend stores everything in SQLite, which can be easily exported to CSV, Excel, or integrated with other databases. This could be added as an app feature in the future."

### Q: "How accurate is the GPS?"
**A:** "Depends on the device and conditions. Typical accuracy is 5-10 meters with a clear sky. The app records the accuracy value with each GPS point for quality control."

---

## Demo Preparation Checklist

Before your demo:

- [ ] Backend server running and accessible
- [ ] Flutter app installed on device/simulator
- [ ] iOS Simulator location set to "City Bicycle Ride" (if using simulator)
- [ ] At least 2-3 sample photos available in simulator photo library
- [ ] Browser open to http://localhost:8000/docs for API demonstration
- [ ] Console/terminal visible (optional) to show logs
- [ ] Test complete workflow once to ensure everything works
- [ ] Clear any old demo data if you want a fresh start

---

## Additional Demo Scenarios

### Scenario 2: Injured Bird Report
- **Species**: Yellow-eyed Penguin / Hoiho
- **Count**: 1
- **Condition**: Injured
- **Notes**: "Injured wing, appears recent trauma, reported to DOC hotline 0800 362 468"
- **Demonstrates**: Handling different condition types

### Scenario 3: Large Count
- **Species**: Red-billed Gull / Tarāpunga
- **Count**: 15
- **Condition**: Alive
- **Notes**: "Large roosting group on northern beach section"
- **Demonstrates**: Counting multiple birds of same species

### Scenario 4: Multi-Day Usage
- Day 1: Create patrol with 3 observations, don't sync
- Day 2: Create another patrol with 2 observations
- Day 3: Sync both patrols together
- **Demonstrates**: Offline accumulation, batch syncing

---

## Success Metrics for Demo

A successful demo should show:

✅ **GPS Tracking**: Distance increases, GPS points recorded
✅ **Offline Storage**: Data saved without internet
✅ **Photo Capture**: Photos attached to observations
✅ **Species Database**: Easy species search and selection
✅ **Patrol Summary**: Professional, detailed report
✅ **Server Sync**: Successful upload of all data
✅ **Data Consistency**: Delete works on both device and server

---

## Next Steps After Demo

1. **Gather Feedback**: What features would users want?
2. **Test on Real Device**: GPS accuracy, camera functionality
3. **Field Testing**: Real beach patrol with volunteers
4. **Data Analysis**: Build reporting/analysis tools for backend data
5. **Deployment**: Production server, App Store submission
6. **User Training**: Create volunteer onboarding materials

---

## Contact & Support

For questions about the demo or app:
- **GitHub**: [repository-link]
- **Email**: [support-email]
- **Documentation**: See API_DOCUMENTATION.md, BRANDING_GUIDE.md
