# Beach Patrol App - Branding Guide

## App Identity

### App Name
**Beach Patrol** - Monitor seabird mortality along New Zealand coastlines

### Tagline
"Protecting New Zealand's seabirds, one patrol at a time"

### Organization
Birds New Zealand

---

## Brand Colors

The app currently uses a blue-green coastal theme that reflects the ocean and beach environment:

### Primary Colors
```dart
// lib/main.dart - Current theme colors
primarySwatch: Colors.blue  // Ocean blue
colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue)
```

### Recommended Color Palette
For consistent branding across the app:

- **Primary (Ocean Blue)**: `#2196F3` - Reflects the ocean
- **Secondary (Sand Beige)**: `#D7CCC8` - Represents the beach
- **Accent (Seabird Teal)**: `#00897B` - Natural coastal color
- **Success (Green)**: `#4CAF50` - For sync success states
- **Warning (Orange)**: `#FF9800` - For pending sync states
- **Error (Red)**: `#F44336` - For errors and dead bird observations
- **Background**: `#FAFAFA` - Light, clean background

### Usage Guidelines
- Use Ocean Blue for primary actions (Start Patrol, Add Observation)
- Use Seabird Teal for sync status and GPS indicators
- Use Sand Beige for secondary backgrounds and cards
- Use semantic colors (green/orange/red) for status indicators

---

## App Icon Design

### Icon Concept
The app icon should represent:
1. **Seabirds** - The focus of the monitoring
2. **Beach/Coastal** - The environment being patrolled
3. **Conservation** - The purpose of the app

### Recommended Design Elements

**Option 1: Stylized Seabird**
- Simple silhouette of a seabird (penguin, albatross, or gull)
- Circular background with gradient from ocean blue to sky blue
- Clean, minimalist design suitable for iOS

**Option 2: Location Pin + Seabird**
- GPS location pin icon
- Seabird silhouette inside or overlapping the pin
- Represents location tracking + bird observation

**Option 3: Patrol Badge**
- Shield or circular badge design
- Seabird wings or silhouette
- "BP" or bird icon in center
- Gives official "patrol" feeling

### Icon Specifications

**iOS Requirements:**
- 1024x1024px (App Store)
- 180x180px (@3x iPhone)
- 120x120px (@2x iPhone)
- 167x167px (@2x iPad Pro)

**Design Guidelines:**
- No transparency (solid background)
- Avoid text (icon should work at small sizes)
- High contrast for visibility
- Rounded corners applied automatically by iOS

---

## How to Add App Icon to Flutter

### Method 1: Manual Icon Addition (iOS)

1. **Create Icon Files:**
   - Use a tool like [appicon.co](https://appicon.co) or [makeappicon.com](https://makeappicon.com)
   - Upload your 1024x1024px master icon
   - Download the iOS icon set

2. **Add to Xcode:**
   ```bash
   # Open the iOS project in Xcode
   open ios/Runner.xcworkspace
   ```

3. **Replace Icons:**
   - In Xcode, navigate to `Runner` > `Assets.xcassets` > `AppIcon`
   - Drag and drop the icon files into their respective slots
   - Or right-click `AppIcon` and select "Show in Finder", then replace files

### Method 2: Using flutter_launcher_icons Package (Recommended)

1. **Add Package:**
   ```yaml
   # Add to pubspec.yaml under dev_dependencies
   dev_dependencies:
     flutter_launcher_icons: ^0.13.1
   ```

2. **Configure Icons:**
   ```yaml
   # Add to pubspec.yaml
   flutter_launcher_icons:
     android: true
     ios: true
     image_path: "assets/icons/app_icon.png"  # Your 1024x1024 icon
     remove_alpha_ios: true
   ```

3. **Place Icon File:**
   ```bash
   # Create assets directory
   mkdir -p assets/icons

   # Copy your 1024x1024 icon to:
   # assets/icons/app_icon.png
   ```

4. **Generate Icons:**
   ```bash
   flutter pub get
   flutter pub run flutter_launcher_icons
   ```

---

## Logo Design for Marketing

### Primary Logo
- Horizontal layout: Seabird icon + "Beach Patrol" text
- Use ocean blue (#2196F3) for text
- Icon can be simplified version of app icon

### Logo Variations
1. **Full Logo**: Icon + "Beach Patrol" + "Birds New Zealand"
2. **Short Logo**: Icon + "Beach Patrol"
3. **Icon Only**: For small spaces

### File Formats Needed
- **Vector**: SVG, PDF (for scaling)
- **Raster**: PNG with transparent background (various sizes)

---

## Typography

### Primary Font
The app uses the system default (San Francisco on iOS), which is recommended for:
- Excellent readability
- Native iOS feel
- Automatic accessibility support

### Font Hierarchy (Current Implementation)
```dart
// lib/main.dart uses Material Design 3 text theme
textTheme: const TextTheme(
  headlineSmall: TextStyle(fontWeight: FontWeight.bold),  // Patrol dates
  titleLarge: TextStyle(fontWeight: FontWeight.bold),     // Section headers
  bodyLarge: TextStyle(),                                  // Body text
  bodySmall: TextStyle(),                                  // Secondary text
)
```

### Text Styles in App
- **Headlines**: Bold, for patrol dates and screen titles
- **Body**: Regular weight for information display
- **Captions**: Smaller, lighter for metadata (time, GPS coordinates)

---

## UI Components Branding

### Cards
- Rounded corners (8px radius)
- Subtle shadow for depth
- White background on light grey base

### Buttons
- **Primary**: Filled with ocean blue, white text
- **Secondary**: Outlined, blue border
- **Danger**: Red for delete actions

### Icons
- Material Icons (consistent with Material Design)
- Ocean blue color for primary actions
- Grey for inactive states
- Green for success, orange for warnings

### Status Indicators
- **Synced**: Green checkmark, "Synced" label
- **Pending**: Orange upload icon, "Pending sync" label
- **Failed**: Red error icon, "Sync failed" label

---

## Splash Screen / Launch Screen

The app currently uses a default launch screen. To customize:

### iOS Launch Screen

1. **Edit Storyboard:**
   ```bash
   open ios/Runner/Base.lproj/LaunchScreen.storyboard
   ```

2. **Recommended Design:**
   - Ocean blue background (#2196F3)
   - White app icon or seabird silhouette in center
   - "Beach Patrol" text below icon (white)
   - Keep it simple - launch screens display briefly

### Alternative: Native Splash Package
```yaml
dev_dependencies:
  flutter_native_splash: ^2.3.0

flutter_native_splash:
  color: "#2196F3"
  image: assets/icons/splash_icon.png
  android: true
  ios: true
```

---

## Screenshots for App Store

When preparing for deployment, create these screenshots:

### Required Sizes (iOS)
- iPhone 6.5" (1284 x 2778 px) - iPhone 14 Pro Max
- iPhone 5.5" (1242 x 2208 px) - iPhone 8 Plus

### Recommended Screenshots
1. **Dashboard Screen**: Shows list of completed patrols
2. **Active Patrol Screen**: GPS tracking in progress
3. **Add Observation Screen**: Bird species selection and photo
4. **Patrol Detail Screen**: Comprehensive patrol summary with stats
5. **Sync Success**: Data being uploaded to server

### Screenshot Captions
- "Track your entire patrol route with GPS"
- "Record bird observations with photos and location"
- "Works offline - sync when you're ready"
- "Professional patrol summaries and statistics"

---

## App Store Listing

### Short Description (30 characters)
"Monitor seabird mortality"

### Full Description
```
Beach Patrol helps Birds New Zealand volunteers monitor seabird mortality along New Zealand's coastlines.

KEY FEATURES:
• GPS Tracking - Automatically track your entire patrol route
• Bird Observations - Record species, count, condition, and photos
• Offline First - Works without internet, sync when ready
• Photo Documentation - Capture and geo-tag bird observations
• Professional Reports - View detailed patrol summaries

PERFECT FOR:
✓ Beach patrol volunteers
✓ Conservation researchers
✓ Citizen scientists
✓ Wildlife monitoring teams

DATA COLLECTION:
📍 GPS route tracking throughout patrol
📸 Photo observations with location tagging
🐧 Comprehensive bird species database
☁️ Weather and beach condition notes

Built in partnership with Birds New Zealand to support seabird conservation efforts across Aotearoa New Zealand.
```

### Keywords
- Seabird monitoring
- Beach patrol
- Wildlife conservation
- Bird observation
- GPS tracking
- New Zealand birds
- Citizen science
- Environmental monitoring

### Category
- **Primary**: Education
- **Secondary**: Reference or Productivity

---

## Asset Files Needed

To complete the branding, you'll need to create or commission:

### Essential Assets
1. **App Icon**: 1024x1024px PNG, no transparency
2. **Splash Screen Image**: 512x512px PNG, transparent background (for centered display)

### Optional Assets
3. **Logo Files**: SVG vector logo for documents
4. **Screenshots**: 5 screenshots of key app features (see above)
5. **Promotional Graphics**: Banner images for web/social media

### Design Tools (Free Options)
- **Figma**: Full-featured design tool (free tier available)
- **Canva**: Easy icon and graphics creation
- **GIMP**: Free Photoshop alternative
- **Inkscape**: Free vector graphics editor

---

## Current Branding Status

✅ **Completed:**
- App display name set to "Beach Patrol App"
- Blue ocean theme implemented
- Material Design 3 components
- Consistent UI/UX across screens

⏳ **Pending:**
- Custom app icon (currently using Flutter default)
- Custom splash screen (currently default white)
- App Store screenshots
- Marketing assets

---

## Next Steps for Branding

1. **Create App Icon:**
   - Design a 1024x1024px icon using recommended concept
   - Use [appicon.co](https://appicon.co) to generate all required sizes
   - Add to project using Method 2 (flutter_launcher_icons)

2. **Customize Launch Screen:**
   - Create a simple, branded splash screen
   - Use flutter_native_splash package for easy implementation

3. **Generate Screenshots:**
   - Run app on iPhone simulator
   - Navigate to key screens
   - Take screenshots (Cmd+S in simulator)
   - Annotate with captions if needed

4. **Prepare for App Store:**
   - Write app description
   - Create promotional text
   - Prepare privacy policy
   - Set up App Store Connect listing

---

## Brand Voice & Messaging

### Tone
- **Professional** - This is scientific data collection
- **Accessible** - Easy for volunteers to understand
- **Conservation-focused** - Emphasize environmental impact
- **Supportive** - Helping volunteers do important work

### Key Messages
- "Every observation helps protect New Zealand's seabirds"
- "Professional tools for citizen scientists"
- "Reliable offline tracking, sync when you're ready"
- "Built for volunteers, by conservationists"

### Writing Style
- Use clear, simple language
- Avoid jargon (or explain it when necessary)
- Be encouraging and positive
- Focus on the conservation impact
