# Runs

<p align="center">
  <img src="Runs/Assets.xcassets/AppIcon.appiconset/Runs-128.png" width="64" height="64" alt="">
</p>

<p align="center">
  <strong>Know what’s running.</strong><br>
  Find and manage local servers from your Mac’s menu bar.
</p>

<p align="center">
  <img src="docs/images/runs-preview.webp" width="1040" alt="Dark and light Runs windows side by side, showing local servers, tags, and ports">
</p>

## Features

- **Find a port.** Search TCP listeners by app, project, tag, port, or PID.
- **Inspect a process.** Expand a row to see its listening addresses, executable, launch command, and project folder when available.
- **Take action.** Open a local address in your browser or free a port by stopping a process you own. Runs asks for confirmation first.
- **Organize your servers.** Give familiar processes names and tags. Runs stores them locally on your Mac.

## Installation

Requires **macOS 14 Sonoma or later**. The universal build supports **Apple Silicon and Intel**.

1. Get `runs.dmg` from [GitHub Releases](https://github.com/NewBumpEr/runs/releases) when a build is available.
2. Open the disk image, drag **Runs** to **Applications**, and launch it from there.
3. Choose **Open at Login** if you want Runs to start automatically when you sign in. You can change this anytime in Runs Settings.

Click the Runs icon in the menu bar to open the Servers panel. Press **⌘R** to refresh. The gear menu has controls for appearance, refresh interval, and PID display.

<details>
<summary>Install with Homebrew</summary>

Download <code>runs.rb</code> from the same GitHub release, then run this command from the folder where you saved it.

```sh
brew install --cask ./runs.rb
```

</details>

## Build from source

Use **Xcode 16.4 or later**. Open `Runs.xcodeproj`, select the shared **Runs** scheme, and run it on **My Mac**. You can also build and run the test suite from Terminal.

```sh
make build
make test
```

<details>
<summary>Package a release</summary>

With Xcode selected and a Python virtual environment active, run the following commands on a Mac.

```sh
python3 -m pip install dmgbuild==1.6.7
./Scripts/package-release.sh 1.0.0 NewBumpEr/runs
```

The script writes the universal DMG, ZIP, checksum, and Homebrew cask to <code>dist/</code>. Local builds use ad hoc signing by default. To sign and notarize locally, set <code>RUNS_SIGN_IDENTITY</code> and <code>RUNS_NOTARY_PROFILE</code>.

The [Release workflow](.github/workflows/release.yml) packages and publishes notarized builds when a version tag such as <code>v1.0.0</code> is pushed. Configure its Apple signing and notarization secrets before pushing the tag.

</details>

## License

[MIT](LICENSE)
