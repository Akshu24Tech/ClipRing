#Requires AutoHotkey v2.0
#SingleInstance Force
#MaxThreadsPerHotkey 3
; ============================================================
;  ClipRing  -  toggleable copy-on-select + capped clipboard ring
;  A live on-screen badge shows the state and your ring, so the
;  behaviour is visible while you use it. Off by default.
;  Guardrail: hold Shift while selecting = read without copying.
; ============================================================

; ---------------- CONFIG ----------------
global MAXITEMS := 4       ; how many recent clips the ring keeps (oldest auto-dropped)
global DRAG_PX  := 4       ; min drag distance (px) to count as a selection

; Auto-hide badge: it slides off the right edge and stays hidden while you work.
; Shove the cursor to the bottom-right edge of the screen to peek it back in.
; It also flashes in briefly on each arm/copy/paste. Set false to pin it always-visible.
global AUTO_HIDE := true

; >>> ACTIVATION KEY — change this one line to whatever you like <<<
;   Symbols:  ^ = Ctrl   + = Shift   ! = Alt   # = Win
;   Examples:  "^Space" = Ctrl+Space      "#c" = Win+C      "^+F9" = Ctrl+Shift+F9
;              "CapsLock" = the CapsLock key      "!x" = Alt+X
;   NOTE: pick something free. "^Space" collides with IDE autocomplete + IME;
;         some voice assistants grab Ctrl+Alt. Good picks: "^!c" (Ctrl+Alt+C),
;         "^+F9", "#/" (Win+/), "!q" (Alt+Q).
global ACTIVATE_KEY := "^!c"   ; Ctrl+Alt+C

; Arm by DOUBLE-TAPPING CapsLock. Single press still works as normal Caps Lock.
; When true, ACTIVATE_KEY above is ignored. Set false to use ACTIVATE_KEY instead.
global USE_CAPSLOCK_DOUBLETAP := false

; Cycle-paste key (walk back through the ring):
global PASTE_KEY := "^+v"    ; Ctrl+Shift+V
;   Click + drag the badge to move it.
; Colors  (edit these to reskin the badge)
global C_BG     := "0D1B2A"   ; deep navy card
global C_ARMED  := "00E676"   ; tech green when armed
global C_OFF    := "5A6B82"   ; muted slate when off
global C_NEW    := "40C4FF"   ; sky blue (paste flash)
global C_HINT   := "3E5266"   ; dim navy hint text
; ----------------------------------------

global armed      := false
global ring       := []
global cycleIdx   := 0
global lastClick  := 0
global clickCount := 0
global cHead := 0, cStatus := 0, cHint := 0
global badgeW := 0, badgeH := 0, badgeY := 0, shownX := 0, hiddenX := 0
global isShown := false, sliding := false, holdUntil := 0

BuildBadge()
Redraw()
Flash("ClipRing ready", C_HINT)
SetTimer(() => Redraw(), -1800)

; ---------- bind the (configurable) hotkeys ----------
if USE_CAPSLOCK_DOUBLETAP {
    Hotkey("~CapsLock", CapsDoubleTap)        ; ~ keeps native Caps Lock working
} else {
    try
        Hotkey(ACTIVATE_KEY, (*) => ToggleArmed())
    catch as e
        MsgBox("ClipRing: couldn't set '" ACTIVATE_KEY "' as the activation key.`nEdit ACTIVATE_KEY at the top of the script.`n`n" e.Message)
}
try
    Hotkey(PASTE_KEY, (*) => CyclePaste())
catch as e
    MsgBox("ClipRing: couldn't set '" PASTE_KEY "' as the paste key.`n`n" e.Message)

; ---------- tray ----------
A_TrayMenu.Delete()
A_TrayMenu.Add("Arm / disarm (" ArmLabel() ")", (*) => ToggleArmed())
A_TrayMenu.Add("Clear ring", (*) => ClearRing())
A_TrayMenu.Add("Show / hide badge", (*) => ToggleBadge())
A_TrayMenu.Add("Exit", (*) => ExitApp())
try TraySetIcon("shell32.dll", 44)

; ============================================================
;  The live badge (always-on-top, draggable, semi-transparent)
; ============================================================
BuildBadge() {
    global
    gBadge := Gui("+AlwaysOnTop -Caption +ToolWindow +Owner")
    gBadge.BackColor := C_BG
    gBadge.MarginX := 11, gBadge.MarginY := 8

    gBadge.SetFont("s6 bold", "Segoe UI")
    cHead := gBadge.Add("Text", "c" C_HINT " w140", "◆ CLIPRING")

    gBadge.SetFont("s13 bold", "Segoe UI")
    cStatus := gBadge.Add("Text", "c" C_OFF " w140 y+3", "○ OFF")

    gBadge.SetFont("s6", "Segoe UI")
    cHint := gBadge.Add("Text", "c" C_HINT " w140 y+7",
        ArmLabel() " arm · Shift read`n" PrettyKey(PASTE_KEY) " cycle · " (AUTO_HIDE ? "edge to peek" : "drag to move"))

    gBadge.Show("AutoSize NoActivate Hide")
    gBadge.GetPos(, , &badgeW, &badgeH)
    try WinSetTransparent(215, gBadge)   ; see-through; raise toward 255 for solid
    badgeY  := A_ScreenHeight - badgeH - 50
    shownX  := A_ScreenWidth - badgeW - 16
    hiddenX := A_ScreenWidth + 4            ; parked fully off the right edge
    if AUTO_HIDE {
        gBadge.Show(Format("x{} y{} NoActivate", hiddenX, badgeY))
        isShown := false
        SetTimer(EdgePeek, 150)             ; poll cursor to reveal/hide
    } else {
        gBadge.Show(Format("x{} y{} NoActivate", shownX, badgeY))
        isShown := true
    }
}

; slide the badge in when the cursor hits the bottom-right edge, out when it leaves
EdgePeek() {
    global isShown, sliding, shownX, hiddenX, badgeY, badgeH, holdUntil
    if sliding
        return
    CoordMode("Mouse", "Screen")
    MouseGetPos(&mx, &my)
    reveal := (mx >= A_ScreenWidth - 3) && (my >= badgeY - 12)          ; cursor jammed to right edge, low
    over   := isShown && (mx >= shownX - 8) && (my >= badgeY - 8) && (my <= badgeY + badgeH + 8)
    if (reveal || over || A_TickCount < holdUntil) {
        if !isShown
            SlideTo(shownX)
    } else if isShown {
        SlideTo(hiddenX)
    }
}

SlideTo(targetX) {
    global gBadge, isShown, sliding, shownX, badgeY
    sliding := true
    gBadge.GetPos(&cx)
    step := (targetX > cx) ? 70 : -70
    x := cx
    loop {
        x += step
        if ((step > 0 && x >= targetX) || (step < 0 && x <= targetX)) {
            gBadge.Move(targetX, badgeY)
            break
        }
        gBadge.Move(x, badgeY)
        Sleep(6)
    }
    isShown := (targetX = shownX)
    sliding := false
}

; briefly reveal the badge on an action (arm/copy/paste), then let it auto-hide
PeekReveal(ms := 1300) {
    global AUTO_HIDE, holdUntil, isShown, shownX, sliding
    if !AUTO_HIDE
        return
    holdUntil := A_TickCount + ms
    if (!isShown && !sliding)
        SlideTo(shownX)
}

Redraw(*) {
    global armed, cStatus, C_ARMED, C_OFF
    cStatus.SetFont("c" (armed ? C_ARMED : C_OFF))
    cStatus.Text := armed ? "●  ARMED" : "○  OFF"
}

Flash(msg, color) {
    global cStatus
    cStatus.SetFont("c" color)
    cStatus.Text := msg
}

ToggleBadge() {
    global gBadge
    if DllCall("IsWindowVisible", "ptr", gBadge.Hwnd)
        gBadge.Hide()
    else
        gBadge.Show("NoActivate")
}

; ============================================================
;  Copy-on-select: watch the left button, act on release
; ============================================================
*~LButton:: {
    global armed, lastClick, clickCount, DRAG_PX
    if !armed
        return

    now := A_TickCount
    clickCount := (now - lastClick < 400) ? clickCount + 1 : 1
    lastClick  := now

    MouseGetPos(&x1, &y1)
    KeyWait("LButton")
    MouseGetPos(&x2, &y2)

    if GetKeyState("Shift", "P")       ; escape hatch: select-to-read, no copy
        return

    dragged    := ((x2 - x1) ** 2 + (y2 - y1) ** 2) > (DRAG_PX ** 2)
    multiClick := clickCount >= 2

    if (dragged || multiClick)
        DoCopy()
}

DoCopy() {
    global ring, C_ARMED
    if IsPasswordFocused()             ; best-effort secret guard (Win32 fields only)
        return

    Sleep(40)                          ; let the selection settle before copying
    saved := A_Clipboard
    A_Clipboard := ""
    SendEvent("^c")                    ; Event mode copies more reliably across apps
    if !ClipWait(0.6) {
        A_Clipboard := saved
        return
    }
    text := A_Clipboard
    if (text = "")
        return

    PushRing(text)
    Flash("✓  copied", C_ARMED)
    PeekReveal(1000)
    SetTimer(() => Redraw(), -900)
}

PushRing(text) {
    global ring, cycleIdx, MAXITEMS
    if (ring.Length > 0 && ring[ring.Length] = text)
        return                         ; skip exact dupes of the newest item
    ring.Push(text)
    while (ring.Length > MAXITEMS)
        ring.RemoveAt(1)               ; evict oldest -> ring stays capped
    cycleIdx := ring.Length
    UpdateTray()
    Redraw()
}

; ============================================================
;  Cycle-paste: walk back through recent clips
; ============================================================
CyclePaste() {
    global ring, cycleIdx, C_NEW
    if (ring.Length = 0)
        return
    A_Clipboard := ring[cycleIdx]
    ClipWait(0.3)
    SendEvent("^v")
    Flash("▸  pasted " cycleIdx "/" ring.Length, C_NEW)
    PeekReveal(1000)
    SetTimer(() => Redraw(), -900)
    cycleIdx--
    if (cycleIdx < 1)
        cycleIdx := ring.Length        ; wrap around
}

; ============================================================
;  Toggle + helpers
; ============================================================
ToggleArmed() {
    global armed
    armed := !armed
    UpdateTray()
    Redraw()
    PeekReveal()          ; flash the badge in so you see the state change
}

; double-tap CapsLock to arm (single press stays normal Caps Lock)
CapsDoubleTap(*) {
    static last := 0
    if (A_TickCount - last < 350) {
        last := 0
        ToggleArmed()
    } else {
        last := A_TickCount
    }
}

; label for the badge/tray depending on the chosen activation method
ArmLabel() {
    global USE_CAPSLOCK_DOUBLETAP, ACTIVATE_KEY
    return USE_CAPSLOCK_DOUBLETAP ? "2×CapsLock" : PrettyKey(ACTIVATE_KEY)
}

; turn "^+Space" into "Ctrl+Shift+Space" for display
PrettyKey(k) {
    k := StrReplace(k, "^", "Ctrl ")   ; use space tokens first so inserted
    k := StrReplace(k, "+", "Shift ")  ; '+' chars don't get re-replaced
    k := StrReplace(k, "!", "Alt ")
    k := StrReplace(k, "#", "Win ")
    return StrReplace(Trim(k), " ", "+")
}

ClearRing() {
    global ring, cycleIdx
    ring := []
    cycleIdx := 0
    UpdateTray()
    Redraw()
}

UpdateTray() {
    global armed, ring, MAXITEMS
    A_IconTip := "ClipRing  -  " (armed ? "ARMED" : "off") "  |  ring " ring.Length "/" MAXITEMS
    try TraySetIcon("shell32.dll", armed ? 44 : 28)
}

IsPasswordFocused() {
    try {
        ClassNN := ControlGetFocus("A")
        style   := ControlGetStyle(ClassNN, "A")
        return (style & 0x20) != 0     ; ES_PASSWORD = 0x20
    } catch {
        return false
    }
}

; ---- make the badge draggable by clicking anywhere on it (only when pinned) ----
if !AUTO_HIDE
    OnMessage(0x201, DragBadge)
DragBadge(wParam, lParam, msg, hwnd) {
    global gBadge
    if !IsObject(gBadge)
        return
    parent := DllCall("GetParent", "ptr", hwnd, "ptr")
    if (hwnd = gBadge.Hwnd || parent = gBadge.Hwnd)
        PostMessage(0xA1, 2, 0, , gBadge)   ; WM_NCLBUTTONDOWN, HTCAPTION
}
