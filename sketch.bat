@echo off
rem sketch.bat e' diventato vangab.bat: questo file lo scarica e lo avvia.
echo sketch ora si chiama vangab: scarico vangab.bat qui accanto...
curl -fsSL -o "%~dp0vangab.bat" https://gablab-studio.github.io/vangab.bat || (
    echo [ERRORE] Non riesco a scaricare vangab.bat
    exit /b 1
)
echo Da ora in poi usa:  vangab
call "%~dp0vangab.bat" %*
