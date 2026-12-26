# Dock Date

A Mac Dock icon that shows today's date and opens Google Calendar when you click it.

Google Calendar's own Dock icon always says 31, because it is a fixed picture. Dock Date draws a black tile with a bold white number and schedules a refresh at local midnight and checks it again, when your Mac wakes, and when you change time zones.

It works on macOS 11 or later, on Apple silicon and Intel. It reads no calendar data and needs no Google sign-in of its own.

## Test the latest build

1. Open [GitHub Actions](https://github.com/bubblegoreproductions/Calendar/actions/workflows/build.yml) while signed in and select the latest successful main build.
2. Under **Artifacts**, download **Dock-Date-macos-26-smoke**. Both architectures are in the same download. Extract the outer archive, then open **Dock-Date.zip**.
3. Drag **Dock Date** into **Applications** and open it. These test builds use a local signature and have no Apple notarization. If macOS blocks it, review the build and follow the per-app steps below only if you trust it.
4. Right-click the new icon and select **Options → Keep in Dock**. Choose **Start at Login** if you want the date to stay live after a restart. Click the number to verify it opens Google Calendar before removing the old shortcut.

## Install a published release

Open **Terminal** (press Command-Space, type `Terminal`, press Return), paste this line and press Return:

```bash
curl -fsSL https://raw.githubusercontent.com/bubblegoreproductions/Calendar/main/install.sh | bash
```

Then:

1. Drag the new black icon to where you want it in the Dock.
2. If the old "31" icon is in your Dock, quit it, then right-click it and choose **Options > Remove from Dock**.

Run the same line again to update.

### Installing without Terminal

1. Download `Dock-Date.zip` from [Releases](https://github.com/bubblegoreproductions/Calendar/releases/latest), open it, and drag **Dock Date** into Applications.
2. Open it. macOS will block it the first time, because the app is not notarized by Apple (that needs a paid developer account).
3. Go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**.

## Options

Right-click the icon in the Dock:

- **Open in Browser** opens Google Calendar in your default browser. This is the default.
- **Open in Installed Google Calendar App** appears if you installed Google Calendar as an app from Chrome or a similar browser. That app shows its own "31" icon while it is open.
- **Start at Login** is off for new installs of the latest development build. The app has to be running to keep the date current. When it is not running, the icon shows a plain calendar grid, never a wrong date.

## Turn off or remove

Right-click the icon and choose **Quit** to stop it. To remove the app, its login item and its settings:

```bash
curl -fsSL https://raw.githubusercontent.com/bubblegoreproductions/Calendar/main/install.sh | bash -s -- --uninstall
```

## If something goes wrong

This shows what the app did in the last day:

```bash
log show --last 1d --predicate 'subsystem == "io.github.bubblegoreproductions.dockdate"'
```

## Development

`./scripts/build.sh` builds the app into `build/` and needs Apple's command line tools (`xcode-select --install`). Every push to `main` is built and tested on macOS 15 and 26 by GitHub Actions. To publish a version, create a release on GitHub with a new tag such as `v1.0.1`. The same tests run, then the app is attached to the release. To roll back a bad release, delete it on GitHub; the installer then uses the one before it.

Dock Date is an independent project and is not affiliated with Google.
