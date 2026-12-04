# ==================================================================
#  raylib.sh - vangab: raylib (pacchetto win64 mingw-w64)
#
#  Lo carica vangab.sh (". raylib.sh").
#  Al ritorno:  RL = cartella di raylib (con include/ e lib/)
#               (vuota se qualcosa e' andato storto)
#
#  Versione fissata e verificata con SHA-256: per aggiornarla cambia
#  RL_VER e RL_SHA (l'hash e' nella pagina della release su GitHub).
# ==================================================================
RL_VER=6.2
RL_SHA=48ba378d100fe7e13fc2c35d708764b855b815596f3b0a31746e37259283961f
RL_NAME=raylib-${RL_VER}_win64_mingw-w64

RL=$TOOLS/$RL_NAME
if [ ! -f "$RL/include/raylib.h" ]; then
    echo "Scarico raylib $RL_VER, solo la prima volta su questo PC..."
    installa_zip "https://github.com/raysan5/raylib/releases/download/$RL_VER/$RL_NAME.zip" SHA256 "$RL_SHA" "$TOOLS"
fi
if [ ! -f "$RL/include/raylib.h" ]; then
    echo "[ERRORE] raylib non disponibile. Rete o antivirus la bloccano?"
    RL=
fi
