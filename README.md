# Spyro Reignited Trilogy – Ultrawide / Widescreen Fix (21:9 · 32:9)

🇫🇷 [Version française](README.fr.md)

> **Why this exists**
> I originally made this just for myself. I wasn't comfortable running the `.exe` fixes flagged on Nexus Mods, or launching tools like that without being able to check what they do. So I built this with Claude: a simple PowerShell script you can open and read before running it. It works for me, so I'm sharing it in case it helps someone else.
> Yes, it's vibe-coded, and I'm fine with that. I just wanted a simple, transparent fix. That's it.

Ultrawide fix for **Spyro Reignited Trilogy (Steam, Windows)**:

- ✅ removes the black bars on the sides;
- ✅ **Hor+** field of view: same vertical view as 16:9, image widened on the sides;
- ✅ adjustable extra field of view (+0 to +30 %), applied live;
- ✅ starts automatically with the game from Steam.

No executable, no DLL: just a readable PowerShell script and two `.bat` files.
**No game file is modified**: the fix is applied in the game's memory while it runs and disappears when the game closes. No network access.

> Tested at 3440x1440 on the current Steam version (December 2026).

![In game at 21:9, no black bars](docs/images/ingame-1.webp)

---

## Table of contents

1. [Screenshots](#screenshots)
2. [Installation](#installation)
3. [First launch: Windows security warning](#first-launch-windows-security-warning)
4. [Settings window](#settings-window)
5. [How to check that it works](#how-to-check-that-it-works)
6. [Uninstall](#uninstall)
7. [Troubleshooting](#troubleshooting)
8. [How it works](#how-it-works)
9. [Known limitations](#known-limitations)
10. [Credits](#credits)

---

## Screenshots

**In game** – the picture fills the whole 21:9 screen (the HUD stays in the central 16:9 area, see [Known limitations](#known-limitations)):

![In game – level complete](docs/images/ingame-1.webp)

![In game – another example](docs/images/ingame-2.webp)

**Main menu** – the menu itself stays 16:9 (it is fixed art), but you can see the **diagonal "diamond" shapes on the sides**: that means the script did its job. Without the fix, these sides are plain black bars.

![Main menu with the fix active](docs/images/main-menu.webp)

**Pause menu** – the pause menu is also 16:9, but the **game world stays visible behind it on the sides** instead of black bars.

![Pause menu with the game visible on the sides](docs/images/pause-menu.webp)

---

## Installation

### 1. Download

Go to the [**latest release**](https://github.com/sgoren1/SpyroTrilogyWidescreenFix/releases/latest) and download **`SpyroUltrawide-v3.zip`**.

### 2. Put the files in a permanent folder

Extract and copy these three files into a folder that will not move, for example `C:\SpyroMods`:

- `SpyroUltrawide_Launcher.ps1`
- `Spyro_Auto.bat`
- `Spyro_Ultrawide.bat`

> Avoid folders that need admin rights (such as `C:\Program Files`): the script writes its settings and log file next to itself.

### 3. Set the Steam launch options

In Steam: right-click **Spyro Reignited Trilogy** → **Properties** → **General** → **Launch options**, and paste:

```
"C:\SpyroMods\Spyro_Auto.bat" %command%
```

(Adjust the path if you used another folder. Keep the quotes and `%command%`.)

### 4. Play

Start the game normally with **Play** in Steam. In the game options, pick your **native resolution** (e.g. 3440x1440) in **fullscreen**.

That's it: the fix starts silently in the background with the game and stops when you quit.

---

## First launch: Windows security warning

Because the `.bat` file was downloaded from the internet and is not digitally signed, Windows may show this warning the first time:

![Windows "Open File – Security Warning" dialog](docs/images/security-warning.png)

To get rid of it for good:

1. **Untick** "Always ask before opening this file" (*« Toujours demander avant d'ouvrir ce fichier »*).
2. Click **Run** (*« Exécuter »*).

It will not show up again.

> 🛡️ **A general safety tip**: never run a `.bat` or `.ps1` file that you don't know and don't understand. These files can do anything on your PC.
>
> Here everything is open source: you can read `SpyroUltrawide_Launcher.ps1` (open it in Notepad) and the two `.bat` files before running them. If you're not comfortable reading code, you can paste them into an AI assistant (ChatGPT, Claude…) and ask it to check what they do and whether anything looks suspicious.

---

## Settings window

Double-click **`Spyro_Ultrawide.bat`** to open the settings window:

![Spyro Ultrawide settings window](docs/images/settings-window.png)

| Option | What it does |
|---|---|
| **Launch Spyro** | Starts the game from this window (works even without the Steam launch options). |
| **Remove black bars** | Removes the vertical black bars on the sides. |
| **Hor+ field of view** | Widens the image on the sides while keeping the 16:9 vertical view. |
| **Extra field of view** | Widens the view even more, from +0 % to +30 %. |

⭐ **Default and recommended: +30 % extra field of view.** On first launch, black bars are removed, Hor+ is on and the extra field of view is +30 %, without opening this window.

- Changes apply **live** while the game is running, and are saved in `SpyroUltrawide.json`.
- The automatic mode started by Steam re-reads this file continuously, so you can tweak the settings with the window while playing.
- If you close the window, the fix stays active until the game is closed.
- Log file: `SpyroUltrawide.log`, in the same folder.

---

## How to check that it works

- **Main menu**: diamond / diagonal shapes on the left and right instead of black bars (see the screenshot above).
- **In game**: the 3D picture fills the whole screen, with no black bars on the sides.
- **Pause menu**: the game world is visible on the sides.
- **Log**: open `SpyroUltrawide.log`; you should see `BB1 applied`, `BB2 applied` and `FOV applied`.

---

## Uninstall

1. Clear the launch options in Steam.
2. Delete the folder (e.g. `C:\SpyroMods`).

Nothing else to clean up: no game file was ever modified.

---

## Troubleshooting

| Problem | Solution |
|---|---|
| Black bars are still there | Check the Steam launch options (path between quotes, followed by `%command%`), then look at `SpyroUltrawide.log`. |
| "Unknown publisher" warning every time | Untick "Always ask before opening this file", then click **Run** (see [First launch](#first-launch-windows-security-warning)). |
| Log says *"Sequences not found"* / *"Unrecognized game version"* | The game was updated and its code changed. The script safely modifies nothing. An update of the fix is needed. |
| Log says *"access to the game denied"* | The game runs as administrator: run `Spyro_Ultrawide.bat` as administrator too (or stop running the game as admin). |
| Tearing (horizontal lines when the camera moves) | Enable V-Sync (in game or in the GPU driver) or G-Sync/FreeSync. The wider image is heavier on the GPU. |
| Antivirus warning | Any fix of this kind writes into another program's memory, which some antiviruses dislike. The script is plain text: read it. |

---

## How it works

Once the game has started (and the Steam DRM has decrypted its code in memory), the script searches for three byte sequences in `Spyro-Win64-Shipping.exe`. It checks that each one exists **exactly once** and contains exactly the expected bytes; otherwise it modifies nothing. The game is paused for a few milliseconds during the write.

| Patch | Size | Effect |
|---|---|---|
| BB1 | 1 byte | The camera ignores the `bConstrainAspectRatio` flag (forced 16:9 rectangle). |
| BB2 | 15 bytes | When the Slate game area has a fixed width of 1920, returns a zero size so that it fills the whole screen. |
| FOV | 72 bytes | Recomputes the projection multipliers: `A = width/height`, `Y = min(A, 16/9) × s`, `X = Y / A`, with `s = 1 / (1 + extra)`. At 16:9 or narrower, the image is identical to the original. |

Everything is commented in `SpyroUltrawide_Launcher.ps1`. Full technical notes (addresses, disassembly, how it was verified) are in [`CLAUDE.md`](CLAUDE.md).

---

## Known limitations

- **Menus** (title screen, pause) are still drawn in 16:9: the game or the menu background shows on the sides. Extending them would require editing the game's `.pak` files.
- The in-game **HUD** (gems, eggs, lives) stays in the central 16:9 area, not in the real screen corners.
- **Video cutscenes** stay 16:9.
- A **game update** may change the code: the script will then find nothing and modify nothing (it says so in the log).
- **Steam version only** (not tested on Battle.net).

---

## Credits

- Made with **[Claude](https://claude.ai)** (Anthropic): reverse engineering, scripts and guide.
- Fix logic taken from the **"Spyro Reignited Trilogy ultrawide & FOV" script for Flawless Widescreen** (WSGF / PCGamingWiki community): BBFix1, BBFix2 and the FOV principle.
- See also the **Spyro Reignited Trilogy Widescreen Fix** by xan1242 (ThirteenAG's WidescreenFixesPack).

Not affiliated with Activision or Toys for Bob. No game file is distributed.

## License

MIT – see [`LICENSE`](LICENSE).
