# LOCUS

A native iOS app (SwiftUI, MapKit, CoreLocation, SwiftData) for browsing a map, searching places, saving locations, and preparing coordinates and GPX files for Xcode's location simulation.

**What the phone alone can't do.** iOS does not let an app running on the phone change the location other apps (Maps, Snapchat, and so on) receive, and LOCUS uses no private APIs. What Apple *does* allow is setting the location from a computer over USB through its developer tools. LOCUS picks the point and gives you the exact command (and a GPX file) to push it. See "Show the location in all apps" below.

## Requirements

- A Mac with **Xcode 16 or newer** (the project uses Xcode 16's folder-synchronized groups).
- iOS 18+ deployment target. iPhone only, portrait and landscape.
- Bundle identifier: `com.yusifgurbanzade.locus`. No third-party dependencies.

## Run in the Simulator

1. Open `LOCUS.xcodeproj`.
2. Pick any iPhone simulator at the top of the window and press **Run** (Cmd+R).
3. In the Simulator, use **Features > Location > Custom Location…** to give LOCUS an "actual" location.

Command line (this is the check to run first on your Mac):

```bash
xcodebuild -project LOCUS.xcodeproj -scheme LOCUS \
  -destination 'generic/platform=iOS Simulator' build
```

## Install on your iPhone 12

1. **Enable Developer Mode on the phone:** Settings > Privacy & Security > Developer Mode > On. The phone restarts and asks you to confirm.
2. Connect the iPhone to the Mac with a cable and tap **Trust** on the phone.
3. In Xcode, sign in with your Apple ID: Xcode > Settings > Accounts > **+**.
4. Select the **LOCUS** project, then the **LOCUS** target > **Signing & Capabilities**. Keep **Automatically manage signing** on and choose your **Team** (your Personal Team is fine).
5. Choose your iPhone at the top of the window and press **Run**.
6. If iOS says the developer is not trusted: Settings > General > VPN & Device Management > your Apple ID > **Trust**. Run again.
7. Allow location access when LOCUS asks (While Using the App).

With a free Apple ID the install stops working after 7 days. Run it again from Xcode to refresh it. If Xcode reports the bundle identifier is unavailable, change it in Signing & Capabilities to something unique, such as `com.yusifgurbanzade.locus.dev`.

Command-line device build, if you prefer:

```bash
xcodebuild -project LOCUS.xcodeproj -scheme LOCUS \
  -destination 'generic/platform=iOS' -allowProvisioningUpdates \
  DEVELOPMENT_TEAM=YOURTEAMID build
```

## Show the location in all apps (from a Mac)

This uses Apple's developer location service through the open-source `pymobiledevice3` tool. It needs a Mac, a USB cable and Developer Mode on the iPhone. I couldn't test it here (no Mac or iPhone), and flags can change between releases.

One-time setup:

1. iPhone: Settings > Privacy & Security > Developer Mode > On. Connect it by cable and tap **Trust**.
2. `python3 -m pip install -U pymobiledevice3`
3. `pymobiledevice3 mounter auto-mount`

Every time:

1. Terminal 1: `./tools/locus-push.sh tunnel` (leave it open).
2. In LOCUS pick a place, open **Develop**, tap **Copy Mac command**, paste it in Terminal 2. Or run `./tools/locus-push.sh set LAT LON`. Leave it running.
3. Open Maps on the iPhone to check. To stop, press Ctrl+C, then `./tools/locus-push.sh clear`.

Limits: some apps detect or forbid fake locations, your IP address and Wi-Fi can still reveal your real area, and the location resets if the phone reboots.

## Using the GPX workflow

1. In LOCUS, tap the map or search for a place, then tap **Develop** in the panel (or open the Develop tab).
2. Optionally name the waypoint, then tap **Share GPX file** and send it to your Mac (AirDrop or Files).
3. **Import into an Xcode project:** File > Add Files to "YourApp"… > pick the `.gpx` > tick **Copy items if needed** > Add.
4. **Use it while debugging:** run your own app from Xcode (Simulator or a connected iPhone), click the location arrow in the debug bar, and choose the GPX file.
5. **Use it on every run:** Product > Scheme > Edit Scheme > Run > Options > Default Location > choose the GPX file.

For the Simulator you can also skip GPX and paste the copied command into Terminal: `xcrun simctl location booted set LAT,LON`.

## Features

- Map-first interface: actual location, tap-to-select with animated marker, standard/hybrid/satellite styles, zoom controls, compass.
- Search with live suggestions and full results from MapKit Local Search (no hardcoded data). Loading, offline, unavailable and no-results states are handled.
- Reverse geocoding of every selected point, with retry on failure.
- Saved locations (SwiftData): save, rename, favourite, delete, copy coordinates, show on map. An optional sample entry is clearly labelled "Sample data".
- Separate **Actual** and **Selected** location status with permission, Location Services, restricted, denied, reduced-accuracy and GPS-wait states.
- Development Mode: coordinate display, Mac command for all-app location, GPX 1.1 export, simctl command, in-app session timer, Xcode instructions.
- Dark by default, with light and system appearance in Settings. Haptics, spring transitions, Dynamic Type text styles, VoiceOver labels, Reduce Motion respected.

## Structure

```
LOCUS/
├── LOCUS.xcodeproj
├── project.yml                  XcodeGen fallback
├── tools/locus-push.sh          pushes a location to a USB-connected iPhone from a Mac
└── LOCUS/
    ├── App/         LOCUSApp, AppState, RootView
    ├── Models/      SavedLocation (SwiftData), LocationData (value types)
    ├── Services/    LocationManager, GeocodingService, SearchService, GPXExportService
    ├── Views/       MainMapView, SearchView, LocationsView, DevelopmentModeView, SettingsView
    ├── Components/  SearchBar, LocationMarker, LocationPanel, BottomNavigation, LocationStatusCard, Controls
    ├── Theme/       Colors, Typography
    ├── Resources/   Assets.xcassets (AppIcon, AccentColor)
    └── Info.plist   NSLocationWhenInUseUsageDescription only
```

Permissions: only `NSLocationWhenInUseUsageDescription`. No background location. Remaining Info.plist keys are generated from build settings.

## If something doesn't build

- **Swift 6 concurrency errors:** the target uses Swift language mode 6. If Xcode reports a strict-concurrency error that blocks the build, set **Build Settings > Swift Language Version** to **Swift 5**. Behaviour is unchanged.
- **Xcode can't open the project:** install XcodeGen (`brew install xcodegen`) and run `xcodegen` in this folder. It regenerates the project from `project.yml`.
- **Search returns nothing in the Simulator:** MapKit search needs network access. Check the Mac's connection.
