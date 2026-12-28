; CreateRate.ahk  -  the Create Rate dialog: a pair typed as the exchange shows it
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib\UI" folder.
; Settings and shared data are globals set at the top of the main script; the wording and the helpers
; shared by the windows are in Core.ahk.
; 
; Called by EditRates.ahk: ManualEntry.

#Requires AutoHotkey v2.0

; ================================================================ dialogs

; Adds a pair by typing what the exchange shows, in the same layout as the game.
; Stays open after saving, so several pairs can be entered in a row.
ManualEntry() {
    static dlg := 0
    if dlg {                                        ; already open
        dlg.Show()
        return
    }
    names := KnownNames.Clone()
    for list in [Items, LearnedNames]
        for name in list
            if !InList(names, name)
                names.Push(name)

    dlg := Gui("-MinimizeBox -MaximizeBox +Owner" Win.Hwnd, "Create Rate")
    dlg.BackColor := "1B1B1F"
    dlg.SetFont("s10 cE8E6E3", "Segoe UI")
    dlg.MarginX := 18, dlg.MarginY := 16            ; room for the frames around the sections
    field := " Background2A2A30"

    ; ---- section 1: the two items
    lblWant := dlg.AddText("xm w290", "Buying")
    dlg.AddText("x+10 w280", "Selling")
    picWant := dlg.AddPicture("xm y+8 w20 h20")
    cbWant := dlg.AddComboBox("x+6 yp-3 w259 r15 Sort" field ComboStyle(), names)
    picHave := dlg.AddPicture("x+15 yp+3 w20 h20")
    cbHave := dlg.AddComboBox("x+6 yp-3 w254 r15 Sort" field ComboStyle(), names)
    for box in [cbWant, cbHave]
        IconCombo(box, (line, text) => text, 0x302A2A, 0xE3E6E8)
    cbWant.OnEvent("Change", (*) => ShowPicture(picWant, cbWant))
    cbHave.OnEvent("Change", (*) => ShowPicture(picHave, cbHave))

    ; ---- section 2: the trades and messages
    lblAvail := dlg.AddText("xm y+24 w580", "Available Trades, first row:  ratio (Buying : Selling) and stock")
    avA := dlg.AddEdit("xm y+6 w80" field), dlg.AddText("x+6 yp+4", ":")
    avB := dlg.AddEdit("x+6 yp-4 w80" field), avS := dlg.AddEdit("x+30 w110" field)
    dlg.AddText("xm y+12 w580", "Competing Trades, first row (optional):  ratio and stock")
    coA := dlg.AddEdit("xm y+6 w80" field), dlg.AddText("x+6 yp+4", ":")
    coB := dlg.AddEdit("x+6 yp-4 w80" field), coS := dlg.AddEdit("x+30 w110" field)
    note := dlg.AddText("xm y+14 w580 r2 cA9A7A3", "Stock is optional. Without Competing Trades, selling back is only estimated, without stock.")
    btnSave := dlg.AddButton("x420 y+18 w90 Default", "Save")
    btnSave.OnEvent("Click", SaveEntry)
    btnClose := dlg.AddButton("x+8 w90", "Close")
    btnClose.OnEvent("Click", CloseEntry)
    for part in [[lblWant, cbHave], [lblAvail, note]]
        AddFrame(dlg, 600, part[1], part[2], 0, 0)  ; this window has a fixed size
    dlg.MarginX := 8, dlg.MarginY := 8              ; from the frames to the edge of the window
    dlg.OnEvent("Close", CloseEntry)
    dlg.OnEvent("Escape", CloseEntry)
    ShowOverApp(dlg, RatesUi ? RatesUi.dlg : Win)

    SaveEntry(*) {
        want := ListedName(cbWant.Text, names), have := ListedName(cbHave.Text, names)
        if (want = "")
            return Complain(NotListed("Buying", cbWant.Text, names))
        if (have = "")
            return Complain(NotListed("Selling", cbHave.Text, names))
        if (want = have)
            return Complain("Pick two different items.")
        avail := TypedRow(avA.Value, avB.Value, avS.Value)
        if !avail
            return Complain("Fill in both Available numbers, such as 24 : 1. Use at most 2 decimals, and only whole numbers for stock.")
        comp := 0
        if (Trim(coA.Value coB.Value coS.Value) != "") {
            comp := TypedRow(coA.Value, coB.Value, coS.Value)
            if !comp
                return Complain("Fill in both Competing numbers, or leave all three empty.")
            if (comp.a / comp.b < avail.a / avail.b * 0.9999)
                return Complain("These two do not fit: nobody bids more than the best offer asks. Check both ratios.")
        }
        if RatesUi                                  ; newer than any edit still waiting
            for key in [want "|" have, have "|" want]
                if RatesUi.pending.Has(key)
                    RatesUi.pending.Delete(key)
        StoreRead(want, have, [avail], comp ? [comp] : [], true, false, false, true)
        for box in [avA, avB, avS, coA, coB, coS]
            box.Value := ""
        note.Value := "Saved " ShortName(want) " / " ShortName(have) ". Enter the next pair, or close."
        cbWant.Focus()
    }

    ; Picture of the chosen item beside the field; none while the name is incomplete.
    ShowPicture(pic, box) {
        icon := ItemIcon(ListedName(box.Text, names))
        if icon
            pic.Value := "HICON:*" icon
        pic.Visible := icon != 0
    }

    Complain(text) {
        MsgBox text, "PoE2 CX Optimizer", "Owner" dlg.Hwnd
    }

    CloseEntry(*) {
        for box in [cbWant, cbHave]
            if IconCombos.Has(box.Hwnd)
                IconCombos.Delete(box.Hwnd)
        dlg.Destroy()
        dlg := 0
    }
}

; The item as it is spelled in the list, or "" if it is not there. Case does not matter.
ListedName(text, names) {
    text := Trim(RegExReplace(StrReplace(text, Chr(0x2019), "'"), "\s+", " "))
    for name in names
        if (name = text)
            return name
    return ""
}

; Message for an item that is not in the list, with the closest name if there is one.
NotListed(side, text, names) {
    text := Trim(text)
    if (text = "")
        return "Choose the item under " side "."
    near := FuzzyMatcher(text, names, 0.6)
    return 'There is no item called "' text '" (' side ')'
        . (near = "" ? ". Choose one from the list." : '. Did you mean "' near '"?')
}
