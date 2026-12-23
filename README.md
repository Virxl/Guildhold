# Twelve Riders

An idle game set in the Old West. A railroad blames your gang for a payroll robbery it staged itself. Build up a hideout, find eleven people, and rob one target a week until you can prove it.

![A hideout with all twenty businesses, and the payroll train](docs/hideout.png)

**This is an early test version.** It is single player: the gang is played by the computer. Online gangs are planned for later.

## Download and play

1. Open the [latest release](../../releases/latest) and download the Windows zip.
2. Unzip it anywhere and start `Twelve Riders.exe`. There is nothing to install.
3. The game isn't signed yet, so Windows may show "Windows protected your PC". Click "More info", then "Run anyway".

It needs 64-bit Windows 10 or 11.

## What to do

- Click the strongbox for your first cash, then upgrade the crowbar. The bar at the bottom always says what to do next.
- Open businesses. They keep earning while the game is closed.
- Open **Gang**, then **Job**, to plan the week's heist: pick one of three ways to do it and choose three people.
- The job happens on Sunday at 8 pm. To see it sooner, open Settings and use the playtest buttons to skip ahead.

![The gang leaves the train with the money](docs/heist.png)

F11 switches full screen. Settings, "View" turns the game into a slim strip along the bottom of the desktop.

## Report a problem

Open an [issue](../../issues) and say what you did, what happened, and what you expected. A screenshot helps. Tell us too if something was confusing, slow or boring: that is what this version is for.

Your game is saved in `%APPDATA%\Godot\app_userdata\Twelve Fires` (an earlier name). Delete that folder to start over completely.

## Run it from the source

Made with [Godot 4.8](https://godotengine.org). Open `game/project.godot`, or run `godot --path game`. How the game is built, its rules and its checks are in [game/README.md](game/README.md); names and terms are in [WESTERN.md](WESTERN.md).

To build the Windows program, install the export templates in Godot and run `godot --headless --path game --export-release Windows "Twelve Riders.exe"`.

The source is here to read and to test. It has no open source license, so all rights are reserved.
