; EditRates.ahk  -  the Edit Rates window: every saved rate, Exclude ticks, editing
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib\UI" folder.
; Settings and shared data are globals set at the top of the main script; the wording and the helpers
; shared by the windows are in Core.ahk.
; 
; Called by MainWindow.ahk: ShowRates, TickInput (the tickboxes, see Icons.ahk).

#Requires AutoHotkey v2.0

; ================================================================ saved rates window

; Lists every stored rate, one line per direction. The buttons below it work on
; the list. Edits, deletions, refreshes ("pending") and Exclude ticks ("ticks") wait until OK or
; Apply, and Cancel drops them.
ShowRates() {
    global RatesUi
    if RatesUi {
        RatesUi.dlg.Show()
        return
    }
    dlg := Gui("+Resize +Owner" Win.Hwnd, "Edit Rates")
    dlg.BackColor := "1B1B1F"
    dlg.SetFont("s10 cE8E6E3", "Segoe UI")
    dlg.MarginX := 18, dlg.MarginY := 16            ; room for the frames around the sections
    field := " Background2A2A30"
    view := {dlg: dlg, rows: [], key: "", column: 2, down: false, editing: false, loaded: "", pending: Map()
        , ticks: ExcludedRates.Clone(), found: "", matches: [], filling: false
        , page: 1, pages: 1, searchIn: LoadSearchIn()
        , hideApi: IniRead(IniPath, "Options", "HideApiRates", "0") = "1"}

    ; ---- section 1: search, table and what can be done with it
    dlg.AddText("xm ym+4", "Search")
    view.search := dlg.AddEdit("x+8 yp-4 w320" field)
    view.search.OnEvent("Change", (*) => TurnPage(1))
    dlg.SetFont(, "Segoe MDL2 Assets")              ; the icon font of Windows, E71C is a funnel
    btnFilter := dlg.AddButton("x+6 yp-1 w32 h27", Chr(0xE71C))
    btnFilter.OnEvent("Click", (ctrl, *) => ShowSearchMenu(ctrl))
    dlg.SetFont(, "Segoe UI")
    ShowSearchHint(view)
    chkApi := dlg.AddCheckbox("x+12 yp+5 " (view.hideApi ? "Checked" : ""), "Hide API rates")
    chkApi.OnEvent("Click", HideApiRates)
    view.count := dlg.AddText("x+16 yp w330 cA9A7A3")
    view.list := dlg.AddListView("xm y+12 w1414 r16 NoSort Checked Background24242A cE8E6E3"
        , ["Exclude?", "Buying", "Selling", "Best row", "Average", "Stock", "Gold per unit", "Group (buy)", "Age", "Source"])
    IconTable(view.list, RateCell, 1)
    AddHeaderTick(view.list)
    view.list.OnEvent("ItemCheck", (*) => TickRates())
    view.list.OnEvent("ItemSelect", (*) => (Critical("On"), PickRate()))
    view.list.OnEvent("DoubleClick", (*) => EditRate())
    view.list.OnEvent("ColClick", (ctrl, column) => SortRates(column))

    btnCreate := dlg.AddButton("xm y+8 w80", "Create")
    btnCreate.OnEvent("Click", (*) => ManualEntry())
    view.edit := dlg.AddButton("x+8 w80", "Edit")
    view.edit.OnEvent("Click", (*) => EditRate())
    view.remove := dlg.AddButton("x+8 w80", "Delete")
    view.remove.OnEvent("Click", (*) => DeleteRates())
    view.refresh := dlg.AddButton("x+8 w80", "Refresh")
    view.refresh.OnEvent("Click", (*) => RefreshRates(false))
    view.refreshAll := dlg.AddButton("x+8 w90", "Refresh All")
    view.refreshAll.OnEvent("Click", (*) => RefreshRates(true))
    btnNone := dlg.AddButton("x+8 w90", "Exclude All")
    btnNone.OnEvent("Click", (*) => TickAll(true))
    btnAll := dlg.AddButton("x+8 w90", "Include All")
    btnAll.OnEvent("Click", (*) => TickAll(false))
    view.first := dlg.AddButton("x1146 yp w36", "<<")
    view.first.OnEvent("Click", (*) => TurnPage(1))
    view.back := dlg.AddButton("x+8 w36", "<")
    view.back.OnEvent("Click", (*) => TurnPage(RatesUi.page - 1))
    view.pageText := dlg.AddText("x+8 yp+5 w110 Center", "")
    view.next := dlg.AddButton("x+8 yp-5 w36", ">")
    view.next.OnEvent("Click", (*) => TurnPage(RatesUi.page + 1))
    view.last := dlg.AddButton("x+8 w36", ">>")
    view.last.OnEvent("Click", (*) => TurnPage(RatesUi.pages))

    ; ---- section 2: the selected rate
    view.title := dlg.AddText("xm y+24 w1414 cE8C46A")
    lblRatio := dlg.AddText("xm y+12", "Ratio (Buying : Selling)")
    view.a := dlg.AddEdit("x+8 yp-4 w80" field)
    lblColon := dlg.AddText("x+6 yp+4", ":")
    view.b := dlg.AddEdit("x+6 yp-4 w80" field)
    lblStock := dlg.AddText("x+16 yp+4", "Stock")
    view.stock := dlg.AddEdit("x+8 yp-4 w90" field)
    for box in [view.a, view.b, view.stock]
        box.OnEvent("Change", (*) => (Critical("On"), UpdateRateButtons()))

    ; ---- section 3: messages
    view.note := dlg.AddText("xm y+24 w1414 r2 cA9A7A3")

    btnOk := dlg.AddButton("x1186 y+18 w80 Default", "OK")
    btnOk.OnEvent("Click", (*) => ConfirmRates())
    btnCancel := dlg.AddButton("x+8 w80", "Cancel")
    btnCancel.OnEvent("Click", CloseRates)
    view.apply := dlg.AddButton("x+8 w80", "Apply")
    view.apply.OnEvent("Click", (*) => ApplyRates())
    dlg.OnEvent("Close", CloseRates)
    dlg.OnEvent("Escape", CloseRates)

    ; Share of the extra width and height added to x, y, width and height of each control.
    ; The table takes the extra space. Everything below it moves down, and the page
    ; buttons, OK, Cancel and Apply also stay at the right edge.
    rules := [[view.list, 0, 0, 1, 1], [view.title, 0, 1, 1, 0], [view.note, 0, 1, 1, 0]]
    for ctrl in [btnCreate, view.edit, view.remove, view.refresh, view.refreshAll, btnNone, btnAll, lblRatio, view.a, lblColon, view.b, lblStock, view.stock]
        rules.Push([ctrl, 0, 1, 0, 0])
    for ctrl in [view.first, view.back, view.pageText, view.next, view.last, btnOk, btnCancel, view.apply]
        rules.Push([ctrl, 1, 1, 0, 0])
    for part in [[view.search, btnCreate, 0, 1], [view.title, view.a, 1, 0], [view.note, view.note, 1, 0]]
        rules.Push(AddFrame(dlg, 1434, part*)*)
    dlg.MarginX := 8, dlg.MarginY := 8              ; from the frames to the edge of the window
    dlg.Show("Hide AutoSize")
    dlg.GetClientPos(, , &baseW, &baseH)
    places := []
    for rule in rules {
        rule[1].GetPos(&x, &y, &w, &h)
        places.Push({ctrl: rule[1], x: x, y: y, w: w, h: h, fx: rule[2], fy: rule[3], fw: rule[4], fh: rule[5]})
    }
    dlg.Opt("+MinSize" (baseW - 470) "x" (baseH - 160))
    dlg.OnEvent("Size", ResizeRates)

    RatesUi := view
    FillRates()
    if (RateBook.Count || ApiBook.Count)
        TellRates("Select a rate to edit, refresh or delete it. Tick Exclude? to keep a rate out of all routes. Changes are saved when you press OK or Apply.")
    else
        TellRates("No rates yet. Add one with Create, or close this window and " (Reader ? "press " KeyRead " in the game or " : "") "use Fetch Rates.")
    ShowOverApp(dlg)
    view.search.Focus()

    ResizeRates(g, state, w, h) {
        if (state = -1 || !RatesUi)
            return
        moreW := w - baseW, moreH := h - baseH
        for item in places {
            item.ctrl.Move(item.x + moreW * item.fx, item.y + moreH * item.fy, item.w + moreW * item.fw, item.h + moreH * item.fh)
            item.ctrl.Redraw()
        }
        SizeRateColumns()
    }
}

; Cancel, Esc and the X: closes, dropping anything not applied.
CloseRates(*) {
    global RatesUi
    dlg := RatesUi.dlg
    RatesUi := 0
    dlg.Destroy()
}

; OK: apply, then close. Enter in the search box must not close the window.
ConfirmRates() {
    if (RatesUi.dlg.FocusedCtrl = RatesUi.search)
        return
    if ApplyRates()
        CloseRates()
}

; Fills the table with the rates that match the search, keeping the selection.
; Every word has to appear in one of the places ticked in the filter menu, normally the two
; names: "vaal div" finds Vaal / Divine.
FillRates() {
    before := Critical("On")                        ; see the note at the top
    static PageSize := 100                          ; long lists are slow to fill
    words := StrSplit(Trim(RegExReplace(RatesUi.search.Value, "\s+", " ")), " ")
    rows := []
    all := AllRates()
    for key, rate in all {
        waiting := RatesUi.pending.Has(key) ? RatesUi.pending[key] : 0, gone := false
        if waiting {
            if !waiting.deleted
                rate := waiting.rate                ; shown as it will be
            else if ApiBook.Has(key)
                rate := ApiBook[key], waiting := 0, gone := true  ; the fetched one takes its place
            else
                continue
        }
        if (RatesUi.hideApi && SourceOf(rate) = "api") {
            if (gone || !RateBook.Has(key))
                continue
            rate := RateBook[key]                   ; your own, even if the fetched one counts now
        }
        names := StrSplit(key, "|")
        places := (RatesUi.searchIn["Buying"] ? names[2] "`n" : "") (RatesUi.searchIn["Selling"] ? names[1] "`n" : "")
        places .= (RatesUi.searchIn["Group (buy)"] ? GroupOf(names[2]).search "`n" : "")
            . (RatesUi.searchIn["Group (sell)"] ? GroupOf(names[1]).search : "")
        fits := true
        for word in words
            if (word != "" && !InStr(places, word))
                fits := false
        if fits
            rows.Push({key: key, give: names[1], get: names[2], rate: rate, change: waiting && !waiting.refresh ? "edited" : "", gold: GoldCosts.Has(names[2]) ? GoldCosts[names[2]] : ""
                , stock: rate.cap = "" ? "" : Round(rate.cap * rate.avg)})
    }
    found := rows.Length, RatesUi.matches := []     ; every match, also on other pages
    for row in rows
        RatesUi.matches.Push(row.key)
    rows := SortList(rows, RateGoesBefore)
    RatesUi.pages := Max(1, Ceil(found / PageSize))
    RatesUi.page := Max(1, Min(RatesUi.page, RatesUi.pages))
    sorted := rows, rows := [], skip := (RatesUi.page - 1) * PageSize
    Loop Min(PageSize, found - skip)
        rows.Push(sorted[skip + A_Index])
    list := RatesUi.list
    selected := Map(), at := 0                      ; kept when the list is rebuilt
    while (at := list.GetNext(at))
        selected[RatesUi.rows[at].key] := true
    RatesUi.filling := true, RatesUi.rows := rows
    list.Opt("-Redraw")
    list.Delete()
    for i, row in rows {
        rate := row.rate
        list.Add((selected.Has(row.key) || row.key = RatesUi.key ? "Select" : "") (RatesUi.ticks.Has(row.key) ? " Check" : ""), "", ShortName(row.get), ShortName(row.give)
            , rate.none ? "no trades" : Ratio(rate.best), rate.none ? "-" : Ratio(rate.avg)
            , row.stock = "" ? (rate.none ? "-" : "?") : row.stock
            , row.gold = "" ? "?" : row.gold
            , GroupOf(row.get).group
            , ShowAge(rate), (row.change != "" ? row.change : SourceName(SourceOf(rate))) (rate.sure ? "" : " ?"))
    }
    SizeRateColumns()
    list.Opt("+Redraw")
    RatesUi.filling := false
    RatesUi.found := found " of " all.Count " rates"
    RatesUi.pageText.Value := "Page " RatesUi.page " of " RatesUi.pages
    RatesUi.first.Enabled := RatesUi.back.Enabled := RatesUi.page > 1
    RatesUi.next.Enabled := RatesUi.last.Enabled := RatesUi.page < RatesUi.pages
    ShowWaiting()
    PickRate()
    Critical(before)
}

; The same for the table in Edit Rates.
RateCell(row, column) {
    if (!RatesUi || (column != 2 && column != 3) || row > RatesUi.rows.Length)
        return 0
    return [column = 2 ? RatesUi.rows[row].get : RatesUi.rows[row].give]
}

; Group of an item, such as Runes; empty texts for an item that is not in Items.jsonl.
GroupOf(name) => ItemGroups.Has(name) ? ItemGroups[name] : {group: "", search: ""}

; ---- where the search looks: a Map with these names, each true or false

; The groups are those of the item being bought (buy) and of the item being sold (sell).
PlaceNames() => ["Buying", "Selling", "Group (buy)", "Group (sell)"]

LoadSearchIn() {
    saved := IniRead(IniPath, "Options", "SearchIn", "Buying,Selling")
    places := Map(), any := false
    for place in PlaceNames() {
        places[place] := InStr("," saved ",", "," place ",") > 0
        any := any || places[place]
    }
    if !any
        places["Buying"] := places["Selling"] := true
    return places
}

; The ticked places, such as "Buying, Selling".
SearchPlaces(searchIn, separator := ", ") {
    text := ""
    for place in PlaceNames()
        if searchIn[place]
            text .= (text = "" ? "" : separator) place
    return text
}

; Grey text in the empty search box.
ShowSearchHint(view) {
    hint := "Search in: " SearchPlaces(view.searchIn)
    Tell(view.search.Hwnd, 0x1501, 1, StrPtr(hint)) ; EM_SETCUEBANNER
}

; Filter button: a menu below it with a tick for every place.
ShowSearchMenu(ctrl) {
    choices := Menu()
    for place in PlaceNames() {
        choices.Add(place, (item, *) => ToggleSearchIn(item))
        if RatesUi.searchIn[place]
            choices.Check(place)
    }
    CoordMode "Menu", "Screen"
    WinGetPos(&x, &y, , &h, ctrl.Hwnd)
    choices.Show(x, y + h)
}

ToggleSearchIn(place) {
    if !RatesUi
        return
    RatesUi.searchIn[place] := !RatesUi.searchIn[place]
    if (SearchPlaces(RatesUi.searchIn) = "") {
        RatesUi.searchIn[place] := true
        TellRates("The search needs at least one ticked place.")
        return
    }
    IniWrite(SearchPlaces(RatesUi.searchIn, ","), IniPath, "Options", "SearchIn")
    ShowSearchHint(RatesUi)
    TellRates("The search now looks in: " SearchPlaces(RatesUi.searchIn) ".")
    TurnPage(1)
}

; Shows another page of the table. FillRates keeps the number within range.
TurnPage(page) {
    Critical
    if (KeepEdit() = -1)                            ; the edit needs correcting first
        return
    RatesUi.page := page
    FillRates()
}

; The numbers keep their width, the two names share the rest. At the width the window opens
; with, the longest item name fits.
SizeRateColumns() {
    RatesUi.list.GetPos(, , &w)
    widths := [98, 0, 0, 94, 94, 76, 106, 150, 72, 88], rest := w - 24  ; 24: scroll bar and border
    for width in widths
        rest -= width
    widths[2] := widths[3] := Max(rest // 2, 60)
    for i, width in widths
        RatesUi.list.ModifyCol(i, width)
    ShowHeaderTick(RatesUi.list)
}

; Order of the list, by number where the column has numbers.
RateGoesBefore(a, b) {
    x := RateSortKey(a), y := RateSortKey(b)
    if (x = "" || y = "")                           ; unknown values stay at the bottom
        return x != "" && y = ""
    order := IsNumber(x) && IsNumber(y) ? (x < y ? -1 : x > y ? 1 : 0) : StrCompare(x, y)
    return RatesUi.down ? order > 0 : order < 0
}

RateSortKey(row) {
    switch RatesUi.column {
        case 1: return (RatesUi.ticks.Has(row.key) ? "a|" : "b|") row.get "|" row.give  ; ticked first
        case 2: return row.get "|" row.give
        case 3: return row.give "|" row.get
        case 4: return row.rate.none ? "" : row.rate.best
        case 5: return row.rate.none ? "" : row.rate.avg
        case 6: return row.stock
        case 7: return row.gold
        case 8: return GroupOf(row.get).group = "" ? "" : GroupOf(row.get).group "|" row.get "|" row.give
        case 9: return A_TickCount - row.rate.t
        default: return SourceName(SourceOf(row.rate))
    }
}

SortRates(column) {
    RatesUi.down := column = RatesUi.column ? !RatesUi.down : false
    RatesUi.column := column
    TurnPage(1)
}

; Compares the ticks in the list with those known. They count from OK or Apply on.
TickRates() {
    Critical
    if (!RatesUi || RatesUi.filling)
        return
    for i, row in RatesUi.rows {
        ticked := RatesUi.list.GetNext(i - 1, "Checked") = i
        if (ticked = RatesUi.ticks.Has(row.key))
            continue
        if ticked
            RatesUi.ticks[row.key] := true
        else
            RatesUi.ticks.Delete(row.key)
    }
    ShowWaiting()
    UpdateRateButtons()
}

; Works in both tables. Space, or a click on the tickbox of one of several selected rows,
; changes all of them. The tickbox in the header changes the whole page. Ctrl+A selects the
; whole page. Everything else is left to Windows.
TickInput(wParam, lParam, msg, hwnd) {
    parent := DllCall("GetParent", "ptr", hwnd, "ptr")  ; the table, if this is its header
    if (RatesUi && (hwnd = RatesUi.list.Hwnd || parent = RatesUi.list.Hwnd) && !RatesUi.filling)
        list := RatesUi.list
    else
        return
    if (hwnd != list.Hwnd) {
        if (msg = 0x100 || hwnd != HeaderOf(list) || !OnHeaderTick(hwnd, lParam) || !list.GetCount())
            return                                  ; other clicks sort or resize
        TickRows(list, !IsPageTicked(list), true)
        return 0
    }
    if (msg = 0x100) {
        if (wParam = 0x41 && GetKeyState("Ctrl") && !GetKeyState("Alt")) {  ; Ctrl+A
            list.Modify(0, "Select")                ; 0: every row
            return 0
        }
        if (wParam != 0x20 || !list.GetCount("Selected"))
            return
        if !(lParam & 0x40000000)                   ; not again while the key is held down
            TickRows(list, !AllSelectedTicked(list))
        return 0
    }
    ; A click. Where is it: row, column, and the right edge of the first column?
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    hit := Buffer(24, 0), NumPut("int", x, "int", y, hit)
    Tell(list.Hwnd, 0x1039, 0, hit.Ptr)             ; LVM_SUBITEMHITTEST
    row := NumGet(hit, 12, "int") + 1
    if (row < 1 || row > list.GetCount() || NumGet(hit, 16, "int") != 0)
        return                                      ; not in the Exclude column
    area := Buffer(16, 0)
    Tell(list.Hwnd, 0x1038, row - 1, area.Ptr)      ; LVM_GETSUBITEMRECT
    left := NumGet(area, 0, "int"), right := left + Tell(list.Hwnd, 0x101D, 0, 0)  ; LVM_GETCOLUMNWIDTH
    if (x >= right - Scaled(26)) {                  ; on the tickbox
        list.Focus()
        exclude := !IsTicked(list, row)
        if (list.GetNext(row - 1) = row && list.GetCount("Selected") > 1)
            TickRows(list, exclude)
        else
            list.Modify(row, exclude ? "Check" : "-Check")  ; the ItemCheck event does the rest
        return 0
    }
    if (x < left + Scaled(24)) {
        ; Windows still has its own, unseen tickbox here. Pass the click on beside it, so
        ; that it selects the row as anywhere else.
        DllCall("SendMessageW", "ptr", hwnd, "uint", msg, "ptr", wParam, "ptr", ((left + Scaled(36)) & 0xFFFF) | ((y & 0xFFFF) << 16))
        return 0
    }
}

; Pixels at the Windows scaling in use.
Scaled(size) => Round(size * A_ScreenDPI / 96)

IsTicked(list, row) => list.GetNext(row - 1, "Checked") = row

AllSelectedTicked(list) {
    at := 0
    while (at := list.GetNext(at))
        if !IsTicked(list, at)
            return false
    return true
}

; ---- tickbox in the header of the Exclude column

HeaderOf(list) => Tell(list.Hwnd, 0x101F, 0, 0)     ; LVM_GETHEADER

; The header gets the pictures of the tickboxes, as Windows has its own only at the left.
AddHeaderTick(list) {
    boxes := Tell(list.Hwnd, 0x1002, 2, 0)          ; LVM_GETIMAGELIST: 0 is empty, 1 is ticked
    Tell(HeaderOf(list), 0x1208, 0, boxes)          ; HDM_SETIMAGELIST
}

; Shows the tickbox to the right of the title, ticked when every row of the page is.
ShowHeaderTick(list) {
    wide := A_PtrSize = 8
    column := Buffer(wide ? 72 : 48, 0)             ; HDITEM, only its format and picture are used
    NumPut("uint", 0x24, column)
    if !Tell(HeaderOf(list), 0x120B, 0, column.Ptr) ; HDM_GETITEM
        return
    at := wide ? 28 : 20, style := NumGet(column, at, "int")
    pic := wide ? 40 : 28, picture := NumGet(column, pic, "int")
    newStyle := (style & ~3) | 1 | 0x800 | 0x1000 ; to the right, with a picture, after the text
    newPicture := IsPageTicked(list) ? 1 : 0
    if (newStyle != style || newPicture != picture) {
        NumPut("int", newStyle, column, at), NumPut("int", newPicture, column, pic)
        Tell(HeaderOf(list), 0x120C, 0, column.Ptr) ; HDM_SETITEM
    }
}

IsPageTicked(list) {
    Loop list.GetCount()
        if !IsTicked(list, A_Index)
            return false
    return list.GetCount() > 0
}

; True if a click on the header, at the position in lParam, is on its tickbox.
OnHeaderTick(head, lParam) {
    area := Buffer(16, 0)
    Tell(head, 0x1207, 0, area.Ptr)                 ; HDM_GETITEMRECT of the first column
    x := lParam << 48 >> 48, right := NumGet(area, 8, "int")
    return x >= right - Scaled(28) && x < right - Scaled(5)  ; the edge itself resizes the column
}

; Changes the selected rows, or with "whole" every row of the page. Only Edit Rates has tickboxes now.
TickRows(list, exclude, whole := false) => TickSelected(exclude, whole)

NextRow(list, at, whole) => !whole ? list.GetNext(at) : at < list.GetCount() ? at + 1 : 0

; The same for rates in Edit Rates, where OK or Apply is still needed.
TickSelected(exclude, whole) {
    Critical
    changed := 0, at := 0
    RatesUi.filling := true
    while (at := NextRow(RatesUi.list, at, whole)) {
        key := RatesUi.rows[at].key
        if (RatesUi.ticks.Has(key) = exclude)
            continue
        changed += 1
        if exclude
            RatesUi.ticks[key] := true
        else
            RatesUi.ticks.Delete(key)
        RatesUi.list.Modify(at, exclude ? "Check" : "-Check")
    }
    RatesUi.filling := false
    ShowWaiting()
    UpdateRateButtons()
    TellRates((changed = 1 ? "1 rate" : changed " rates") " will be " (exclude ? "excluded" : "included again") " when you press OK or Apply.")
}

; Tickbox "Hide API rates": the table shows only rates of your own.
HideApiRates(ctrl, *) {
    Critical
    if (KeepEdit() = -1) {                          ; the edit needs correcting first
        ctrl.Value := !ctrl.Value
        return
    }
    RatesUi.hideApi := ctrl.Value = 1
    IniWrite(RatesUi.hideApi ? "1" : "0", IniPath, "Options", "HideApiRates")
    LoadRate(0)                                     ; the selected pair may show another rate now
    TurnPage(1)
}

; Exclude All and Include All: for every rate, or for those left by the search and by
; "Hide API rates".
TickAll(exclude) {
    Critical
    filtered := Trim(RatesUi.search.Value) != "" || RatesUi.hideApi
    changed := 0
    for key in RatesUi.matches {
        if (RatesUi.ticks.Has(key) = exclude)
            continue
        changed += 1
        if exclude
            RatesUi.ticks[key] := true
        else
            RatesUi.ticks.Delete(key)
    }
    if (!exclude && !filtered)                     ; also ticks of rates that were deleted since
        RatesUi.ticks.Clear()
    FillRates()
    UpdateRateButtons()
    TellRates((changed = 1 ? "1 rate" : changed " rates") (filtered ? " in this view" : "")
        . " will be " (exclude ? "excluded" : "included again") " when you press OK or Apply.")
}

; Exclude ticks that differ from what is saved.
CountTicks() {
    count := 0
    for key, unused in RatesUi.ticks
        count += !ExcludedRates.Has(key)
    for key, unused in ExcludedRates
        count += !RatesUi.ticks.Has(key)
    return count
}

CountWaiting() => RatesUi.pending.Count + CountTicks()

ShowWaiting() {
    waiting := CountWaiting()
    RatesUi.count.Value := RatesUi.found (waiting ? ", " waiting " not applied yet" : "")
    ShowHeaderTick(RatesUi.list)
}

; Shows the selected rate in the fields. An edit in progress is kept as pending when
; another rate is selected.
PickRate() {
    if !RatesUi
        return
    count := RatesUi.list.GetCount("Selected")
    row := count = 1 ? RatesUi.rows[RatesUi.list.GetNext(0)] : 0
    key := row ? row.key : ""
    if (key != "" && key = RatesUi.key) {
        UpdateRateButtons()
        return
    }
    kept := KeepEdit()
    LoadRate(row)
    RatesUi.title.Value := row ? "Buying " row.get " with " row.give (IsFetched(row) ? "  (fetched from GGG, cannot be edited or deleted)" : "") : count ? count " rates selected" : "Select a rate to edit it, or several to delete them."
    UpdateRateButtons()
    if (kept = 1)
        FillRates()                                 ; show the kept edit in the list
}

; Puts a rate into the fields, or empties them. Fields stay locked until Edit.
LoadRate(row) {
    best := row ? row.rate.best : 0
    RatesUi.key := row ? row.key : "", RatesUi.editing := false
    RatesUi.a.Value := !best ? "" : best >= 1 ? Plain(best) : 1
    RatesUi.b.Value := !best ? "" : best >= 1 ? 1 : Plain(1 / best)
    RatesUi.stock.Value := row ? row.stock : ""
    RatesUi.loaded := RateFields()
}

RateFields() => RatesUi.a.Value "|" RatesUi.b.Value "|" RatesUi.stock.Value

IsEdited() => RatesUi.editing && RateFields() != RatesUi.loaded

HasRateChanges() => CountWaiting() > 0 || IsEdited()

UpdateRateButtons() {
    if !RatesUi
        return
    count := RatesUi.list.GetCount("Selected")
    RatesUi.edit.Enabled := count = 1 && !IsFetched(RatesUi.rows[RatesUi.list.GetNext(0)])
    own := false, removable := false, at := 0       ; fetched rates can be neither refreshed nor deleted
    while (at := RatesUi.list.GetNext(at)) {
        own := own || RateBook.Has(RatesUi.rows[at].key)
        removable := removable || !IsFetched(RatesUi.rows[at])
    }
    RatesUi.remove.Enabled := removable
    RatesUi.refresh.Enabled := own
    RatesUi.refreshAll.Enabled := RateBook.Count > 0
    RatesUi.apply.Enabled := HasRateChanges()
    for box in [RatesUi.a, RatesUi.b, RatesUi.stock]
        box.Enabled := RatesUi.editing
}

; True if the rate shown in a row of the list came from GGG.
IsFetched(row) => SourceOf(row.rate) = "api"

; Edit button or double-click: unlocks the fields for the selected rate. Fetched rates
; stay as GGG published them.
EditRate() {
    Critical
    if (RatesUi.key = "" || RatesUi.list.GetCount("Selected") != 1)
        return
    if IsFetched(RatesUi.rows[RatesUi.list.GetNext(0)]) {
        TellRates("Rates fetched from GGG cannot be edited. To use your own rate for this pair, add it with Create.")
        return
    }
    RatesUi.editing := true
    UpdateRateButtons()
    TellRates("Change the ratio or stock, then press OK or Apply. Stock is in the item you are buying, and optional.")
    RatesUi.a.Focus()
}

; Moves the edit in the fields to pending. Returns 1 if kept, 0 if there was none,
; -1 if the numbers are not valid.
KeepEdit() {
    if !IsEdited()
        return 0
    row := TypedRow(RatesUi.a.Value, RatesUi.b.Value, RatesUi.stock.Value)
    if !row {
        TellRates("That edit was not accepted. Fill in both numbers, such as 24 : 1, with at most 2 decimals and a whole number for stock.", true)
        return -1
    }
    ; Counts as typed by hand, from now.
    rate := {rows: [row], offers: true, t: A_TickCount, sure: true, none: false, typed: true}
    Recount(rate)
    RatesUi.pending[RatesUi.key] := {deleted: false, refresh: false, rate: rate}
    RatesUi.loaded := RateFields()
    return 1
}

; Marks the selected rates for deletion. They leave the list now, the data on OK or Apply.
; Rates fetched from GGG are skipped.
DeleteRates() {
    Critical
    keys := [], skipped := 0, at := 0
    while (at := RatesUi.list.GetNext(at)) {
        if IsFetched(RatesUi.rows[at])
            skipped += 1
        else
            keys.Push(RatesUi.rows[at].key)
    }
    if !keys.Length
        return
    for key in keys
        RatesUi.pending[key] := {deleted: true, refresh: false}
    LoadRate(0)
    FillRates()
    TellRates((keys.Length = 1 ? "1 rate" : keys.Length " rates") " will be deleted when you press OK or Apply."
        . (skipped ? " " skipped " fetched from GGG left as they are." : ""))
}

; Confirms that rates of your own, read or typed, still hold: their age starts again at 0.
; Takes the selected rates, or all of them, also those the search hides. Rates fetched
; from GGG are left alone.
RefreshRates(everything) {
    Critical
    if (KeepEdit() = -1)
        return
    keys := []
    if everything {
        for key, unused in RateBook
            keys.Push(key)
    } else {
        at := 0
        while (at := RatesUi.list.GetNext(at))
            keys.Push(RatesUi.rows[at].key)
    }
    done := 0, skipped := 0
    for key in keys {
        if !RateBook.Has(key) {
            skipped += 1
            continue
        }
        if RatesUi.pending.Has(key) {               ; about to be deleted, or just edited
            if RatesUi.pending[key].deleted
                continue
            rate := RatesUi.pending[key].rate
            rate.t := A_TickCount
        } else {
            rate := RateBook[key].Clone()
            rate.t := A_TickCount
            RatesUi.pending[key] := {deleted: false, refresh: true, rate: rate}
        }
        done += 1
    }
    FillRates()
    if (RatesUi.list.GetCount("Selected") = 1)      ; a fetched rate may have given way to your own
        LoadRate(RatesUi.rows[RatesUi.list.GetNext(0)])
    UpdateRateButtons()
    TellRates((done = 1 ? "1 rate" : done " rates") " will count as read just now when you press OK or Apply."
        . (skipped ? " " skipped " fetched from GGG left as they are." : ""))
}

; Writes all pending changes. False if the edit in the fields is not valid.
ApplyRates() {
    Critical
    if (KeepEdit() = -1)
        return false
    if !CountWaiting()
        return true
    changes := RatesUi.pending, done := CountTicks(), doubtful := ""
    SaveExcludedRates(RatesUi.ticks)
    RatesUi.pending := Map()
    for key, change in changes {
        if (!RateBook.Has(key) && !ApiBook.Has(key)) ; cleared in the meantime
            continue
        if (change.refresh && RateBook.Has(key) && RateBook[key].t > change.rate.t)
            continue                                ; read again in the meantime: keep the new values
        names := StrSplit(key, "|"), done += 1
        if change.deleted
            DeleteRate(key)
        else
            SetRate(names[1], names[2], change.rate)
    }
    for key, change in changes {
        names := StrSplit(key, "|")
        there := FindRate(names[1], names[2]), back := FindRate(names[2], names[1])
        if (!change.deleted && there && back && !back.est && there.v * back.v > 1.0001)
            doubtful := ShortName(names[2]) " / " ShortName(names[1])
    }
    RatesUi.editing := false
    RenderTable()                                   ; also refreshes this window
    if (doubtful != "")
        TellRates("Applied. Check " doubtful ": with the opposite rate, trading back and forth would make a profit.", true)
    else
        TellRates(done = 1 ? "1 change applied." : done " changes applied.")
    return true
}

TellRates(text, problem := false) {
    RatesUi.note.SetFont(problem ? "cFF6B6B" : "cA9A7A3")
    RatesUi.note.Value := text
}
