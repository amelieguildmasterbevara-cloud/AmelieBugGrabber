HTLM Description 1:



<div style="color:#3598db">

&#x20; <h1>!AmelieBugGrabber — Official 1.0 Release</h1>

&#x20; <p><strong>Midnight 12.1.7+ Compatible</strong></p>

&#x20; <p>An ultra-lightweight, zero-bloat Lua error catcher, addon security scanner, and permanent War Crate sighting logger built for modern World of Warcraft with zero external dependencies.</p>

&#x20; <blockquote>

&#x20;   <p><strong>Zero Screen Clutter:</strong> No minimap icons or permanent on-screen buttons—runs completely hidden in the background until a bug occurs or you type <strong>/amelie</strong>.</p>

&#x20; </blockquote>

&#x20; <hr>

&#x20; <h2>Core Bug \&amp; Taint Capture</h2>

&#x20; <p>Silent background error capture with instant load priority and guaranteed sound with a bug.</p>

&#x20; <ul>

&#x20;   <li><strong>First-in-Line Early Loading (!):</strong> Uses the <code>!</code> folder prefix so WoW loads it ahead of other addons, catching early startup and login errors before anything else runs.</li>

&#x20;   <li><strong>Protected Action \&amp; Taint Detection:</strong> Automatically captures <code>ADDON\_ACTION\_BLOCKED</code>, <code>ADDON\_ACTION\_FORBIDDEN</code>, and <code>LUA\_WARNING</code> events with full stack traces so hidden taint issues never go unnoticed.</li>

&#x20;   <li><strong>Smart Reload-Aware Audio Alert:</strong> Plays a crisp, layered Arcane audio cue on the first bug caught—never spams during repeating error loops, automatically defers loading-screen alerts until <code>PLAYER\_ENTERING\_WORLD</code> clears, and resets when you clear your bugs or <code>/reload</code>.</li>

&#x20;   <li><strong>Reload Auto Clears:</strong> Saves only through to <code>/reload</code> and UI crashes so you never lose a bug trace.</li>

&#x20; </ul>

&#x20; <hr>

&#x20; <h2>Built-In Addon Security Scanner \&amp; Sighting Log</h2>

&#x20; <ul>

&#x20;   <li><strong>In-Game Addon Antivirus Scanner (/amelie scan):</strong> Audits sensitive gold, mail, trade, Auction House, and script execution APIs (<code>SendMail</code>, <code>AcceptTrade</code>, <code>SetTradeMoney</code>, <code>RunScript</code>, <code>loadstring</code>, and Mail/Trade frames) to detect unauthorized hooks or taint from suspicious addons.</li>

&#x20;   <li><strong>Permanent War Crate Sighting Log (/amelie crates):</strong> Stores timestamped War Supply Crate coordinates, shard IDs, and vignette IDs permanently across UI reloads and standard bug clears—giving developers a clean dataset for future patch and expansion updates.</li>

&#x20;   <li><strong>Two-Step Wipe Protection (/clearwarcratesyousure):</strong> Requires a 15-second double-confirmation before clearing the permanent War Crate log so historical data is never lost by accident.</li>

&#x20; </ul>

&#x20; <hr>

&#x20; <h2>AI-Ready Deduplication \&amp; Copy Window</h2>

&#x20; <ul>

&#x20;   <li><strong>Smart Error Grouping:</strong> Strips volatile memory addresses to group identical repeating bugs together with occurrence counts and first/last timestamps, preventing massive <code>OnUpdate</code> loops from freezing your clipboard.</li>

&#x20;   <li><strong>Root-Cause Prioritization:</strong> Locks Bug #1 at the top of the summary and ranks remaining issues by repeat frequency, keeping reports cleanly within clipboard limits.</li>

&#x20;   <li><strong>Effortless One-Key Copy:</strong> Opening <strong>/amelie</strong> auto-highlights the entire report—press <strong>Ctrl + C</strong> to copy pesky multi-line tracebacks to your clipboard and auto-close the window, or press <strong>Esc</strong> anytime to dismiss it.</li>

&#x20;   <li><strong>Individual Bug Inspector:</strong> Browse bugs one by one using <strong>\&lt; Prev</strong> / <strong>Next \&gt;</strong> or copy the full <strong>AI Summary</strong> in one keypress.</li>

&#x20; </ul>

&#x20; <hr>

&#x20; <h2>Developer API (Optional)</h2>

&#x20; <p>Addon authors can list <code>## OptionalDeps: !AmelieBugGrabber</code> in their <code>.toc</code> file to attach custom breadcrumbs and live variable snapshots right before a crash.</p>

&#x20; <ul>

&#x20;   <li><strong>Breadcrumb Logging:</strong> Call <code>AmelieLog("STEP", "details")</code> before risky code—the last 8 breadcrumbs are automatically attached to any bug report.</li>

&#x20;   <li><strong>Live State Snapshots:</strong> Register variables with <code>AmelieWatch("Label", function() return myVar end)</code> to snapshot their exact values at the moment an error triggers.</li>

&#x20;   <li><strong>Session or /reload based history:</strong> Saves only for session so you never confuse an old bug (there is also a timestamp for every bug clearly visible)

&#x20; </ul>

&#x20; <hr>

&#x20; <h2>Slash Commands \&amp; Controls</h2>

&#x20; <ul>

&#x20;   <li><strong>/amelie</strong> — Open the bug report window with the full AI summary pre-highlighted.</li>

&#x20;   <li><strong>/amelie scan</strong> or <strong>/amelie av</strong> — Run the in-game security scanner to check for suspicious mail, trade, gold, or script hooks.</li>

&#x20;   <li><strong>/amelie crates</strong> — Open the permanent War Crate sighting log window.</li>

&#x20;   <li><strong>/amelie clear</strong> or <strong>/clear</strong> — Wipe all captured Lua bugs and reset the one-time audio alert (preserves permanent War Crate logs).</li>

&#x20;   <li><strong>/clearwarcratesyousure</strong> — Type twice within 15 seconds to permanently wipe the stored War Crate sighting log.</li>

&#x20;   <li><strong>Ctrl + C</strong> — Copy the highlighted report to your clipboard and automatically close the window.</li>

&#x20;   <li><strong>Esc</strong> — Close the report window anytime.</li>

&#x20; </ul>

</div>

HTML Description 2:

# !AmelieBugGrabber — Official 1.0 Release

**Midnight 12.1.7+ Compatible**

An ultra-lightweight, zero-bloat Lua error catcher, addon security scanner, and permanent War Crate sighting logger built for modern World of Warcraft with zero external dependencies.

> **Zero Screen Clutter:** No minimap icons or permanent on-screen buttons—runs completely hidden in the background until a bug occurs or you type **`/amelie`**.

---

## Core Bug & Taint Capture

Silent background error capture with instant load priority and guaranteed sound with a bug.

* **First-in-Line Early Loading (!):** Uses the `!` folder prefix so WoW loads it ahead of other addons, catching early startup and login errors before anything else runs.
* **Protected Action & Taint Detection:** Automatically captures `ADDON_ACTION_BLOCKED`, `ADDON_ACTION_FORBIDDEN`, and `LUA_WARNING` events with full stack traces so hidden taint issues never go unnoticed.
* **Smart Reload-Aware Audio Alert:** Plays a crisp, layered Arcane audio cue on the first bug caught—never spams during repeating error loops, automatically defers loading-screen alerts until `PLAYER_ENTERING_WORLD` clears, and resets when you clear your bugs or `/reload`.
* **Reload Auto Clears:** Saves only through to `/reload` and UI crashes so you never lose a bug trace.

---

## Built-In Addon Security Scanner & Sighting Log

* **In-Game Addon Antivirus Scanner (`/amelie scan`):** Audits sensitive gold, mail, trade, Auction House, and script execution APIs (`SendMail`, `AcceptTrade`, `SetTradeMoney`, `RunScript`, `loadstring`, and Mail/Trade frames) to detect unauthorized hooks or taint from suspicious addons.
* **Permanent War Crate Sighting Log (`/amelie crates`):** Stores timestamped War Supply Crate coordinates, shard IDs, and vignette IDs permanently across UI reloads and standard bug clears—giving developers a clean dataset for future patch and expansion updates.
* **Two-Step Wipe Protection (`/clearwarcratesyousure`):** Requires a 15-second double-confirmation before clearing the permanent War Crate log so historical data is never lost by accident.

---

## AI-Ready Deduplication & Copy Window

* **Smart Error Grouping:** Strips volatile memory addresses to group identical repeating bugs together with occurrence counts and first/last timestamps, preventing massive `OnUpdate` loops from freezing your clipboard.
* **Root-Cause Prioritization:** Locks Bug #1 at the top of the summary and ranks remaining issues by repeat frequency, keeping reports cleanly within clipboard limits.
* **Effortless One-Key Copy:** Opening **`/amelie`** auto-highlights the entire report—press **Ctrl + C** to copy pesky multi-line tracebacks to your clipboard and auto-close the window, or press **Esc** anytime to dismiss it.
* **Individual Bug Inspector:** Browse bugs one by one using **`< Prev`** / **`Next >`** or copy the full **AI Summary** in one keypress.

---

## Developer API (Optional)

Addon authors can list `## OptionalDeps: !AmelieBugGrabber` in their `.toc` file to attach custom breadcrumbs and live variable snapshots right before a crash.

* **Breadcrumb Logging:** Call `AmelieLog("STEP", "details")` before risky code—the last 8 breadcrumbs are automatically attached to any bug report.
* **Live State Snapshots:** Register variables with `AmelieWatch("Label", function() return myVar end)` to snapshot their exact values at the moment an error triggers.
* **Session or `/reload` Based History:** Saves only for the active session so you never confuse an old bug (there is also a timestamp for every bug clearly visible).

---

## Slash Commands & Controls

* **`/amelie`** — Open the bug report window with the full AI summary pre-highlighted.
* **`/amelie scan`** or **`/amelie av`** — Run the in-game security scanner to check for suspicious mail, trade, gold, or script hooks.
* **`/amelie crates`** — Open the permanent War Crate sighting log window.
* **`/amelie clear`** or **`/clear`** — Wipe all captured Lua bugs and reset the one-time audio alert (preserves permanent War Crate logs).
* **`/clearwarcratesyousure`** — Type twice within 15 seconds to permanently wipe the stored War Crate sighting log.
* **Ctrl + C** — Copy the highlighted report to your clipboard and automatically close the window.
* **Esc** — Close the report window anytime.
