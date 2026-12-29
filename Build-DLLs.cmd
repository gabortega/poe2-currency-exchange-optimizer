@echo off
rem Build-DLLs.cmd  -  builds the app's DLLs, each next to its source: Match.dll, the item-name matching
rem (src\Lib\Match.c), and the screen reader's three in src\Lib\Screen: Pixels.dll (its pixel loops, Pixels.c),
rem Names.dll (its letter reading, Names.c) and Numbers.dll (its digit matching, Numbers.c), which share Glyph.h.
rem Needs Visual Studio's C++ build tools (MSVC), found with vswhere; GitHub's Windows runners have them.
rem The app needs Match.dll to start; its screen reader needs the other three, or is switched off. CI builds them all for
rem the release.
rem   Build-DLLs.cmd [output folder]     every DLL goes to the output folder when one is given
setlocal
set "screenDir=%~dp0src\Lib\Screen\"
set "coreDir=%~dp0src\Lib\"
set "out=%~1"
set "matchOut=%~1"
if "%out%"=="" set "out=%screenDir:~0,-1%"
if "%matchOut%"=="" set "matchOut=%coreDir:~0,-1%"
set "vswhere=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%vswhere%" (
    echo vswhere.exe not found: install Visual Studio or its Build Tools, with "Desktop development with C++".
    exit /b 1
)
for /f "usebackq delims=" %%i in (`"%vswhere%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "vs=%%i"
if not defined vs (
    echo Visual Studio's C++ build tools not found: add "Desktop development with C++" in the Visual Studio Installer.
    exit /b 1
)
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
call "%vs%\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 1
set "work=%TEMP%\PoE2-CX-Optimizer-DLLs"
if not exist "%work%" mkdir "%work%"
rem /MT: the C runtime inside the DLL, so it needs only KERNEL32.dll (no Visual C++ Redistributable)
for %%d in (Names Numbers Pixels) do (
    cl /nologo /O2 /W4 /MT /LD "%screenDir%%%d.c" /Fo"%work%\\" /Fe"%out%\%%d.dll" /link /NOLOGO /IMPLIB:"%work%\%%d.lib" || exit /b 1
    echo Built %out%\%%d.dll
)
cl /nologo /O2 /W4 /MT /LD "%coreDir%Match.c" /Fo"%work%\\" /Fe"%matchOut%\Match.dll" /link /NOLOGO /IMPLIB:"%work%\Match.lib" || exit /b 1
echo Built %matchOut%\Match.dll
