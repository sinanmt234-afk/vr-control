# Controller + Controller Receiver

Phone app **Controller** -> Wi-Fi -> Windows app **Controller Receiver** -> virtual gamepad (ViGEmBus).

## Build on GitHub
1. Create a new GitHub repo and upload everything in this folder (keep the `.github` folder).
2. Open the **Actions** tab -> *Build Controller + Controller Receiver* -> wait until green.
3. Download the artifacts: **Controller-APK** (phone) and **Controller-Receiver-EXE** (PC).

## Use
1. PC: run `Controller Receiver.exe` (allow it in Windows Firewall on Private networks). The first run installs the ViGEmBus driver - accept it and restart the receiver if asked.
2. Phone: install the APK, type the IP shown in the receiver, tap CONNECT.
3. Start your game and set its input to gamepad/controller. Pick a mode.

## Notes
- Pad type: Xbox 360 (best for Forza, NFS, CPM2) or DualShock 4.
- Pencil icon on each control screen = remap any button.
- Gyro steering: if left/right is reversed, switch "Invert gyro direction" in Settings.
