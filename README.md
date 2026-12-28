# Dock Date

A black tile with today's date in white. Tap it on iPhone or click it in the Mac Dock to open Google Calendar. Neither version reads your events or needs its own Google sign-in.

## iPhone setup

Google Calendar's “31” is part of its artwork. iOS lets you put Dock Date on your Home Screen as a small 2×2 widget. It can't replace Google's icon in the iPhone Dock or App Library.

1. Install [Scriptable](https://apps.apple.com/app/id1405459188) and keep [Google Calendar](https://apps.apple.com/app/id909319292) installed.
2. Open [DockDate.js](https://github.com/bubblegoreproductions/Calendar/blob/main/iphone/DockDate.js) in Safari and copy the entire script using GitHub's **Copy raw file** button. You can also [open the plain text](https://raw.githubusercontent.com/bubblegoreproductions/Calendar/main/iphone/DockDate.js), select all and copy.
3. In Scriptable, tap **+**, name the script **Dock Date**, paste the code and tap **▶**. Check that the preview shows today's date, then close it and tap **Done**.
4. Touch and hold an empty spot on your Home Screen. Choose **Edit → Add Widget** (or **+**), find **Scriptable** and add the small square widget.
5. Touch and hold the widget, choose **Edit Widget** and select **Dock Date** under **Script**. Leave **When Interacting** at its default. Tap outside to finish.
6. Tap the date to check that Google Calendar opens. To hide the old “31”, hold Google's icon and choose **Remove App → Remove from Home Screen**. Keep the app installed.

If tapping fails, set **Edit Widget → Parameter** to `web` to open calendar.google.com. The default app link uses Google's undocumented `googlecalendar://` scheme.

Dock Date requests a refresh at local midnight and checks hourly for time zone changes. iOS controls the actual refresh time, so yesterday's date can linger briefly. To test the script locally with a simulated widget, run `node iphone/test.cjs`.

## Mac setup

Dock Date runs on macOS 11 or later on Apple silicon and Intel. It refreshes at local midnight, on wake and when you change time zones.

### Test the latest build

1. Open [GitHub Actions](https://github.com/bubblegoreproductions/Calendar/actions/workflows/build.yml) while signed in and select the latest successful main build.
2. Under **Artifacts**, download **Dock-Date-macos-26-smoke**. Both architectures are in the same download. Extract the outer archive, then open **Dock-Date.zip**.
3. Drag **Dock Date** into **Applications** and open it. These test builds use a local signature and have no Apple notarization. If macOS blocks it, review the build and follow the per-app steps below only if you trust it.
4. Right-click the new icon and select **Options → Keep in Dock**. Choose **Start at Login** if you want the date to stay live after a restart. Click the number to verify it opens Google Calendar before removing the old shortcut.

### Install a published release

Open **Terminal** (press Command-Space, type `Terminal`, press Return), paste this line and press Return:

```bash
curl -fsSL https://raw.githubusercontent.com/bubblegoreproductions/Calendar/main/install.sh | bash
```

Then:

1. Drag the new black icon to where you want it in the Dock.
2. If the old "31" icon is in your Dock, quit it, then right-click it and choose **Options > Remove from Dock**.

Run the same line again to update.

#### Installing without Terminal

1. Download `Dock-Date.zip` from [Releases](https://github.com/bubblegoreproductions/Calendar/releases/latest), open it, and drag **Dock Date** into Applications.
2. Open it. macOS will block it the first time, because the app is not notarized by Apple (that needs a paid developer account).
3. Go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**.

### Options

Right-click the icon in the Dock:

- **Open in Browser** opens Google Calendar in your default browser. This is the default.
- **Open in Installed Google Calendar App** appears if you installed Google Calendar as an app from Chrome or a similar browser. That app shows its own "31" icon while it is open.
- **Start at Login** is off for new installs of the latest development build. The app has to be running to keep the date current. When it is not running, the icon shows a plain calendar grid, never a wrong date.

### Turn off or remove

Right-click the icon and choose **Quit** to stop it. To remove the app, its login item and its settings:

```bash
curl -fsSL https://raw.githubusercontent.com/bubblegoreproductions/Calendar/main/install.sh | bash -s -- --uninstall
```

### If something goes wrong

This shows what the app did in the last day:

```bash
log show --last 1d --predicate 'subsystem == "io.github.bubblegoreproductions.dockdate"'
```

## Development

`./scripts/build.sh` builds the app into `build/` and needs Apple's command line tools (`xcode-select --install`). Every push to `main` is built and tested on macOS 15 and 26 by GitHub Actions. To publish a version, create a release on GitHub with a new tag such as `v1.0.1`. The same tests run, then the app is attached to the release. To roll back a bad release, delete it on GitHub; the installer then uses the one before it.

Dock Date is an independent project and is not affiliated with Google.
