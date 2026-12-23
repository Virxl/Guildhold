# Twelve Riders

An idle game set in the Old West. A railroad blames your gang for a payroll robbery it staged itself. Build up a hideout, find eleven people, and rob twelve targets until you can prove it.

![The upgrades page: cards for clicks, raid gear and businesses, below the hideout](docs/hideout.png)

**This is an early test version.** It is single player: the gang is played by the computer. Online gangs are planned for later.

## Download and play

1. Open the [latest release](../../releases/latest) and download the Windows zip.
2. Unzip it anywhere and start `Twelve Riders.exe`. There is nothing to install.
3. The game isn't signed yet, so Windows may show "Windows protected your PC". Click "More info", then "Run anyway".

It needs 64-bit Windows 10 or 11.

## What to do

- Click the strongbox for your first cash, or hold the button down. Then buy a better crowbar: every click pays more. A sign at the top always says what to do next.
- Everything you can buy is on one page, **Upgrades**: better clicks, raid gear, businesses, and later the bonuses you buy with experience. Every 10th level of a business and every 5th of the crowbar gives an extra ×1.5.
- Open businesses to earn more, and meet the people who join your gang.
- Open **Raid** and spend cash on Guns, Tools and Horses. When all three bars are full, start the raid.
- Each raid you win pays cash, raises your income for good and opens the next target. Go back to old targets for a second and third star.
- Finish goals along the way and collect what they pay.
- Pick a class: Gunslinger, Safecracker or Rider. Each is a little better at one thing, and you can change it at any time.

![The gang blows the safe on the payroll train](docs/raid.png)

F11 switches full screen. Settings, "View" turns the game into a slim strip along the bottom of the desktop.

## Report a problem

Open an [issue](../../issues) and say what you did, what happened, and what you expected. A screenshot helps. Tell us too if something was confusing, slow or boring: that is what this version is for.

Your game is saved in `%APPDATA%\Godot\app_userdata\Twelve Fires` (an earlier name). Delete that folder to start over completely.

## Run it from the source

Made with [Godot 4.8](https://godotengine.org). Open `game/project.godot`, or run `godot --path game`. How the game is built, its rules and its checks are in [game/README.md](game/README.md); names and terms are in [WESTERN.md](WESTERN.md).

To build the Windows program, install the export templates in Godot and run `godot --headless --path game --export-release Windows "Twelve Riders.exe"`.

The source is here to read and to test. It has no open source license, so all rights are reserved.
