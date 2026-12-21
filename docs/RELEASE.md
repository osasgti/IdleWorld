# Building IdleWorld.exe

Requirements: Godot 4.3 editor (Windows 64-bit) with matching Windows export templates installed from **Editor > Manage Export Templates**.

1. Download or clone the repository on Windows.
2. Run `BUILD_WINDOWS.bat "C:\path\to\Godot_v4.3-stable_win64_console.exe"`, or define `GODOT_EXE` in the environment.
3. If validation and export succeed, the standalone executable appears in `builds\IdleWorld.exe`.

The batch script does **not** install Godot, automatically buy subscriptions, or upload private game data.

The desktop executable is not prebuilt in the repository. The first build may fail validation until GitHub CI checks have run, and a Windows game test is still required.

Current build is **offline**. Local progress cannot be used for any future shared trading economy.
