# ==================================================================
#  debugger.sh - vangab: RAD Debugger (raddbg)
#
#  Lo carica vangab.sh (". debugger.sh").
#  Al ritorno:  RDBG = percorso completo di raddbg.exe
#               (vuota se qualcosa e' andato storto)
#
#  Versione fissata e verificata con SHA-256: per aggiornarla cambia
#  DB_VER e DB_SHA (l'hash e' nella pagina della release su GitHub).
# ==================================================================
DB_VER=v0.9.29-alpha
DB_SHA=4cedc9f70599475e5e6559d0387b619f27baeff9ed31cab81adecbee188e5316
DB_DIR=$TOOLS/raddbg-$DB_VER

RDBG=$(find "$DB_DIR" -name raddbg.exe 2>/dev/null | head -n 1)
if [ -z "$RDBG" ]; then
    echo "Scarico RAD Debugger $DB_VER, solo la prima volta su questo PC..."
    installa_zip "https://github.com/EpicGames/raddebugger/releases/download/$DB_VER/raddbg.zip" SHA256 "$DB_SHA" "$DB_DIR"
    RDBG=$(find "$DB_DIR" -name raddbg.exe 2>/dev/null | head -n 1)
fi
[ -n "$RDBG" ] || echo "[ERRORE] Debugger non disponibile. Rete o antivirus lo bloccano?"
