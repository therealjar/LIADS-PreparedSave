# LIADS Prepared Save

A clean starting save for *Lovers in a Dangerous Spacetime* speedruns (Steam, Windows): one save slot that has **watched the intro cutscene and has nothing else on it**.

The intro can't be skipped, so every reset on a new save means over two minutes of waiting. A prepared save goes straight from character select to the tutorial.

> ℹ️ This is for a **proposed rule**: full-game runs start on a prepared save, with the timer starting at a fixed offset that stands in for the intro. Until that rule is agreed, leaderboard runs still start on a new save. The offset and the timing setup are part of the proposal, not this repo.

---

## What a prepared save is

Exactly what the game itself writes for a brand-new save once the intro has finished:

- intro watched
- tutorial not done
- 0 friends, no levels or bosses, no upgrades, no resume point

On the save select screen it shows **0 friends, 0 bosses, 0.0 %**. After character select, the tutorial starts right away with no cutscene.

It isn't a mod. Nothing in the game is changed, only your save file.

---

## Three ways to get one

### 1. In the game (nothing to download)

1. On the save select screen, pick an **empty** slot (if all three are used, delete one under **Manage Saves** first).
2. Choose your characters and let the intro play.
3. When Dr. Hopsy-Flopsy's lab appears after the last picture (the hearts save icon shows in the bottom right), close the game with **Alt+F4**.

That slot is now a prepared save. The game saves the intro just before the lab, and nothing else is saved until the tutorial ends.

### 2. The ready-made file

[`ready-made/save.dat`](ready-made/save.dat) has slot 1 prepared and slots 2 and 3 empty.

1. Close the game.
2. Open your **Documents** folder, then **LoversInADangerousSpacetime**.
3. Copy your `save.dat` somewhere safe. **The ready-made file replaces all three of your slots.**
4. Copy the ready-made `save.dat` into that folder.

SHA-256 of the file: `32E206F68959135B1DF25650D349235D8F33160CC363D92208106046C6F1F11C`

### 3. Reset run slot (best for resets)

Makes **one** slot a prepared save and leaves your other two slots exactly as they were.

1. Download `LIADS-PreparedSave-v….zip` from the **[latest release](https://github.com/therealjar/LIADS-PreparedSave/releases/latest)** and unzip it anywhere.
2. Double-click **`Reset run slot.bat`**.
3. It shows your three slots and asks which one to make the prepared save. If that slot is in use, it asks before replacing it.

It backs up `save.dat` first, into a `backups` folder next to the .bat (the last 30 are kept).

For a hotkey or Stream Deck button, run it with no questions:

```
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\path\to\reset-run-slot.ps1" -Slot 1 -Yes
```

`-Check` only shows what is in each slot.

---

## Resetting between attempts

The game reads `save.dat` when you press start on the title screen, so you don't have to restart the game:

1. Quit to the title screen.
2. Run **Reset run slot** (or copy the ready-made file in).
3. Press start and pick the slot.

Change the file only while the game is closed or on the title screen. If you change it during a run, the game writes over it at the next level end.

**Steam Cloud** syncs this save. If Steam ever asks which save to keep, choose the one on this computer.

---

## Checked

- The prepared slot is byte for byte what the game writes after the intro, checked with the game's own save code.
- Reset run slot keeps the other two slots byte-identical, and the game's own loader reads the result.

## License

MIT. See [LICENSE](LICENSE).
