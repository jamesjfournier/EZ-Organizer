# EZ Organizer

EZ Organizer ver 1.2

A super simple / optimized organization app that has no GUI for maximum performance. It is a text catalog of where household and office items were placed. Search for an item and it tells you the location.

- Vibe coded by Cursor AI and Jimmy

Current installers: [release 1.2](https://github.com/jamesjfournier/EZ-Organizer/releases/tag/v1.2)

## System requirements

### Mac

- macOS 11.0 or later
- Intel or Apple silicon. The app is one universal binary.
- The system copy of Ruby and the system `sqlite3` command. The Mac app does not install either one.
- A screen that can show a window about 560 by 380 points or larger. The window can grow from there.

Open **EZ Organizer.app**. It has its own window and the bins icon in the Dock. Quit with `q`, or close the window.

`Ctrl` or `Cmd` and `+` or `-` change the text size and the window size. `Ctrl` or `Cmd` and `0` returns to the normal size.

### Windows

- 64-bit Windows. Windows on ARM can run the installer through x64 emulation.
- No separate Ruby or SQLite install. Both are inside the installer.
- The app opens in a console window.

The installer puts the program in `%LOCALAPPDATA%\EZ Organizer` and adds an **EZ Organizer** shortcut to the Start menu.

## Using it

The home screen is a numbered menu:

1. Search
2. Create location
3. Add items to a location
4. Remove or move items
5. Remove or edit locations
6. Settings

`Esc` cancels the current step and returns to the home screen. `Enter` on an empty prompt goes back one step. `q` quits.

A location is a name plus an optional area, written as `Box 1 @ Garage`. The same item name in the same location increases the quantity. Kind and color are inferred from the location name. Kinds are box, drawer, shelf, bin, cabinet, closet, room, and other.

The same catalog can be used from a terminal with the `ez` script. One command and then exit still works, for example `./ez find hdmi`.

## Where the data lives

The catalog is one SQLite file. Reinstalling the app leaves that file in place.

| System | Database |
| --- | --- |
| Mac | `~/Library/Application Support/EZ Organizer/organizer.db` |
| Windows | `%APPDATA%\EZ Organizer\organizer.db` |

Set `EZ_DB` to use a different file. Next to the database, the app also keeps:

- `history`, recent typed lines
- `network`, the saved share address and passphrase, readable only by the current user
- `update`, the version the user chose to skip

## Sharing between computers

Settings can share the database with another computer on the same network. One computer hosts the file. The other uses that live database. This is a direct connection, not a shared folder.

- The host opens Settings and turns sharing on.
- The host shows its address and a passphrase, and has to stay open while sharing.
- The other computer opens Settings, connects with that address and passphrase, and then reads and writes the host database.
- Sharing listens on TCP port **8787**.
- Choosing “Use this Mac's database” stops using the remote file. The local catalog is left as it was.

If the host is off when the client starts, the client keeps its saved address and uses its own database until the host is sharing again.

## Updates

On startup the app asks GitHub whether a newer release exists. A newer version can be opened, skipped, or left for later. Press `u` on the home screen to open an offered download or check again. The check uses `https://api.github.com/repos/jamesjfournier/EZ-Organizer/releases/latest`. On a Mac it opens the `.dmg`. On Windows it opens the `.exe`.

## Technical details

The interface is one Ruby script, `ez`. It uses only the Ruby standard library. SQLite is the separate `sqlite3` command-line program, started with foreign keys on and a 3 second busy timeout. The script sends SQL and reads JSON back.

Two tables:

- `places`: name, kind, color, area, notes. The same name can exist in different areas. Name plus area must be unique, ignoring case.
- `items`: name, place, quantity of at least 1, notes. The same item name can exist in different places. Name plus place must be unique, ignoring case. A place that still has items cannot be removed.

### Mac app

`EZ Organizer.app` is a small AppKit program, `macos/EZOrganizer.m`. It opens a window, runs `/usr/bin/ruby` on the bundled `ez` script in a pseudoterminal, and draws the text. The bundle id is `com.ezorganizer.app`. The window title and terminal size follow the text screen, including when the window is resized.

The script also runs in Terminal or iTerm if you start `ez` yourself. There, `Cmd` plus and minus are the terminal’s own text zoom, and the script refits the layout.

### Windows app

The Windows build is a 7-Zip self-extracting installer. It carries Ruby 3.4.13 x64 and SQLite 3.54.1, plus `ez`. `windows/launch.cmd` starts that Ruby with UTF-8 and points `EZ_SQLITE` at the bundled `sqlite3.exe`.

### Other environment variables

| Variable | Effect |
| --- | --- |
| `EZ_DB` | Database file to open |
| `EZ_SQLITE` | `sqlite3` program to run |
| `EZ_PLAIN` | Scrolling prompt instead of the full-screen menu |
| `NO_COLOR`, `EZ_NO_COLOR` | Turn color off |

### Building installers

From the project folder, `./package` builds both installers:

- `dist/EZ Organizer 1.2.dmg`
- `dist/EZ Organizer 1.2 Setup.exe`

The Mac build needs the Xcode command-line tools (`clang`, `iconutil`, `hdiutil`, and `codesign`). The disk image is ad-hoc signed. The Windows build downloads its runtime tools into `build/cache` while it runs. `build/` is a local cache and is not part of the app.
