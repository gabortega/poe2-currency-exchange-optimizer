; Build-Content.ahk  -  builds what the app needs in this folder: Items.jsonl and the icons
; The app runs it when Items.jsonl or icons are missing, and when you agree to update after
; a new league has started. You can also double-click it, for example when GGG adds items
; mid-league: it shows what changed in Items.jsonl and asks first.
;
; Names, categories, groups and gold costs: https://poe2db.tw/us/Currency_Exchange
; Item ids (as the exchange API knows them) and pictures: https://repoe-fork.github.io/poe2
; Icons are named after the last part of the item's id, such as Icon\CurrencyModValues.png
; for the Divine Orb. Icons you already have are kept. Items.jsonl is replaced only as a
; whole, and the old one is kept as Items.jsonl.bak.
; Item list: PoE2DB, CC BY-NC-SA 3.0. Game data and artwork belong to GGG.

#Requires AutoHotkey v2.0
#SingleInstance Force

page := "https://poe2db.tw/us/Currency_Exchange"
site := "https://repoe-fork.github.io/poe2/"
target := A_ScriptDir "\Items.jsonl"
folder := A_ScriptDir "\Icon"
title := "Build content"
; Started by the app, which reports problems itself, so only progress is shown:
;   auto    something is missing. Builds Items.jsonl only if there is none.
;   league  a new league has started. Rebuilds Items.jsonl without asking.
mode := A_Args.Length ? A_Args[1] : ""
byApp := (mode = "auto" || mode = "league")

try TraySetIcon(A_ScriptDir "\App.ico")          ; same icon as the app
progress := Gui("+AlwaysOnTop -MinimizeBox", title)
label := progress.AddText("w320", "Getting the game's item list...")
bar := progress.AddProgress("w320")
progress.OnEvent("Close", (*) => ExitApp(byApp ? 1 : 0))
progress.Show()

data := StrReplace(Fetch(site "base_items.min.json", "poe2-base-items.json"), "\/", "/")
itemsText := (mode = "auto" && FileExist(target)) ? "" : BuildItems(data)
iconsText := DownloadIcons(data)
progress.Destroy()
if !byApp
    MsgBox(itemsText (itemsText != "" ? "`n`n" : "") iconsText, title, "Iconi")
ExitApp()

; ================================================================ Items.jsonl

; Returns a line for the final message.
BuildItems(data) {
    label.Value := "Reading the Currency Exchange page..."
    items := ReadPage(Fetch(page, "poe2db-currency-exchange.html"))
    if (items.Length < 100)
        Fail("Found only " items.Length " items on PoE2DB. The page may have changed, so Items.jsonl was left as it is.")
    label.Value := "Matching the items with their ids..."
    candidates := ReadIds(data, items)
    old := ReadOld(target)

    lines := [], added := [], changed := [], noId := [], unsure := []
    for item in items {
        id := ChooseId(candidates[item.name], old.ids.Get(item.name, ""), &doubt)
        if (id = "" && old.ids.Has(item.name))
            id := old.ids[item.name]             ; not in the export: keep the id we had
        if (id = "")
            noId.Push(item.name)
        else if doubt
            unsure.Push(item.name)
        line := '{"name": "' Json(item.name) '"' (id != "" ? ', "id": "' id '"' : "")
            . ', "category": "' Json(item.category) '", "group": "' Json(item.group) '", "gold": ' item.gold "}"
        lines.Push(line)
        if !old.lines.Has(item.name)
            added.Push(item.name)
        else if (old.lines[item.name] != line)
            changed.Push(item.name)
    }
    kept := Map()
    for item in items
        kept[item.name] := true
    removed := []
    for name in old.lines
        if !kept.Has(name)
            removed.Push(name)

    if !(added.Length || changed.Length || removed.Length) {
        try FileSetTime(, target)                ; checked now: the app compares this time with the league's (ItemsBehindLeague)
        return "Items.jsonl is up to date: the " items.Length " items on PoE2DB are all in it, unchanged."
    }
    if (!byApp && old.lines.Count) {
        text := "Found " items.Length " items on PoE2DB."
            . Listed("New", added) Listed("Changed (gold, group or id)", changed) Listed("No longer on the exchange", removed)
            . Listed("No id found, so the app cannot fetch their rates", noId)
            . Listed("Several ids possible, the first was taken", unsure)
            . "`n`nReplace Items.jsonl? The current file is kept as Items.jsonl.bak."
        if (MsgBox(text, title, "YesNo Icon? Default2") != "Yes")
            return "Items.jsonl was not changed."
    }

    content := '{"source": "' page '", "fetched": "' FormatTime(A_NowUTC, "yyyy-MM-dd") '", "license": "CC BY-NC-SA 3.0", "items": '
        . lines.Length ', "id": "item ID used by the exchange API, without the leading Metadata/Items/"}' "`n"
    for line in lines
        content .= line "`n"
    try {
        file := FileOpen(target ".new", "w", "UTF-8-RAW")
        file.Write(content), file.Close()
        if FileExist(target)
            FileCopy(target, target ".bak", true)
        FileMove(target ".new", target, true)
    } catch as err
        Fail("Could not write Items.jsonl: " err.Message)
    return "Items.jsonl now has " lines.Length " items: " added.Length " new, " changed.Length " changed, "
        . removed.Length " removed. Restart the app to use them."
}

; Items in page order: {name, category, group, gold}. Each category is an <h5>, each group a
; subtitle under it, and each item a link followed by its gold cost.
ReadPage(html) {
    first := InStr(html, "<h5>")
    if !first
        return []
    last := InStr(html, '<h5 class=', , first)    ; the footer starts with these
    html := SubStr(html, first, last ? last - first : StrLen(html))
    pattern := '<h5>([^<]+)</h5>|<div class="currency-exchange-subtitle">([^<]+)</div>|<a class="[^"]*"[^>]*>([^<]+)</a><span>(\d+)</span>'
    items := [], seen := Map(), category := "", group := "", pos := 1
    while (pos := RegExMatch(html, pattern, &m, pos)) {
        pos += m.Len
        if (m[1] != "")
            category := Trim(Unescape(m[1])), group := ""
        else if (m[2] != "")
            group := Trim(Unescape(m[2]))
        else {
            name := Trim(Unescape(m[3]))
            if seen.Has(name)
                continue
            seen[name] := true
            items.Push({name: name, category: category, group: group != "" ? group : category, gold: Integer(m[4])})
        }
    }
    return items
}

; For each page item, the base items of the same name: [{id, class, tab}]. tab is the stack
; size in the currency tab, 0 for items that do not stack there.
ReadIds(data, items) {
    found := Map()
    for item in items
        found[item.name] := []
    starts := [], ids := [], pos := 1
    while (pos := RegExMatch(data, '"Metadata/Items/([^"]+)":\{', &key, pos)) {
        starts.Push(pos), ids.Push(key[1])
        pos += key.Len
    }
    for i, start in starts {
        part := SubStr(data, start, (i < starts.Length ? starts[i + 1] : StrLen(data) + 1) - start)
        if !RegExMatch(part, '"name":"((?:[^"\\]|\\.)*)"', &name)
            continue
        name := JsonText(name[1])
        if !found.Has(name)
            continue
        found[name].Push({id: ids[i]
            , class: RegExMatch(part, '"item_class":"([^"]*)"', &c) ? c[1] : ""
            , tab: RegExMatch(part, '"stack_size_currency_tab":(\d+)', &t) ? Integer(t[1]) : 0})
    }
    return found
}

; Several base items can share a name: quest versions, old versions and copies for the crafting
; bench. Keeps the tradeable one; if still in doubt, the id Items.jsonl already had.
ChooseId(list, oldId, &doubt) {
    doubt := false, keep := []
    for c in list
        if (c.class != "QuestItem" && !InStr(c.id, "Quest", true) && SubStr(c.class, -4) != "_OLD")
            keep.Push(c)
    if (keep.Length > 1) {
        stacking := []
        for c in keep
            if (c.tab > 0)
                stacking.Push(c)
        if stacking.Length
            keep := stacking
    }
    if (keep.Length > 1) {
        notBench := []
        for c in keep
            if !InStr(c.id, "Bench", true)
                notBench.Push(c)
        if notBench.Length
            keep := notBench
    }
    if (keep.Length > 1 && oldId != "")
        for c in keep
            if (c.id == oldId)
                return c.id
    doubt := keep.Length > 1
    return keep.Length ? keep[1].id : ""
}

; The current Items.jsonl: {ids: name -> id, lines: name -> line}.
ReadOld(path) {
    ids := Map(), lines := Map()
    try content := FileRead(path, "UTF-8")
    catch
        content := ""
    Loop Parse, content, "`n", "`r" {
        if !RegExMatch(A_LoopField, '"name"\s*:\s*"((?:[^"\\]|\\.)+)"', &name)
            continue
        item := JsonText(name[1])
        lines[item] := A_LoopField
        if RegExMatch(A_LoopField, '"id"\s*:\s*"([^"]+)"', &id)
            ids[item] := id[1]
    }
    return {ids: ids, lines: lines}
}

; ================================================================ icons

; Downloads the missing icons of the items in Items.jsonl. Returns a line for the final message.
DownloadIcons(data) {
    DirCreate(folder)
    ids := []
    try content := FileRead(target, "UTF-8")
    catch
        content := ""
    Loop Parse, content, "`n", "`r"
        if (InStr(A_LoopField, '"name"') && RegExMatch(A_LoopField, '"id"\s*:\s*"([^"]+)"', &m))
            ids.Push(m[1])
    if !ids.Length
        return "No icons downloaded: Items.jsonl has no items."
    bar.Opt("Range0-" ids.Length)
    done := Map(), added := 0, failed := [], errors := 0  ; errors: failed downloads in a row
    for id in ids {
        name := StrSplit(id, "/")[-1], file := folder "\" name ".png"
        label.Value := "Icon " A_Index " of " ids.Length ": " name, bar.Value := A_Index
        if FileExist(file)
            continue
        at := InStr(data, '"Metadata/Items/' id '":')
        if (!at || !RegExMatch(data, '"dds_file"\s*:\s*"([^"]+)\.dds"', &art, at)) {
            failed.Push(name)
            continue
        }
        try {
            if done.Has(art[1])                  ; several items share a picture
                FileCopy(done[art[1]], file)
            else {
                Download(site StrReplace(art[1], " ", "%20") ".png", file ".part")
                FileMove(file ".part", file, true)   ; a stopped download leaves no broken picture
                done[art[1]] := file
                Sleep 30                         ; go easy on the site
            }
            added += 1, errors := 0
        } catch {
            failed.Push(name), errors += 1
            if (errors >= 5)                     ; the connection or the site is down
                Fail("The icon downloads keep failing. Try again later. " added " icons added.")
        }
    }
    try FileDelete(folder "\Complete.txt")
    FileAppend(ids.Length, folder "\Complete.txt")   ; tells the app that nothing more can be fetched
    missing := ""
    for name in failed
        missing .= "`n  " name
    return added " icons added." (failed.Length ? "`n`nNo picture found for:" missing : "")
}

; ================================================================ helpers

Fetch(url, name) {
    file := A_Temp "\" name
    try {
        Download(url, file)
        text := FileRead(file, "UTF-8")
        FileDelete(file)
    } catch as err
        Fail("Could not download " url ":`n" err.Message "`n`nCheck your internet connection.")
    return text
}

Listed(heading, names) {
    if !names.Length
        return ""
    text := "`n`n" heading " (" names.Length "):"
    for name in names {
        if (A_Index > 12) {
            text .= "`n  and " (names.Length - 12) " more"
            break
        }
        text .= "`n  " name
    }
    return text
}

Json(text) => StrReplace(StrReplace(text, "\", "\\"), '"', '\"')

JsonText(text) {
    if !InStr(text, "\")
        return text
    text := StrReplace(text, "\\", Chr(1))
    while RegExMatch(text, "\\u([0-9A-Fa-f]{4})", &m)
        text := StrReplace(text, m[0], Chr(Integer("0x" m[1])))
    text := StrReplace(StrReplace(text, '\"', '"'), "\/", "/")
    return StrReplace(text, Chr(1), "\")
}

Unescape(text) {
    while RegExMatch(text, "&#(x[0-9A-Fa-f]+|\d+);", &m)
        text := StrReplace(text, m[0], Chr(SubStr(m[1], 1, 1) = "x" ? Integer("0" m[1]) : Integer(m[1])))
    for pair in [["&quot;", '"'], ["&lt;", "<"], ["&gt;", ">"], ["&nbsp;", " "], ["&amp;", "&"]]
        text := StrReplace(text, pair[1], pair[2])
    return text
}

; Started by the app: exit code 1, the app says what to do. Otherwise a message.
Fail(message) {
    if byApp
        ExitApp(1)
    MsgBox(message, "Build content", "Iconx")
    ExitApp()
}
