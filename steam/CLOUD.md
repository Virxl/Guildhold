# Steam Cloud

Use **Steam Auto-Cloud** (Steamworks, "Steam Cloud"). The game needs no code for it: Steam copies the files before the game starts and after it closes. Not tested with the real Steam yet.

## Files

Six files, each entered by its full name. Not "recursive".

| File | What it is |
|---|---|
| `save.json`, `save_2.json`, `save_3.json` | The three characters |
| `save.json.bak`, `save_2.json.bak`, `save_3.json.bak` | The save before, for each |

| System | Root in Steamworks | Subdirectory | Where that is |
|---|---|---|---|
| Windows | `WinAppDataRoaming` | `Guildhold` | `%APPDATA%\Guildhold` |
| Linux | `LinuxXdgDataHome` [check], else `LinuxHome` with `.local/share` | `Guildhold` | `$XDG_DATA_HOME/Guildhold`, normally `~/.local/share/Guildhold` |

For saves to go between Windows and Linux, enter the Windows paths and add a **root override** for Linux to the same folder, instead of two separate lists [check]. The folder name has the same capital G on both.

Quota: 20 MB and 10 files is plenty. A save is well under 1 MB.

**The backups have to be in the list.** The game loads the backup when a save is missing. If only `save_2.json` went away on the second PC after the character was deleted on the first, its old backup there would bring the character back.

**With an account** (the game's own login) the characters are in `account_<login name>\` and the guild server carries them. Do not add that folder or `account.json`: it says which device is logged in.

**Never add these:** `save.json.lock` (says that the game is open on this PC), `*.tmp`, `*.deleted`, `save_before_*.json` (old journeys kept in case of a mistake), `logs`, `shader_cache`, `update`. So do not use `*` or `save*`.

## One save on two PCs, one after the other

Checked by `game/dev/test_cloud.gd`, which carries the six files between two folders:

- The character, the guild membership, the player id and the secret key to the guild server are all in the save, so the second PC is the same guild member.
- A request the guild server had not answered keeps its number, and the server counts it once.
- Achievements come along.
- The lock is not carried, so it never blocks the second PC.
- A clock that is behind on the second PC loses nothing.
- A deleted character stays deleted.
- **Fixed:** the game chose the last played character by the date of the file. Files that Steam has downloaded can all have the same date, so it now reads the time from inside the save.

## Both PCs at the same time

- The lock only works on one PC, so the game does open on both.
- The guild server lets in the newer one and tells the other that it is connected elsewhere. So guild progress cannot be doubled.
- The town goes on in both. When both are closed Steam sees two different saves and asks which to keep. The other one is lost from the cloud. No code can merge them.
- The same happens if the first PC was switched off before Steam had uploaded.

## Known limits

- Window size, volume and the other settings are in the save, so they come along too. A window that is too large for the second screen is made smaller, and a screen that isn't there is replaced by the main one.
- The secret key for the guild server is in the save, in plain text. With Steam Cloud it is also on Valve's servers, readable only by the player's account.
