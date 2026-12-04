# ==================================================================
#  sdl3.sh - vangab: SDL3 (pacchetto devel mingw)
#
#  Lo carica vangab.sh (". sdl3.sh").
#  Al ritorno:  SDL3 = cartella di SDL3 per x64 (con include/, lib/, bin/)
#               (vuota se qualcosa e' andato storto)
#
#  Il pacchetto ha solo la libreria dinamica: si linka la import lib
#  "$SDL3/lib/libSDL3.dll.a" e accanto all'eseguibile serve una copia
#  di "$SDL3/bin/SDL3.dll".
#
#  Versione fissata e verificata con SHA-256: per aggiornarla cambia
#  SDL_VER e SDL_SHA (l'hash e' nella pagina della release su GitHub).
# ==================================================================
SDL_VER=3.4.22
SDL_SHA=18ae5d4d6fd5ee3d2f1b1333d317f849a3e0ac4dc1c607e2d8adc20a652ad24f

SDL3=$TOOLS/SDL3-$SDL_VER/x86_64-w64-mingw32
if [ ! -f "$SDL3/include/SDL3/SDL.h" ]; then
    echo "Scarico SDL3 $SDL_VER, solo la prima volta su questo PC..."
    installa_zip "https://github.com/libsdl-org/SDL/releases/download/release-$SDL_VER/SDL3-devel-$SDL_VER-mingw.zip" SHA256 "$SDL_SHA" "$TOOLS"
fi
if [ ! -f "$SDL3/include/SDL3/SDL.h" ]; then
    echo "[ERRORE] SDL3 non disponibile. Rete o antivirus la bloccano?"
    SDL3=
fi
