# !AmelieBugGrabber - file layout
|#|File|Contents|Original lines|Lines now|
|-|-|-|-|-|
|1|`Core.lua`|Everything



# !AmelieBugGrabber — Official 1.0 Release

An ultra-lightweight, zero-bloat Lua error catcher and permanent War Crate sighting logger built for modern World of Warcraft with zero external dependencies.

> **Zero Screen Clutter:** No minimap icons or permanent on-screen buttons—runs completely hidden in the background until a bug occurs or you type `/amelie`, which opens and **auto-highlights** the entire report ready to copy.

---

## Installation

1. Download the latest release ZIP from the **Releases** tab (or click **Code -> Download ZIP**).
2. Extract the `!AmelieBugGrabber` folder into your World of Warcraft AddOns directory:
   * **Windows:** `World of Warcraft\_retail_\Interface\AddOns\`
   * **macOS:** `Applications/World of Warcraft/_retail_/Interface/AddOns/`
3. Keep the leading **`!`** in the folder name (`!AmelieBugGrabber`) so WoW loads it first before other addons.
4. Restart World of Warcraft or type `/reload` in-game.

---

## Core Bug & Taint Capture

Silent background error capture with instant load priority and smart audio alerts.

* **First-in-Line Early Loading (`!`):** Uses the `!` folder prefix so WoW loads it ahead of other addons, catching early startup and login errors before anything else runs.
* **Protected Action & Taint Detection:** Automatically captures `ADDON_ACTION_BLOCKED`, `ADDON_ACTION_FORBIDDEN`, and `LUA_WARNING` events with full stack traces so hidden taint issues never go unnoticed.
* **Smart Reload-Aware Audio Alert:** Plays a crisp, layered Arcane audio cue on the first bug caught—never spams during repeating error loops, automatically defers loading-screen alerts until `PLAYER_ENTERING_WORLD` clears, and resets when you clear your bugs or `/reload`.
* **Auto-Clears on `/reload`:** Wipes captured bugs automatically on UI reloads and new sessions—alongside clear timestamps on every trace—so you never confuse an old bug with a fresh one.

---

## Permanent War Crate Sighting Log

* **Automatic Sighting Capture (`/amelie crates`):** Stores deduplicated War Supply Crate landing and capture coordinates, map IDs, and timestamps permanently across UI reloads and standard bug clears—ready to export straight into addon code.
* **Two-Step Wipe Protection (`/clearwarcratesareyousure`):** Requires a 15-second double-confirmation before clearing the permanent War Crate log so historical data is never lost by accident.

---

## AI-Ready Deduplication & Auto-Highlight Copy Window

* **Auto-Highlighted One-Key Copy:** Typing `/amelie` automatically highlights the entire report text—just press `Ctrl + C` to copy multi-line tracebacks to your clipboard and auto-close the window, or press `Esc` anytime to dismiss it.
* **Smart Error Grouping:** Strips volatile memory addresses to group identical repeating bugs together with occurrence counts and first/last timestamps, preventing massive `OnUpdate` loops from freezing your clipboard.
* **Root-Cause Prioritization:** Locks Bug #1 at the top of the summary and ranks remaining issues by repeat frequency, keeping reports cleanly within clipboard limits.
* **Individual Bug Inspector:** Browse bugs one by one using `< Prev` / `Next >` (each bug view also **auto-highlights** for instant copying) or switch back to the full **AI Summary**.

---

## Slash Commands & Controls

| Command / Key | Action |
| :--- | :--- |
| `/amelie` | Open the bug report window with the full AI summary **auto-highlighted** for immediate copying. |
| `/amelie crates` | Open the permanent War Crate sighting log window (auto-highlighted for instant export). |
| `/amelie clear` or `/clearbugs` | Wipe all captured Lua bugs and reset the audio alert (preserves War Crate logs). |
| `/clearwarcratesareyousure` | Type twice within 15 seconds to permanently wipe the stored War Crate log. |
| `Ctrl + C` | Copy the auto-highlighted report to your clipboard and auto-close the window. |
| `Esc` | Close the report window anytime. |

---

## Project Structure

| # | File | Contents |
| :--- | :--- | :--- |
| 1 | `Core.lua` | Complete standalone addon implementation |
