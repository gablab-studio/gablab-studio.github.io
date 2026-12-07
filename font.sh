# ==================================================================
#  font.sh - vangab: font JetBrains Mono (quello di IntelliJ)
#
#  Lo carica vangab.sh (". font.sh").
#  Lo installa solo per l'utente, senza permessi di amministratore:
#  i file vanno in %LOCALAPPDATA%\Microsoft\Windows\Fonts e Windows li
#  conosce grazie al registro (HKCU). "vangab canc" li toglie.
#  Al ritorno:  FONTOK = 1 se il font e' installato
#
#  Versione fissata e verificata con SHA-256: per aggiornarla cambia
#  FONT_VER e FONT_SHA.
# ==================================================================
FONT_VER=2.304
FONT_SHA=6f6376c6ed2960ea8a963cd7387ec9d76e3f629125bc33d1fdcd7eb7012f7bbf
FONT_DIR=$LA/Microsoft/Windows/Fonts
FONT_KEY='HKCU\Software\Microsoft\Windows NT\CurrentVersion\Fonts'

FONTOK=
if [ -f "$FONT_DIR/JetBrainsMono-Regular.ttf" ]; then
    FONTOK=1
else
    echo "Installo il font JetBrains Mono $FONT_VER, solo la prima volta su questo PC..."
    _fx=$TOOLS/font-x
    rm -rf "$_fx"
    if installa_zip "https://github.com/JetBrains/JetBrainsMono/releases/download/v$FONT_VER/JetBrainsMono-$FONT_VER.zip" SHA256 "$FONT_SHA" "$_fx"; then
        mkdir -p "$FONT_DIR"
        for _f in "$_fx"/fonts/ttf/*.ttf; do
            [ -f "$_f" ] || continue
            _n=$(basename "$_f")
            cp -f "$_f" "$FONT_DIR/" &&
                reg add "$FONT_KEY" //v "${_n%.ttf} (TrueType)" //t REG_SZ //d "$(dos "$FONT_DIR/$_n")" //f >/dev/null
        done
        [ -f "$FONT_DIR/JetBrainsMono-Regular.ttf" ] && FONTOK=1
    fi
    rm -rf "$_fx"
    [ -n "$FONTOK" ] || echo "[!] Font non installato: Vim usera' Consolas."
fi
