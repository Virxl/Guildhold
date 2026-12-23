# Guildhold

An idle game about a fantasy adventurers' guild. The old guild lost to the Black Dragon and broke up. Open its hall again, build up your guild town, find eleven members, and beat twelve bosses.

![The upgrades page: cards for clicks, raid gear and businesses, below the guild town](docs/hideout.png)

**This is an early test version.** It is single player: the other members are played by the computer. Online guilds are planned for later.

## Download and play

1. Open the [latest release](../../releases/latest) and download the Windows zip.
2. Unzip it anywhere and start the program in it. There is nothing to install.
3. The game isn't signed yet, so Windows may show "Windows protected your PC". Click "More info", then "Run anyway".

It needs 64-bit Windows 10 or 11.

## What to do

- Click the treasure chest for your first gold, or hold the button down. Then buy a better lockpick: every click pays more. A sign at the top always says what to do next.
- Everything you can buy is on one page, **Upgrades**: better clicks, raid gear, businesses, and later the perks you buy with prestige points. Every 10th level of a business and every 5th of the lockpick gives an extra ×1.5.
- Open businesses to earn more, and meet the people who join your guild.
- Open **Raid** and spend gold on Weapons, Magic and Armor. When all three bars are full, press Fight.
- Each raid you win pays gold, raises your income for good and opens the way to the next boss. Go back to old bosses for a second and third star.
- After your first raid, donate to the guild hall together with your members. Every level of its six buildings helps the whole guild.
- When you have enough stars, prestige: your town starts over, and you earn several times as much for good.
- Finish goals along the way and collect what they pay.
- Pick a class: Ranger, Mage or Knight. Each is a little better at one thing, and you can change it at any time.

![The guild fights a boss](docs/raid.png)

F11 switches full screen. Settings, "View" turns the game into a slim strip along the bottom of the desktop.

## Report a problem

Open an [issue](../../issues) and say what you did, what happened, and what you expected. A screenshot helps. Tell us too if something was confusing, slow or boring: that is what this version is for.

Your game is saved in `%APPDATA%\Godot\app_userdata\Twelve Fires` (an earlier name). Delete that folder to start over completely.

## Run it from the source

Made with [Godot 4.8](https://godotengine.org). Open `game/project.godot`, or run `godot --path game`. How the game is built, its rules and its checks are in [game/README.md](game/README.md); names and terms are in [GUILD.md](GUILD.md).

To build the Windows program, install the export templates in Godot and run `godot --headless --path game --export-release Windows Guildhold.exe`.

The source is here to read and to test. It has no open source license, so all rights are reserved.
