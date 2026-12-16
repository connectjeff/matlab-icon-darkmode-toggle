# MATLAB Icon Dark Mode Toggle

A small macOS app that switches the MATLAB application icon between its original appearance and a dark rounded icon. Run the app again to switch back. The dark icon uses a MATLAB installer logo from your local MATLAB installation.

## Build and run

Requires macOS, MATLAB, and the Xcode command-line tools (`xcode-select --install`). In Terminal:

```sh
./build.sh
open 'MATLAB Icon Toggle.app'
```

The build script looks for an installer icon inside an Apple silicon MATLAB installation in `/Applications`. If it cannot find one, pass the path to an installer `.icns` file:

```sh
./build.sh '/Volumes/matlab_R2026b_macOSAppleSilicon/InstallForMacOSAppleSilicon.app/Contents/Resources/membrane.icns'
```

If exactly one `MATLAB_R*.app` is in `/Applications`, the app selects it automatically. Otherwise it asks you to select an app. Finder or the Dock may take a moment to refresh. The generated icon stays dark regardless of the macOS appearance setting.

The app changes the Finder custom icon on the application, not MATLAB's bundled icon resource. It keeps a fingerprint in `~/Library/Application Support/MATLAB Icon Toggle` and refuses to replace or remove a custom icon that it did not install or that has changed. If permissions prevent the change, run it from an account that can modify the MATLAB application. MATLAB updates may remove or replace the custom icon.

The generated app and MATLAB's icon artwork are not included in this repository; the build copies the icon from your local installation. MATLAB and its logo are trademarks of The MathWorks, Inc. This project is not affiliated with MathWorks.
