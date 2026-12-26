# The build for Steam

`game/export_presets.cfg` has two more presets, **Windows Steam** and **Linux Steam**. They are the normal ones with the feature `steam`. With it:

- the game's own updater never starts, nothing is asked of the download page, and nothing is swapped when the game closes (`game/updater.gd`)
- the setting "update by itself" is not shown

The normal presets have no such feature, and that game keeps updating itself. `game/dev/test_updater.gd` and `game/dev/test_achieve.gd` check both. Exporting the Steam presets has **not been tried** yet.

Change the version number in all four presets when there is a new version.

## The connection to Steam

`game/steam/platform.gd` looks for the extension **GodotSteam** (the GDExtension for Godot 4) when the game starts. Without it the game runs the same. It is not in this repository.

1. Get GodotSteam for the Godot version in use from its own page, and read its license and Valve's.
2. Make a separate copy of `game/` for the Steam build, and put the extension in it as `addons/godotsteam/`. Don't add it to this repository, or the normal build would get it too.
3. Put the app ID in `project.godot`, `[steam]`, `app_id`. It is 0 now. A game started by Steam also gets it from Steam.
4. Export "Windows Steam". The Steam library (`steam_api64.dll`, on Linux `libsteam_api.so`) and the extension have to lie beside the program.
5. To try it without uploading, start Steam and put a file `steam_appid.txt` with the app ID beside the program. Don't upload that file.

If it doesn't connect, the log in the save folder has a line that starts with `steam:`.

**To test with the real Steam:** the names and arguments of the functions (listed at the top of `platform.gd`, written from memory of the documentation), an achievement arriving, the overlay (Shift+Tab) in the window and in the desktop strip, and closing the game.

## Upload

The owner does this, signed in as themselves.

1. In Steamworks, make a depot for Windows and one for Linux, and set the start program: `Guildmoor.exe`, `Guildmoor.x86_64`.
2. Use SteamPipe: the upload page in the browser for a small game, or `steamcmd` with an app build script [check].
3. Set the build live on a private branch first, and try it from Steam.
4. Then on the default branch, and send it for review.
