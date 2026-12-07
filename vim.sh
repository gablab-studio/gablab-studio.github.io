# ==================================================================
#  vim.sh - vangab: Vim per Windows (gvim.exe e vim.exe)
#
#  Lo carica vangab.sh (". vim.sh").
#  Al ritorno:  GVIM   = percorso di gvim.exe (Vim con la sua finestra)
#               VIMEXE = percorso di vim.exe  (Vim nel terminale, per SSH)
#               (vuote se qualcosa e' andato storto)
#
#  Pacchetto ufficiale firmato di vim-win32-installer. Versione fissata
#  e verificata con SHA-256: per aggiornarla cambia VIM_VER e VIM_SHA
#  (l'hash e' nella pagina della release su GitHub, accanto allo zip).
# ==================================================================
VIM_VER=9.2.1479
VIM_SHA=89eecacfc4f72dc98a6fdcf8a4b46a14ff5b6f8a61d935e07bb228ef5d0d0463
VIM_DIR=$TOOLS/vim-$VIM_VER

GVIM=$(find "$VIM_DIR" -maxdepth 3 -name gvim.exe 2>/dev/null | head -n 1)
if [ -z "$GVIM" ]; then
    echo "Scarico Vim $VIM_VER, solo la prima volta su questo PC..."
    installa_zip "https://github.com/vim/vim-win32-installer/releases/download/v$VIM_VER/gvim_${VIM_VER}_x64_signed.zip" SHA256 "$VIM_SHA" "$VIM_DIR"
    GVIM=$(find "$VIM_DIR" -maxdepth 3 -name gvim.exe 2>/dev/null | head -n 1)
fi
if [ -n "$GVIM" ]; then
    VIMEXE=$(dirname "$GVIM")/vim.exe
else
    echo "[ERRORE] Vim non disponibile. Rete o antivirus lo bloccano?"
    VIMEXE=
fi
