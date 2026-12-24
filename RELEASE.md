# Steam release checklist

## Done in 0.8
- Icon (`tools/icon`, every size from 16 to 1024), program name, version details.
- Release build without the playtest tools. Saves in `%APPDATA%\Guildhold`; older ones are copied over.
- Credits and licenses in Settings, "More settings".

## In the game, still to do
1. Online clans, or a store page that says plainly the game is single player for now. The game is built around clans, so this matters most.
2. Steam connection: achievements (the goals and the collection log fit), cloud saves for `%APPDATA%\Guildhold`, the overlay. Needs an app ID.
3. A playtest with 10 to 20 people who don't know the game, for at least two weeks, so that they see two or three weekly raids.
4. A code signing certificate for downloads outside Steam. Steam itself does not need one.
5. Fonts: the game uses those of Windows. For Linux and the Steam Deck it needs fonts of its own with a free license.

## On Steam (check sizes and rules in Steamworks, they change)
- Steamworks account with identity, bank and tax details, and the app fee. There is a waiting time between paying and releasing.
- Check that no other game or brand uses the name.
- Store pictures: done, in `steam/` (all store and library pictures, app icon, six screenshots). Made from the drawings of the game by `game/dev/steam_art.tscn` and `game/dev/shot6.tscn` with `store=1`; run them again when the look changes. Still open: a trailer.
- Short and long description, tags, system requirements, age questionnaire.
- The content survey asks about AI-generated content. The art, music, texts and code were made with AI tools, so say so.
- Put the "Coming soon" page up early. Wishlists before the release matter most for a free game too.
- Valve reviews the page and the build before the release.
