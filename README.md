# FunkPods

A pixel radio for AirPods on the Omarchy bar. Check batteries, change listening modes and release your headphones back to your phone. The Berlin skyline follows the sun. No Berlin 86 theme required.

![FunkPods with simulated AirPods Pro 3 readings](preview.png)

## Install

In Omarchy, add the plugin from its public repository and put the radio next to Bluetooth.

```sh
omarchy plugin add https://github.com/OttoVonBummel/omarchy-funkpods
omarchy bar put otto.funkpods --after omarchy.bluetooth
```

For the optional application launcher and live window, run `./install` from an extracted release or the plugin directory. This updates the widget, launcher and bar layout for your account. The launcher is optional.

## Using the radio

Ivory meters indicate battery level, amber indicates charging, and coral indicates a low battery. The last charging segment pulses until full.
Click the pixel radio. Already paired AirPods appear automatically. For a new pair open the case and follow the wizard. Pairing trusts and connects the selected device. For renamed headphones, choose Find AirPods and confirm the correct name and address before pairing. Each installation registers one widget in the installing user’s Omarchy bar, loaded at login.  To replace a pair, disconnect and choose Pair new AirPods.

Use Set up controls to review the optional [Omapods LibrePods backend](https://github.com/thisisgm/omarchy-pods) in a terminal. It needs Git, network access and build tools and can replace existing LibrePods software. Per-bud batteries, ear status and mode controls require its schema 1 telemetry. Only supported controls appear. Select Ear detection to change pause behavior.

Right-click the icon to connect or release. iPhone priority releases connections initiated here after 90 seconds of observed audio inactivity without recording. Choose AirPods in iPhone Control Center to resume there. Linux cannot detect iPhone playback.

## Preview and removal

In `~/.config/omarchy/plugins/otto.funkpods`, run `./preview` for the interactive offline wizard and simulated controls. Run `./uninstall` to remove the widget while keeping pairings and shared services. Requires Omarchy, Python 3, pactl, jq and Qt 6. MIT license. Unaffiliated with Apple.

The offline preview cycles automatically every eight seconds with simulated battery levels. Space skips ahead through day, dusk and night. W opens the pairing wizard. Release for iPhone and Connect AirPods simulate sleep and reconnection. The installed panel follows the sun at Berlin’s latitude and longitude and displays snow from December to February. The three bars indicate connection state, not measured radio strength.

After running the optional installer, run `funkpods` in your Omarchy terminal to open the live panel with your Bluetooth devices. The separate `./preview` command always uses simulated data.

## Privacy and dependencies

The plugin uses Omarchy Bluetooth, BlueZ, Python 3, Quickshell and pactl. Notifications use notify-send. Local preferences and last readings are stored in the FunkPods directory under XDG_STATE_HOME (default ~/.local/state/funkpods). The optional backend downloads code from GitHub only after confirmation. It is independently licensed and is not bundled. The preview uses simulated data. AirPods is an Apple trademark.

## Installation safeguards

Optional setup fetches [Omapods commit 70cbdeee](https://github.com/thisisgm/omarchy-pods/commit/70cbdeee5d2fd81bf9334ad725fe1f970d7b7dc0) in detached mode. It checks the revision, installer and CMake file hashes, and working tree before executing the installer. Changing versions requires updating these pins. Uninstall backs up shell.json, verifies a staged copy in the same directory and replaces the original atomically before removing launchers.
