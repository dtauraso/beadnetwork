# The editor (iPad app)

The editor is the iPad app in `swift/BeadNetwork/`, over the package in
`swift/BeadNetworkKit/`. If you have no Xcode or clone yet, see
[SETUP.md](SETUP.md) first.

## Build

```sh
open swift/BeadNetwork/BeadNetwork.xcodeproj
```

In Xcode pick a destination (an iPad simulator, or your iPad plugged in) and press
**Cmd**+**R**. The first build compiles the package from scratch and is slower.

From the command line, the same build `scripts/stop-checks.sh` runs:

```sh
xcodebuild -project swift/BeadNetwork/BeadNetwork.xcodeproj -scheme BeadNetwork \
  -destination 'generic/platform=iOS Simulator' build
```

## Scenes

The app opens the scene folders in its own Documents folder, one tab each, and says
`no scene in Documents` when there are none. Copy a seed in:

- **iPad:** in the Files app, On My iPad › BeadNetwork, drop in the seed folders
  (`topology` for the ring, `topology-phi-theta` for φ, θ, `topology-alpha`); AirDrop
  or iCloud Drive gets them there from the Mac. Xcode › Window › Devices and Simulators
  › the iPad › BeadNetwork › Download/Replace Container does the same.
- **Simulator:**

  ```sh
  D=$(xcrun simctl get_app_container booted com.dtauraso.BeadNetwork data)
  cp -R topology topology-phi-theta "$D/Documents/"
  ```

  then run the app again.

The app writes drags and view state back into those folders, not into the repo.

## Reading a scene without the app

```sh
cd swift/BeadNetworkKit
swift run ReadScene ../../topology          # text
swift run ReadScene -json ../../topology    # JSON
```

## Logs

The app logs through `os.Logger` and marks its work with signposts: watch them in
Console.app (filter on the app), or record them in Instruments.
