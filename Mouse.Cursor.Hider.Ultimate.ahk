#Requires AutoHotkey v2.0
#SingleInstance Force

; --- Standard Admin Elevation ---
if !A_IsAdmin {
    try Run('*RunAs "' A_AhkPath '" /restart "' A_ScriptFullPath '"')
    ExitApp()
}

; --- Configuration ---
CoordMode("Mouse", "Screen")
Global Enabled       := true
Global IdleThreshold := 3000 
Global IsHidden      := false
Global LastX := 0, LastY := 0, LastTime := A_TickCount

; --- Initialize 1x1 Shield Window ---
Global FakeWindow := Gui("+AlwaysOnTop -Caption +ToolWindow")
FakeWindow.BackColor := "000000" 
WinSetTransparent(1, FakeWindow)

; --- Tray Menu Construction ---
A_TrayMenu.Delete()
A_TrayMenu.Add("Enabled", ToggleStatus)
A_TrayMenu.Check("Enabled")
A_TrayMenu.Add() ; Separator

; Threshold Options
A_TrayMenu.Add("3 Seconds", (itemName, *) => SetThreshold(3000, itemName))
A_TrayMenu.Add("5 Seconds", (itemName, *) => SetThreshold(5000, itemName))
A_TrayMenu.Add("10 Seconds", (itemName, *) => SetThreshold(10000, itemName))

; Set Default Checkmark
A_TrayMenu.Check("3 Seconds")

A_TrayMenu.Add() ; Separator
A_TrayMenu.Add("Manual Reload (Ctrl+Shift+S)", (*) => Reload())
A_TrayMenu.Add("Exit", (*) => ExitApp())

OnExit((*) => RestoreCursors())
Persistent
SetTimer(CheckMouse, 100) 

CheckMouse() {
    Global IsHidden, LastX, LastY, LastTime, Enabled, IdleThreshold
    
    if (!Enabled)
        return

    MouseGetPos(&CurrentX, &CurrentY, &id)
    
    ; Wake Logic
    if (Abs(CurrentX - LastX) > 2 || Abs(CurrentY - LastY) > 2) {
        if (IsHidden) {
            RestoreCursors()
            FakeWindow.Hide()
            IsHidden := false ; <--- Fixed: Changed = to :=
        }
        LastX := CurrentX, LastY := CurrentY, LastTime := A_TickCount
        return
    } 

    ; Hide Logic
    if (!IsHidden && (A_TickCount - LastTime > IdleThreshold)) {
        try {
            Class := WinGetClass(id)
            if (Class ~= "i)(Chrome|Mozilla|Edge|Framework|WidgetWin)")
                FakeWindow.Opt("+E0x20 +E0x8")
            else
                FakeWindow.Opt("-E0x20 +E0x8")
        } catch {
            FakeWindow.Opt("-E0x20 +E0x8")
        }
        
        FakeWindow.Show("x" CurrentX " y" CurrentY " w1 h1 NoActivate")
        SetBlankCursor()
        IsHidden := true
    }
}

SetThreshold(Ms, MenuName) {
    Global IdleThreshold := Ms
    for item in ["3 Seconds", "5 Seconds", "10 Seconds"]
        try A_TrayMenu.Uncheck(item)
    try A_TrayMenu.Check(MenuName)
}

ToggleStatus(*) {
    Global Enabled := !Enabled
    if (Enabled) {
        A_TrayMenu.Check("Enabled")
    } else {
        A_TrayMenu.Uncheck("Enabled")
        if (IsHidden) {
            RestoreCursors()
            FakeWindow.Hide()
            Global IsHidden := false
        }
    }
}

SetBlankCursor() {
    static IDs := [32512, 32513, 32514, 32515, 32516, 32642, 32643, 32644, 32645, 32646, 32648, 32649, 32650]
    static Mask := Buffer(128, 0xFF), AndB := Buffer(128, 0)
    hBlank := DllCall("CreateCursor", "Ptr", 0, "Int", 0, "Int", 0, "Int", 32, "Int", 32, "Ptr", Mask, "Ptr", AndB, "Ptr")
    for ID in IDs {
        DllCall("SetSystemCursor", "Ptr", DllCall("CopyIcon", "Ptr", hBlank, "Ptr"), "Int", ID)
    }
}

RestoreCursors() => DllCall("SystemParametersInfo", "UInt", 0x57, "UInt", 0, "Ptr", 0, "UInt", 0)

^+s::Reload()