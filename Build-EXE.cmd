@echo off
rem Build-EXE.cmd   -  compiles the app into a folder to run it from, with Ahk2Exe (AutoHotkey's compiler), as one of the
rem two release packages:
rem   with screen capture: PoE2-CX-Optimizer.exe, Content\Build-Content.exe and Content\Build-KeyNames.exe, the four
rem     DLLs (Build-DLLs.cmd), Content\App.ico and the name drawings (KeyboardNames, GamepadNames), LICENSE;
rem   no-screen-capture: PoE2-CX-Optimizer-no-screen-capture.exe and Content\Build-Content.exe, compiled from a copy of
rem     src without Lib\Screen (src itself is left alone), Match.dll alone, Content\App.ico, LICENSE.
rem Only those files are written: the app's own data in the folder (the .ini, Archived, Content's item list and icons)
rem stays, so the folder the app runs from can be rebuilt in place (with the app closed: a running exe is locked).
rem Needs AutoHotkey v2 64-bit and Ahk2Exe: in %AHK_DIR% (AutoHotkey64.exe, and Compiler\Ahk2Exe.exe) when it is set, as
rem CI sets it; otherwise where the installer puts them, C:\Program Files\AutoHotkey\v2 and \Compiler. And MSVC, for
rem Build-DLLs.cmd. CI runs it: .github\workflows\build.yml and build-no-screen-capture.yml.
rem   Build-EXE.cmd [no-screen-capture] [output folder]
rem   default folder: build\PoE2-CX-Optimizer, or build\PoE2-CX-Optimizer-no-screen-capture
setlocal
set "root=%~dp0"
set "package=PoE2-CX-Optimizer"
if /i "%~1"=="no-screen-capture" (
    set "package=PoE2-CX-Optimizer-no-screen-capture"
    shift
)
set "out=%~1"
if "%out%"=="" set "out=%root%build\%package%"
if defined AHK_DIR (
    set "base=%AHK_DIR%\AutoHotkey64.exe"
    set "compiler=%AHK_DIR%\Compiler\Ahk2Exe.exe"
) else (
    set "base=%ProgramFiles%\AutoHotkey\v2\AutoHotkey64.exe"
    set "compiler=%ProgramFiles%\AutoHotkey\Compiler\Ahk2Exe.exe"
)
for %%f in ("%base%" "%compiler%") do if not exist "%%~f" (
    echo %%~f not found: install AutoHotkey v2 with its compiler, or set AHK_DIR.
    exit /b 1
)
set "icon=%root%src\Content\App.ico"
if not exist "%out%\Content" mkdir "%out%\Content" || exit /b 1
rem A running app locks its exe and DLLs: say so before anything is built (opening the exe to append fails then).
if exist "%out%\%package%.exe" (
    2>nul (>>"%out%\%package%.exe" (call )) || (
        echo %out%\%package%.exe is in use: close the app, then build again.
        exit /b 1
    )
)
if "%package%"=="PoE2-CX-Optimizer-no-screen-capture" goto :noScreen

rem With screen capture: the DLLs beside the exe, Match.dll (the app needs it to start) and the screen reader's three.
call "%root%Build-DLLs.cmd" "%out%" || exit /b 1
call :compile "%root%src\PoE2-CX-Optimizer.ahk" "%out%\PoE2-CX-Optimizer.exe" || exit /b 1
call :compile "%root%src\Content\Build-Content.ahk" "%out%\Content\Build-Content.exe" || exit /b 1
call :compile "%root%src\Content\Build-KeyNames.ahk" "%out%\Content\Build-KeyNames.exe" || exit /b 1
rem The item names drawn as each layout shows them, in Content as in src (NameDrawings)
for %%f in (App.ico KeyboardNames.png KeyboardNames.txt GamepadNames.png GamepadNames.txt) do (
    copy /y "%root%src\Content\%%f" "%out%\Content\" >nul || exit /b 1
)
copy /y "%root%LICENSE" "%out%\" >nul || exit /b 1
echo Built %out%
exit /b 0

:noScreen
rem Without screen capture: nothing of the screen reader goes in (Lib\Screen\Reader.ahk is an optional #Include "*i").
rem The scripts are compiled from a copy of src without Lib\Screen (and without the icons and data, which aren't code).
set "work=%TEMP%\PoE2-CX-Optimizer-no-screen-capture"
if exist "%work%" rmdir /s /q "%work%"
robocopy "%root%src" "%work%\src" /e /xd "%root%src\Lib\Screen" "%root%src\Content\Icon" /xf *.dll *.ini *.jsonl *.bin /njh /njs /ndl /nfl /np >nul
if errorlevel 8 (
    echo Copying src to %work% failed.
    exit /b 1
)
rem Every DLL is built, into a folder of its own; only Match.dll, which the app needs to start, goes in.
mkdir "%work%\dlls" || exit /b 1
call "%root%Build-DLLs.cmd" "%work%\dlls" || exit /b 1
copy /y "%work%\dlls\Match.dll" "%out%\" >nul || exit /b 1
call :compile "%work%\src\PoE2-CX-Optimizer.ahk" "%out%\PoE2-CX-Optimizer-no-screen-capture.exe" || exit /b 1
call :compile "%work%\src\Content\Build-Content.ahk" "%out%\Content\Build-Content.exe" || exit /b 1
copy /y "%root%src\Content\App.ico" "%out%\Content\" >nul || exit /b 1
copy /y "%root%LICENSE" "%out%\" >nul || exit /b 1
for %%d in (Pixels.dll Names.dll Numbers.dll) do (
    dir /s /b "%out%\%%d" >nul 2>&1 && (
        echo %%d is in %out%: the package without screen capture must not have it.
        exit /b 1
    )
)
rmdir /s /q "%work%"
echo Built %out%
exit /b 0

rem Compiles a script into an exe. Ahk2Exe is a windowed program: /silent sends its messages to standard output instead
rem of a dialog, and a batch file waits for it. The old exe goes first, so a failed compile can't leave it looking new.
:compile
if exist "%~2" del "%~2" 2>nul
if exist "%~2" (
    echo %~2 is in use: close the app, then build again.
    exit /b 1
)
"%compiler%" /in "%~1" /out "%~2" /base "%base%" /icon "%icon%" /silent verbose
if errorlevel 1 (
    echo Ahk2Exe failed on %~1, exit code %errorlevel%.
    exit /b 1
)
if not exist "%~2" (
    echo Ahk2Exe made no %~2.
    exit /b 1
)
for %%f in ("%~2") do echo Built %~2, %%~zf bytes
exit /b 0
