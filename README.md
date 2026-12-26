# Guildhold

A fantasy idle game built around clans. Rebuild a town, join or create a clan, and work together toward a big raid boss every week.

![The town and the upgrades](docs/hideout.png)

**This is an early test version.** Clans are online: every member is a real player, and there are no computer players. Everything else is saved on your device, and with an account also on our server. You can play without a connection.

## Download and play

1. Open the [latest release](../../releases/latest) and download the Windows zip.
2. Unzip it anywhere and start the program in it. There is nothing to install.
3. The game isn't signed yet, so Windows may show "Windows protected your PC". Click "More info", then "Run anyway".

It needs 64-bit Windows 10 or 11, or 64-bit Linux.

**On Linux:** download the zip with "linux" in its name, unzip it into a folder of your own and start `Guildhold.x86_64`. If it doesn't start, allow it to run as a program first: right-click it, Properties, or `chmod +x Guildhold.x86_64`.

**On Android (test):** open the latest release on your phone and download the file that ends in `.apk`. Android asks whether your browser may install apps: allow it for this one. It needs Android 7 or newer on a 64-bit phone, and you hold the phone sideways. It has only been tested on a computer so far, not on a real phone, and it does not update itself: download the new file for each version.

From version 0.13 on, the game for Windows and Linux updates itself. When it starts it asks this page for a newer version, downloads it and restarts. It only accepts updates signed by us, and sends nothing about you. You can turn this off in Settings, Game.

## What is in version 0.16

- **One login for every device.** Create an account with a login name and a password, and play the same characters on your PC and your phone. You can also play without one.
- **Clans.** Create a clan with a banner, a message, ranks, a member list with weekly contributions, chat and a clan shop. Every member is a real player, so you can find a clan, ask to join, or invite somebody by name. You don't need an account for it. The clan server keeps your character's name, look and power, and what you do in your clan. You can report messages and block players, and leaders and officers can mute somebody for a day.
- **A town that grows.** Twenty businesses, each with four looks that you reach by levelling it. Day turns to night, and sometimes it rains or snows.
- **A big raid every week.** The clan picks a boss, gathers Food, Potions and Shields over a few days, and then everybody attacks the same boss until its health is gone. Each of the twelve bosses has a place of its own. A raid that isn't finished in its week goes on.
- **Clan tasks.** Three smaller tasks at a time, sized to what the members who are playing can do in about 45 minutes. Each one gives the clan a bonus, such as more raid damage or more income, and fills the weekly chest.
- **Clan hall.** Everybody donates, and each building helps every member for good.
- **Equipment and crafting.** Weapon, helmet, armor, boots, ring and amulet. The three highest tiers come only from raids. Your character wears what you made, in the town and in raids.
- **Pets.** Twelve to collect, from goals, rare finds and raid bosses. Each one gives a small bonus, and the one you take along follows you and gains levels.
- **Collection log.** Shows what is still missing and where it comes from. Finished pages give rewards, and the hard ones give a lasting bonus.
- **Achievements.** 35 of them, from the first prestige to a full collection log.
- **Business mastery.** From the fifth prestige on, a business gains mastery over time, also while you are away. You keep it when you prestige.
- **Prestige.** Asks for gold earned in all. Your gold, businesses and lockpick start over, and you earn several times as much for good.

## How to play

1. Click the treasure chest for gold, or hold the button down. A sign at the top says what to do next.
2. Buy a better lockpick and open businesses on **Upgrades**.
3. Join a clan or create one, then start this week's raid: bring supplies and attack. You save up to 10 attacks, and one comes back every 10 minutes.
4. Finish clan tasks for bonuses, and spend what you earn on raid training, equipment and the clan hall.
5. Finish goals and collection log pages. Pick a class, Ranger, Mage or Knight, and change it at any time.

![A clan fights the boss of the week](docs/raid.png)

## Controls

Click an icon to open a menu. Close it with X, Esc, the same icon or a click outside.

| Key | What it does |
|---|---|
| Space | Does the next step |
| 1 to 6 | Upgrades, Clan, Raid, Equipment, Goals, Settings |
| E | Deal with a visitor on the road |
| F11 | Full screen on or off |

Settings, "View" turns the game into a slim strip along the bottom of the desktop.

## Report a problem

Use **Send feedback** in Settings, Game, or open an [issue](../../issues), and say what you did, what happened, and what you expected. A screenshot helps. Tell us too if something was confusing, slow or boring: that is what this version is for.

To play the same characters on several devices, press "Log in" on the title screen and create an account: a login name and a password, no email. Keep the recovery code you are shown, it is the only way back if you forget the password. You can also play without an account.

Your characters are saved in `%APPDATA%\Guildhold`. Characters from version 0.7 and earlier are copied there from `%APPDATA%\Godot\app_userdata\Twelve Fires` on the first start. To start over completely, delete both folders.

## Run it from the source

Made with [Godot 4.8](https://godotengine.org). Open `game/project.godot`, or run `godot --path game`. How the game is built, its rules and its checks are in [game/README.md](game/README.md); names and terms are in [GUILD.md](GUILD.md).

To build the Windows program, install the export templates in Godot and run `godot --headless --path game --export-release Windows Guildhold.exe`.

The source is here to read and to test. It has no open source license, so all rights are reserved.
