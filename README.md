# ClipRing

**Select text → it's copied. No Ctrl+C.** A tiny Windows utility for toggleable copy-on-select, working in every app — with a small clipboard ring and a live status badge.

Off by default, so it never gets in your way. You arm it with a hotkey only when you're in a copy-heavy flow.

![status: works on Windows 10/11](https://img.shields.io/badge/Windows-10%2F11-0078D6) ![AutoHotkey v2](https://img.shields.io/badge/AutoHotkey-v2-334455) ![license: MIT](https://img.shields.io/badge/license-MIT-green)

---

## Why it's safe (and why most "copy on select" tools aren't)

Windows has a **single clipboard slot**. Naïve system-wide copy-on-select destroys whatever you deliberately copied the moment you highlight text just to *read* it — copy an API key, drag-highlight a paragraph, key's gone. ClipRing avoids that two ways:

- **Off by default** — you arm it only when you want it.
- **Hold Shift while selecting = don't copy.** Read and highlight freely without touching the clipboard.

Plus a small **capped ring** keeps your last few clips so a stray selection doesn't lose the one you wanted.

---

## Install (about 1 minute)

1. Install **[AutoHotkey v2](https://www.autohotkey.com/)** (must be **v2**, not v1).
2. Download `ClipRing.ahk` from this folder.
3. **Double-click `ClipRing.ahk`.** A small badge appears in the bottom-right corner. Done.

---

## Use

| Action | Key |
|---|---|
| **Arm / disarm** copy-on-select | `Ctrl+Alt+C` |
| **Cycle-paste** back through recent clips | `Ctrl+Shift+V` |
| **Select without copying** (while armed) | hold **Shift** while selecting |

Copy-on-select fires on a **drag-select** or a **double/triple-click**. A plain single click never copies.

### The live badge (auto-hiding)

A small status card that **stays hidden off the right edge** so it never clutters your screen, and slides in only when you need it — like a mobile edge panel:

- **Shove your cursor to the bottom-right edge** → it slides in. Move away → it slides back out.
- **Flashes in briefly on every action** — arm/disarm, each **✓ copied**, each **▸ pasted 2/4** — then auto-hides.
- **○ OFF** (dim) → **● ARMED** (glowing green) when on.

Prefer it always visible? Set `AUTO_HIDE := false` at the top of the script and it stays pinned (and becomes drag-to-move).

Right-click the tray icon to arm/disarm, clear the ring, show/hide the badge, or exit.

---

## Configure (edit the top of `ClipRing.ahk`)

| Setting | What it does |
|---|---|
| `ACTIVATE_KEY` | The arm/disarm hotkey. Default `"^!c"` (Ctrl+Alt+C). Symbols: `^`=Ctrl `+`=Shift `!`=Alt `#`=Win. E.g. `"^+F9"`, `"!q"` (Alt+Q). |
| `USE_CAPSLOCK_DOUBLETAP` | Set `true` to arm by **double-tapping CapsLock** instead (single press stays normal Caps Lock). Ignores `ACTIVATE_KEY` when on. |
| `PASTE_KEY` | The cycle-paste hotkey. Default `"^+v"` (Ctrl+Shift+V). |
| `AUTO_HIDE` | `true` (default) = badge hides off the right edge, peek by moving the cursor there. `false` = pinned bottom-right, drag-to-move. |
| `MAXITEMS` | How many recent clips the ring keeps (default `4`; set `1` for pure single-slot). |
| `C_BG`, `C_ARMED`, … | Badge colors — reskin it however you like. |

---

## Auto-start on login (optional)

So ClipRing is always ready:

1. Press **Win+R**, type `shell:startup`, press Enter — the Startup folder opens.
2. **Right-click → New → Shortcut**, and point it at `ClipRing.ahk` (or a shortcut to it).
3. Done — it launches every time you sign in.

---

## Known limits (honest)

- **Browser password fields can't be auto-detected** (browsers render their own controls). ClipRing skips native Windows password boxes, but **keep it toggled OFF when handling secrets in a browser.**
- Some **Electron / custom-rendered apps** may not respond to the synthetic copy. Drag-select is the most reliable trigger.
- Copy-on-select is a system-wide input hook — that's the whole point, but it means it's active in every app while armed. The Shift-guard and off-by-default design are there for exactly this reason.

---

## License

MIT — see [LICENSE](LICENSE). Free to use, modify, and share.

Built by Akshu Grewal.
