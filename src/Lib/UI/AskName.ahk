; AskName.ahk  -  the New item dialog, which asks for an item name the reader is unsure of
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib\UI" folder.
; Settings and shared data are globals set at the top of the main script; the wording and the helpers
; shared by the windows are in Core.ahk.
; 
; Called by Screen\Reader.ahk: AskName.

#Requires AutoHotkey v2.0

; ================================================================ New item

AskName(side, suggestion, warning := "") {
    answer := ""
    choices := [suggestion]                         ; my best reading, ready to correct
    for name in KnownNames
        choices.Push(name)
    dlg := Gui("+AlwaysOnTop +ToolWindow", "New item")
    dlg.SetFont("s10", "Segoe UI")
    dlg.AddText("w300", warning "I am not sure about the item under " side ". Correct it if needed and I will remember it.")
    combo := dlg.AddComboBox("w300 Choose1", choices)
    btn := dlg.AddButton("w90 Default", "Save")
    btn.OnEvent("Click", Accept)
    dlg.OnEvent("Close", (*) => dlg.Destroy())
    dlg.OnEvent("Escape", (*) => dlg.Destroy())
    dlg.Show()
    WinWaitClose dlg.Hwnd
    return answer

    Accept(*) {
        answer := ResolveName(combo.Text)
        dlg.Destroy()
    }
}
