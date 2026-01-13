# Automatic Sync Testing Guide

## Overview

The Beach Patrol app now features **automatic background sync** that:
- Works completely offline for data collection
- Monitors internet connectivity in the background
- Automatically syncs all pending patrols when internet connection is restored
- Shows notifications when auto-sync happens

## Implementation Details

### New Components

1. **ConnectivityService** (`lib/services/connectivity_service.dart`)
   - Monitors network connectivity using `connectivity_plus` package
   - Detects when device transitions from offline to online
   - Provides callback for connection state changes

2. **Dashboard Updates** (`lib/screens/dashboard_screen.dart`)
   - Initializes connectivity monitoring on app start
   - Shows WiFi status icon in app bar (white = online, orange = offline)
   - Triggers automatic sync when connection is restored
   - Displays notification when auto-sync occurs

### Features Added

- ✅ Continuous connectivity monitoring
- ✅ WiFi/network status indicator in app bar
- ✅ Automatic sync when connection restored
- ✅ User notification when auto-sync starts
- ✅ Handles multiple pending patrols
- ✅ Silent operation when no pending data

---

## Testing Workflow

### Test 1: Complete Offline-to-Online Flow

This test simulates the real-world scenario where a user collects data without internet and later syncs when connection is available.

#### Step 1: Stop Backend Server (Simulate No Internet)

```bash
# Find and kill backend server process
pkill -f "uvicorn app.main:app"

# Verify server is stopped
curl http://localhost:8000/health
# Should return: "Connection refused" or similar error
```

#### Step 2: Create Patrol Offline

1. **In the app:**
   - Notice the WiFi icon in the app bar should show **offline** (wifi_off icon, orange)
   - Tap **"Start Patrol"**
   - Add 2-3 bird observations with photos
   - Tap **"End Patrol"**
   - Fill in weather and notes
   - Confirm the patrol is saved

2. **Verify offline storage:**
   - Return to Dashboard
   - See the new patrol with **orange cloud icon** (pending sync)
   - The "Pending Sync" count should show **1**

#### Step 3: Try Manual Sync (Should Fail)

1. Tap the **sync button** (cloud upload icon)
2. Should see error message: "Cannot connect to server. Please check your internet connection."
3. Patrol remains in "pending" status (orange icon)

#### Step 4: Restore Internet Connection

```bash
# Start backend server
cd backend
source venv/bin/activate
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

#### Step 5: Observe Automatic Sync

**What Should Happen Automatically:**

1. **Within 5-10 seconds:**
   - App detects server is available
   - WiFi icon changes to **online** (wifi icon, white)
   - Blue snackbar appears: "Internet connected. Auto-syncing 1 patrol(s)..."
   - Sync indicator (spinning circle) appears in app bar

2. **During sync:**
   - Console logs show:
     ```
     flutter: Internet connection restored
     flutter: Successfully uploaded [N] GPS points
     flutter: Photo uploaded successfully: [filename]
     flutter: Successfully uploaded [N] observations
     ```

3. **After sync completes:**
   - Green snackbar: "All patrols synced successfully"
   - Patrol icon changes from orange to **green** (synced)
   - "Pending Sync" count changes to **0**

#### Step 6: Verify Data on Server

```bash
# Open browser to API docs
open http://localhost:8000/docs

# Or check database directly
sqlite3 backend/beach_patrol.db
sqlite> SELECT * FROM patrols;
sqlite> SELECT * FROM observations;
sqlite> .quit

# Check uploaded photos
ls backend/uploads/photos/
```

---

### Test 2: Multiple Pending Patrols

This test verifies the app can handle syncing multiple patrols at once.

#### Steps:

1. **Stop backend server**
   ```bash
   pkill -f "uvicorn app.main:app"
   ```

2. **Create 3 patrols offline:**
   - Patrol 1: 2 observations
   - Patrol 2: 1 observation
   - Patrol 3: 3 observations

3. **Verify all 3 are pending:**
   - Dashboard shows "Pending Sync: 3"
   - All have orange cloud icons

4. **Start backend server:**
   ```bash
   cd backend
   source venv/bin/activate
   uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
   ```

5. **Watch automatic sync:**
   - Blue notification: "Internet connected. Auto-syncing 3 patrol(s)..."
   - All 3 patrols sync sequentially
   - All change to green (synced)
   - Success message: "All patrols synced successfully"

---

### Test 3: No Pending Data

This test verifies the app doesn't show unnecessary notifications when there's nothing to sync.

#### Steps:

1. **Ensure all patrols are synced** (all green icons)

2. **Stop backend server:**
   ```bash
   pkill -f "uvicorn app.main:app"
   ```

3. **Start backend server:**
   ```bash
   cd backend
   source venv/bin/activate
   uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
   ```

4. **Expected behavior:**
   - WiFi icon changes from offline to online
   - **No sync notification** appears
   - No automatic sync triggered
   - Console may show: "Internet connection restored" (but no sync activity)

---

### Test 4: Connection Lost During Use

This test verifies the app shows correct status when connection is lost.

#### Steps:

1. **With backend running:**
   - App shows WiFi online icon (white)

2. **Stop backend server while app is open:**
   ```bash
   pkill -f "uvicorn app.main:app"
   ```

3. **Expected behavior:**
   - WiFi icon changes to offline (orange)
   - Console shows: "Internet connection lost"
   - App continues to work normally for data collection

4. **Create a patrol:**
   - Start patrol, add observations, end patrol
   - Patrol saved as "pending" (orange)

5. **Restart backend:**
   ```bash
   cd backend
   source venv/bin/activate
   uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
   ```

6. **Automatic sync occurs:**
   - WiFi online, patrol syncs automatically

---

## iOS Simulator Testing Notes

### Simulating Network Conditions

The iOS Simulator doesn't have a built-in way to simulate network loss, but you can:

1. **Stop/Start Backend Server** (Recommended for testing)
   - Stop: `pkill -f "uvicorn"`
   - Start: `uvicorn app.main:app --reload`

2. **Use Network Link Conditioner** (macOS)
   - System Preferences → Developer → Network Link Conditioner
   - Profiles: 100% Loss, Very Bad Network, etc.

3. **Disconnect Mac from Internet**
   - Turn off WiFi on your Mac
   - App will detect no connectivity
   - Turn WiFi back on to restore

### Expected Behavior in Simulator

- **No Network**: WiFi icon shows offline (orange)
- **Network Available**: WiFi icon shows online (white)
- **Connection Restored**: Auto-sync triggers within 5-10 seconds

---

## Real Device Testing

For more realistic testing, use a physical iOS device:

### Steps:

1. **Install app on device:**
   ```bash
   flutter run
   # Select physical device from list
   ```

2. **Connect to same WiFi as your Mac:**
   - Ensure device and Mac are on same network
   - Backend URL should be: `http://[YOUR_MAC_IP]:8000`
   - Update `api_service.dart` if needed

3. **Test with Airplane Mode:**
   - Enable Airplane Mode
   - Create patrols (offline)
   - Disable Airplane Mode
   - Watch automatic sync

4. **Test with WiFi toggle:**
   - Turn off WiFi
   - Create patrols
   - Turn on WiFi
   - Automatic sync

---

## Troubleshooting

### Auto-sync not triggering

**Check:**
1. Is backend server running? `curl http://localhost:8000/health`
2. Are there pending patrols? (Orange icons on dashboard)
3. Check console logs for connectivity events
4. Try manual sync first to verify server is reachable

**Fix:**
- Ensure backend server is accessible
- Check `api_service.dart` has correct `baseUrl`
- Verify connectivity monitoring is active (check console logs)

### WiFi indicator stuck on offline

**Check:**
- Console for connectivity events
- Try toggling WiFi on Mac
- Restart app

**Fix:**
```bash
# Hot reload app
r (in terminal running flutter)

# Or hot restart
R
```

### Sync fails with error

**Check:**
- Backend server logs for errors
- Database permissions
- Photo upload directory exists

**Common errors:**
- "Cannot connect to server" → Backend not running
- "Failed to upload GPS points" → Database issue
- "Photo upload failed" → Check `backend/uploads/photos/` directory

### Multiple sync notifications

**Issue:** If connectivity flaps (on/off/on rapidly), multiple syncs may trigger

**Normal behavior:**
- First sync will complete
- Subsequent syncs will see no pending data and skip

**If problematic:**
- Add debouncing to connectivity service (wait 2-3 seconds before triggering sync)

---

## Console Log Examples

### Successful Auto-Sync

```
flutter: Internet connection restored
flutter: Successfully uploaded 26 GPS points
flutter: Attempting to upload photo: /path/to/photo.jpg
flutter: File exists, size: 1184547 bytes
flutter: Detected MIME type: image/jpeg
flutter: Uploading file: photo.jpg, type: image/jpeg
flutter: Photo upload response: 200
flutter: Photo uploaded successfully: 20260112_103500_1768127691978.jpg
flutter: Successfully uploaded 2 observations
```

### Backend Logs

```
INFO:     127.0.0.1:50740 - "POST /api/v1/patrols/" 201 Created
INFO:     127.0.0.1:50741 - "POST /api/v1/patrols/15/gps" 201 Created
INFO:     127.0.0.1:50742 - "POST /api/v1/photos/upload" 200 OK
INFO:     127.0.0.1:50743 - "POST /api/v1/observations/bulk" 201 Created
```

### Connection Lost

```
flutter: Internet connection lost
```

### No Pending Data

```
flutter: Internet connection restored
(No sync messages - nothing to sync)
```

---

## Feature Summary

### What Works

✅ **Offline data collection**
- Create patrols without internet
- Add observations with photos
- All data stored locally in SQLite

✅ **Automatic sync**
- Detects when internet is restored
- Syncs all pending patrols automatically
- No user action required

✅ **User feedback**
- WiFi status indicator in app bar
- Notifications when auto-sync starts
- Success/failure messages

✅ **Manual sync option**
- Users can still trigger sync manually
- Useful for immediate sync when online

✅ **Graceful degradation**
- App works perfectly offline
- Syncs when possible
- Clear status indicators

### User Experience

**Offline scenario:**
1. User goes to beach (no internet)
2. Starts patrol
3. Records bird observations with photos
4. Ends patrol
5. App saves everything locally (orange pending icon)

**Back online:**
1. User returns to car/office (WiFi available)
2. App detects internet
3. Shows notification: "Auto-syncing patrols..."
4. All data uploads automatically
5. Green checkmark shows sync complete

**No user action required!**

---

## Next Steps

### Potential Enhancements

1. **Periodic auto-sync**
   - Check for pending data every 15 minutes when online
   - Silent sync in background

2. **Sync on app launch**
   - Auto-sync pending data when app opens (if online)

3. **Retry logic**
   - Auto-retry failed syncs
   - Exponential backoff

4. **Batch size limits**
   - For large numbers of patrols, sync in batches
   - Prevents timeout issues

5. **Progress indicator**
   - Show progress: "Syncing patrol 2 of 5..."

6. **WiFi-only option**
   - Setting to only sync on WiFi (not cellular data)

7. **Sync history**
   - Log of sync attempts
   - Last successful sync time

---

## Technical Details

### Connectivity Detection

Uses `connectivity_plus` package:
- Monitors: WiFi, Mobile Data, Ethernet, None
- Platform-specific implementations (iOS/Android)
- Stream-based updates for real-time monitoring

### How It Works

1. **App Launch:**
   ```dart
   initState() {
     _initConnectivityMonitoring();
   }
   ```

2. **Monitor Changes:**
   ```dart
   ConnectivityService.instance.startMonitoring((isConnected) {
     if (isConnected) {
       _autoSyncOnConnectionRestore();
     }
   });
   ```

3. **Trigger Sync:**
   ```dart
   Future<void> _autoSyncOnConnectionRestore() async {
     final pendingCount = _patrols.where((p) => p.syncStatus == 'pending').length;
     if (pendingCount > 0) {
       await _syncAllPatrols();
     }
   }
   ```

4. **Cleanup:**
   ```dart
   dispose() {
     ConnectivityService.instance.stopMonitoring();
   }
   ```

### Performance Considerations

- Connectivity monitoring is lightweight (uses system APIs)
- Sync only triggers on connection **restoration** (not continuous)
- No battery drain when offline
- Minimal CPU usage

---

## Acceptance Criteria

The automatic sync feature is complete when:

✅ App works completely offline for data collection
✅ App detects when internet connection is restored
✅ App automatically syncs all pending patrols without user action
✅ User sees clear feedback (notifications, status icons)
✅ Manual sync still available as fallback
✅ No sync triggered when no pending data
✅ Multiple pending patrols sync correctly
✅ Connectivity status visible in UI

---

**Feature implemented:** ✅ Complete
**Test status:** Ready for user testing
**Documentation:** Complete
