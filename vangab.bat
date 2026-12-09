@echo off
rem ==================================================================
rem  vangab.bat - il tuo ambiente, su qualsiasi Windows
rem
rem  Installazione su un PC nuovo (basta internet):
rem    curl -LO https://gablab-studio.github.io/vangab.bat && vangab
rem
rem  Questo file trova l'sh di Git (se Git non c'e' scarica MinGit, versione
rem  fissata + SHA-256), scarica l'ultima versione di vangab.sh e la lancia:
rem  tutta la logica e' li'. "vangab help" per i comandi.
rem ==================================================================
setlocal
title vangab
if defined VANGAB_BASEURL (set "BASEURL=%VANGAB_BASEURL%") else (set "BASEURL=https://gablab-studio.github.io")
set "VHOME=%LOCALAPPDATA%\vangab"
set "GIT_VER=2.56.1.2"
set "GIT_TAG=v2.56.1.windows.2"
set "GIT_SHA=e9a9cad9be796c049d2bf709aadb728d85615011675b8e0c67548bda66f30d28"
set "MINGIT=%VHOME%\tools\mingit-%GIT_VER%"

rem la cartella della versione precedente (vangab-sketch) diventa quella di vangab
if not exist "%VHOME%" if exist "%LOCALAPPDATA%\vangab-sketch" move "%LOCALAPPDATA%\vangab-sketch" "%VHOME%" >nul 2>&1
if not exist "%VHOME%\lib" mkdir "%VHOME%\lib"
if exist "%VHOME%\.canc" del "%VHOME%\.canc"
rem una copia fissa di questo script: la usano i task di VS Code dei progetti
if /i not "%~f0"=="%VHOME%\vangab.bat" copy /y "%~f0" "%VHOME%\vangab.bat" >nul 2>&1

rem --- sh: MinGit di vangab, altrimenti quello di Git installato, altrimenti scarica MinGit ---
set "SH="
if exist "%MINGIT%\usr\bin\sh.exe" set "SH=%MINGIT%\usr\bin\sh.exe"
if not defined SH for /f "delims=" %%g in ('where git 2^>nul') do (
    if not defined SH if exist "%%~dpg..\usr\bin\sh.exe" set "SH=%%~dpg..\usr\bin\sh.exe"
    if not defined SH if exist "%%~dpg..\..\usr\bin\sh.exe" set "SH=%%~dpg..\..\usr\bin\sh.exe"
)
if not defined SH if exist "%ProgramFiles%\Git\usr\bin\sh.exe" set "SH=%ProgramFiles%\Git\usr\bin\sh.exe"
if not defined SH call :mingit
if not defined SH (
    echo [ERRORE] Non trovo l'sh di Git e non riesco a scaricare MinGit.
    exit /b 1
)

rem --- vangab.sh: sempre l'ultima versione; senza rete usa la copia salvata ---
curl -fsSL -o "%VHOME%\lib\vangab.sh.tmp" "%BASEURL%/vangab.sh" >nul 2>&1 && move /y "%VHOME%\lib\vangab.sh.tmp" "%VHOME%\lib\vangab.sh" >nul
if exist "%VHOME%\lib\vangab.sh.tmp" del "%VHOME%\lib\vangab.sh.tmp"
if not exist "%VHOME%\lib\vangab.sh" (
    echo [ERRORE] Non riesco a scaricare vangab.sh e non ne ho una copia salvata.
    exit /b 1
)

set "VANGAB_BASEURL=%BASEURL%"
rem VANGAB_SH: Vim lo usa per richiamare vangab.sh (F5, F6, :Mode...)
set "VANGAB_SH=%SH%"
"%SH%" "%VHOME%\lib\vangab.sh" %*
set "RC=%errorlevel%"
if not exist "%VHOME%\.canc" exit /b %RC%

rem --- vangab canc: vangab.sh ha cancellato il resto; qui la cartella dei
rem     componenti (compreso l'sh che girava) e questo script ---
echo Cancello %VHOME% e %~nx0, poi chiudo.
rmdir /s /q "%VHOME%" 2>nul & (goto) 2>nul & del "%~f0"

rem ------------------------------------------------------------------
:mingit
echo Git non c'e': scarico MinGit %GIT_VER% (sh e strumenti di base), solo la prima volta...
if not exist "%MINGIT%" mkdir "%MINGIT%"
curl -L --fail -o "%VHOME%\mingit.zip" "https://github.com/git-for-windows/git/releases/download/%GIT_TAG%/MinGit-%GIT_VER%-64-bit.zip" || exit /b 1
set "GOT="
for /f "skip=1 delims=" %%h in ('certutil -hashfile "%VHOME%\mingit.zip" SHA256') do if not defined GOT set "GOT=%%h"
set "GOT=%GOT: =%"
if /i not "%GOT%"=="%GIT_SHA%" (
    echo [ERRORE] MinGit scaricato non corrisponde all'hash atteso: non lo uso.
    del "%VHOME%\mingit.zip" >nul 2>&1
    exit /b 1
)
tar -xf "%VHOME%\mingit.zip" -C "%MINGIT%" || exit /b 1
del "%VHOME%\mingit.zip" >nul 2>&1
if exist "%MINGIT%\usr\bin\sh.exe" set "SH=%MINGIT%\usr\bin\sh.exe"
exit /b 0
