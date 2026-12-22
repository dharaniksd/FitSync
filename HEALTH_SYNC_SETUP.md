# Health Sync & Attendance Integration Setup Guide

## Overview
This guide covers integrating Apple Health, Apple Watch, Renpho Scale, and Attendance Tracking into your GYM app.

## Files Created

### 1. **HealthKitManager.swift**
Location: `GYM/Helpers/HealthKitManager.swift`
- Handles Apple Health sync
- Saves workouts with calories, exercises, and volume
- Fetches weight data from Apple Health

### 2. **WatchConnectivityManager.swift**
Location: `GYM/Helpers/WatchConnectivityManager.swift`
- Manages Apple Watch connectivity
- Sends real-time workout data
- Handles watch session communication

### 3. **RenphoHealthManager.swift**
Location: `GYM/Helpers/RenphoHealthManager.swift`
- Integrates Renpho smart scale API
- Syncs weight measurements
- Stores weight history

### 4. **AttendanceRecord.swift**
Location: `GYM/Models/AttendanceRecord.swift`
- Data model for tracking workout attendance
- Stores date, duration, notes, and session reference

### 5. **AttendanceCalendarView.swift**
Location: `GYM/Views/AttendanceCalendarView.swift`
- Visual calendar for attendance tracking
- Shows streaks and monthly statistics
- Edit and manage attendance records

## Configuration Steps

### Step 1: Add Xcode Capabilities

1. **Open Project Settings**
   - Select your project in Xcode
   - Select "GYM" target
   - Go to "Signing & Capabilities"

2. **Add HealthKit Capability**
   - Click "+ Capability"
   - Search for "HealthKit"
   - Select and add it
   - Check all permission boxes:
     - ☑ Health Records
     - ☑ Workouts

3. **Add Background Modes**
   - Click "+ Capability"
   - Search for "Background Modes"
   - Check:
     - ☑ Background fetch
     - ☑ Remote notifications

4. **Add Watch Connectivity (iOS only)**
   - Click "+ Capability"
   - Search for "WatchKit"
   - Add it (automatic for watch app)

### Step 2: Update Info.plist

Add the following keys to `Info.plist`:

```xml
<key>NSHealthShareUsageDescription</key>
<string>We need access to your health data to sync workouts and weight measurements.</string>

<key>NSHealthUpdateUsageDescription</key>
<string>We need to save your workout data to Apple Health.</string>

<key>UIBackgroundModes</key>
<array>
    <string>fetch</string>
    <string>remote-notification</string>
</array>
```

### Step 3: Configure Renpho API (Optional)

If using Renpho smart scale:

1. **Get API Credentials**
   - Visit https://www.renpho.com/api
   - Register for developer access
   - Get your API key and User ID

2. **Store Credentials Securely**
   - Add to Settings/ConfigurationView:
   ```swift
   @AppStorage("renpho_user_id") var renphoUserId = ""
   @AppStorage("renpho_api_key") var renphoApiKey = ""
   ```

3. **Connect in App**
   - In SettingsView, add Renpho setup
   - Call: `RenphoHealthManager.shared.connect(userId: id, apiKey: key)`

### Step 4: Update GYMApp.swift (if needed)

Ensure data models are included in container:

```swift
@main
struct GYMApp: App {
    let container = ModelContainer(
        for: [
            Exercise.self,
            WorkoutSession.self,
            WorkoutTemplate.self,
            AttendanceRecord.self,  // Add this
            // ... other models
        ]
    )
    
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}
```

## Feature Usage

### Health Sync Status
- Visible in ActiveSessionView
- Shows connection status to Apple Health and Watch
- Auto-saves workouts on completion

### Attendance Tracking
- Access from "Attendance" tab in sidebar
- View monthly calendar with color-coded attendance
- Track current and longest streaks
- Add notes to sessions

### Workout Data Synced
- **To Apple Health:**
  - Duration
  - Calories burned
  - Exercise count
  - Total volume
  
- **To Apple Watch:**
  - Real-time duration
  - Exercise count
  - Volume data
  - Estimated calories

- **From Renpho:**
  - Weight measurements
  - Historical data (3 months)
  - BMI calculations (if available)

## Troubleshooting

### HealthKit Not Working
- [ ] Check device has iOS 15+
- [ ] Verify HealthKit capability is enabled
- [ ] Check Info.plist permissions
- [ ] User must authorize in Health app
- [ ] Check Privacy → Health in Settings

### Apple Watch Not Syncing
- [ ] Verify watch is paired
- [ ] Check WatchKit capability
- [ ] Ensure watch app exists or disable Watch connectivity
- [ ] Both devices must have app installed

### Renpho Connection Issues
- [ ] Verify API key is correct
- [ ] Check internet connection
- [ ] Validate User ID format
- [ ] Check Renpho API status

## Testing

### Test HealthKit Sync
1. Start a workout in app
2. Complete workout
3. Open Apple Health app
4. Check "Workouts" section
5. Verify your workout appears

### Test Apple Watch
1. Start workout on iPhone with watch nearby
2. If watch app exists, verify data sync
3. Check WatchConnectivity logs in Xcode

### Test Attendance
1. Go to Attendance tab
2. Verify current month shows
3. Complete a workout
4. Check calendar updates
5. Verify streak counter

## Best Practices

1. **Privacy First**
   - Only request necessary permissions
   - Respect user's Health app privacy choices
   - Don't share health data externally

2. **Sync Optimization**
   - Sync only on successful workout completion
   - Cache weight data locally
   - Use background fetch for periodic updates

3. **Error Handling**
   - Show user-friendly error messages
   - Retry failed syncs automatically
   - Log errors for debugging

4. **User Experience**
   - Show sync status clearly
   - Provide visual feedback on success
   - Allow offline operation

## Next Steps

1. Test all features thoroughly
2. Monitor sync success rates
3. Gather user feedback
4. Optimize based on usage patterns
5. Consider adding:
   - Weight trend charts
   - Workout sharing
   - Achievement notifications
   - Health goal tracking

## Support

For issues or questions:
- Check Apple Health documentation
- Review WatchKit guide
- Consult Renpho API docs
- Check app logs in Xcode Console
