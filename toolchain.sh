# ==================================================================
#  toolchain.sh - vangab: llvm-mingw (clang / clang++)
#
#  Lo carica vangab.sh (". toolchain.sh").
#  Al ritorno:  DK = cartella della toolchain, con bin nel PATH
#               (vuota se qualcosa e' andato storto)
#
#  Versione fissata e verificata con SHA-256: per aggiornarla cambia
#  TC_VER e TC_SHA (l'hash e' nella pagina della release su GitHub).
# ==================================================================
TC_VER=20261117
TC_SHA=4d002e330a0f703625aa5ccbc37e96f8f824413e163bfc7336774aabd2c3a412
TC_NAME=llvm-mingw-$TC_VER-ucrt-x86_64

DK=$TOOLS/$TC_NAME
if [ ! -f "$DK/bin/clang.exe" ]; then
    echo "Scarico llvm-mingw $TC_VER (clang/clang++), solo la prima volta su questo PC..."
    echo "(circa 190 MB, puo' richiedere qualche minuto)"
    installa_zip "https://github.com/mstorsjo/llvm-mingw/releases/download/$TC_VER/$TC_NAME.zip" SHA256 "$TC_SHA" "$TOOLS"
fi
if [ -f "$DK/bin/clang.exe" ]; then
    addpath "$DK/bin"
else
    echo "[ERRORE] Toolchain non disponibile. Rete o antivirus la bloccano?"
    DK=
fi
