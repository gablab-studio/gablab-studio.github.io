#!/bin/sh
# ==================================================================
#  vangab.sh - il tuo ambiente, su qualsiasi Windows
#
#  Lo scarica e lo avvia vangab.bat con l'sh di Git: non serve lanciarlo a mano.
#
#  Uso:  vangab                   sketch in C99 (sketch.c), aperto in Vim
#        vangab c89|cpp|gfx|sdl3  sketch in C89, C++17, C99 + raylib, C99 + SDL3
#        vangab java [V]          sketch in Java (Sketch.java), V = 8 11 17 21 25
#        vangab vim [file...]     Vim con il tuo setup, nella cartella corrente
#        vangab apri FILE         gvim sul file, nella cartella del progetto (doppio clic)
#        vangab create NOME [M]   progetto vuoto NOME in modalita' M (come sopra)
#        vangab build [...]       clang nel PATH, poi build.sh del progetto qui
#                                 (C/C++: "vangab build release" = versione finale)
#        vangab debug             build.sh, poi apre l'eseguibile in RAD Debugger
#        vangab -i X [V]          scarica solo il componente X
#        vangab canc              cancella tutto quello che vangab ha creato
#        vangab help              elenco comandi
#
#  Dove finiscono le cose:
#    %USERPROFILE%\vangab    sketch, storico, statistiche kata
#    %LOCALAPPDATA%\vangab   componenti (clang, JDK, Maven, debugger, raylib, SDL3)
#                            e una copia di vangab.bat, nel PATH dell'utente:
#                            "vangab" funziona da qualsiasi cartella
#
#  Componenti, nello stesso repo (versioni fissate + hash):
#    toolchain.sh (clang), jdk.sh, maven.sh, debugger.sh, raylib.sh, sdl3.sh,
#    vim.sh, font.sh, vimplugin.sh (i plugin di Vim)
#
#  Vim: gvim nella sua finestra; vim nel terminale se sei collegato via SSH
#  (o con VANGAB_TERM=1). Il setup e' in vim/ (vimrc tuo, plugin/vangab.vim
#  per F5, F6 e i comandi): Vim richiama questo script con i comandi "_..."
#  e lo stato della sessione (modalita', strict, kata) sta in $WORK/.sessione.
#  LSP: Vim usa il clangd del clang di vangab (VANGAB_CLANGD); come si
#  compila glielo dice compile_flags.txt (sketch e progetti C/C++).
#
#  Variabili facoltative:
#    VANGAB_PROGETTI=cartella  dove persist crea i progetti (se no C:\DEV\progetti)
#    VANGAB_HEADLESS=1         non apre finestre ed esegue i programmi nella stessa
#                              console: serve per i test automatici
#    VANGAB_BASEURL=url        da dove scaricare gli script (per provarli in locale)
#    VANGAB_TERM=1             Vim nel terminale anche senza SSH
#
#  I percorsi sono nella forma C:/cartella/file, che va bene sia all'sh sia ai
#  programmi Windows. Solo il PATH vuole la forma /c/cartella (vedi addpath).
# ==================================================================
export PATH="/usr/bin:$PATH"

win() { printf '%s' "$1" | tr '\\' /; }     # C:\a\b -> C:/a/b
dos() { printf '%s' "$1" | tr / '\\'; }     # C:/a/b -> C:\a\b (per Esplora risorse)
say() { printf '%s\n' "$*"; }               # echo che non tocca le \ dei percorsi

# --- C:/a/b -> /c/a/b davanti al PATH ---
addpath() {
    _p=$(win "$1")
    _d=$(printf '%s' "$_p" | cut -c1 | tr 'A-Z' 'a-z')
    PATH="/$_d${_p#?:}:$PATH"
    export PATH
}

BASEURL=${VANGAB_BASEURL:-https://gablab-studio.github.io}
LA=$(win "$LOCALAPPDATA")
UP=$(win "$USERPROFILE")
VHOME=$LA/vangab
TOOLS=$VHOME/tools
LIB=$VHOME/lib
WORK=$UP/vangab
STORICO=$WORK/storico
KATA=$WORK/kata.csv
# il tar di Windows apre anche gli zip (quello di Git no)
WINTAR=$(win "${SYSTEMROOT:-C:\\Windows}")/System32/tar.exe
STRICT= DK= JDKV= MVNOK= RL= SDL3= RDBG= JAVA_HOME= MAVEN_HOME= GVIM= VIMEXE= FONTOK= VIMPACK=
# questo script, per Vim che lo richiama (VANGAB_SH, l'sh, lo imposta vangab.bat)
SCRIPT=$(win "$0")
SESSIONE=$WORK/.sessione
# la voce di vangab nel PATH dell'utente (scritta cosi', vale per chiunque)
ENVKEY='HKCU\Environment'
VPATH='%LOCALAPPDATA%\vangab'
# collegato via SSH: niente finestre, Vim nel terminale
if [ -n "$SSH_CONNECTION$SSH_CLIENT$SSH_TTY" ]; then VANGAB_TERM=1; fi

# ==================================================================
#  Download
# ==================================================================

# --- $1 = script di supporto: aggiorna la copia locale in $LIB;
#     se la rete non c'e' usa quella gia' salvata ---
helper() {
    mkdir -p "$(dirname "$LIB/$1")"
    # i comandi che arrivano da Vim non scaricano: usano le copie salvate
    [ -n "$OFFLINE" ] && [ -f "$LIB/$1" ] && return 0
    curl -fsSL -o "$LIB/$1.tmp" "$BASEURL/$1" 2>/dev/null && mv -f "$LIB/$1.tmp" "$LIB/$1"
    rm -f "$LIB/$1.tmp"
    [ -f "$LIB/$1" ] && return 0
    echo "[ERRORE] Non riesco a scaricare $1 e non ne ho una copia salvata."
    return 1
}

# --- installa_zip URL ALGORITMO HASH CARTELLA: scarica lo zip, controlla
#     l'hash (SHA256 o SHA512) e lo estrae nella cartella. La usano gli
#     script dei componenti ---
installa_zip() {
    _zip=$TOOLS/download.zip
    mkdir -p "$4"
    curl -L --fail -o "$_zip" "$1" || { rm -f "$_zip"; return 1; }
    _got=$(certutil -hashfile "$_zip" "$2" | sed -n 2p | tr -d ' \r' | tr 'A-F' 'a-f')
    _exp=$(printf '%s' "$3" | tr 'A-F' 'a-f')
    if [ "$_got" != "$_exp" ]; then
        echo "[ERRORE] Il file scaricato non corrisponde all'hash atteso: non lo uso."
        echo "  atteso:  $_exp"
        echo "  trovato: $_got"
        rm -f "$_zip"
        return 1
    fi
    say "Estraggo in $(dos "$4") ..."
    "$WINTAR" -xf "$_zip" -C "$4" || { rm -f "$_zip"; return 1; }
    rm -f "$_zip"
}

# --- componenti: ognuno imposta le sue variabili (vedi lo script) ---
needtc()  { [ -n "$DK" ] && return 0; helper toolchain.sh || return 1; . "$LIB/toolchain.sh"; [ -n "$DK" ]; }
needmvn() { [ -n "$MVNOK" ] && return 0; helper maven.sh || return 1; . "$LIB/maven.sh"; [ -n "$MAVEN_HOME" ] && MVNOK=1; }
needdbg() { [ -n "$RDBG" ] && return 0; helper debugger.sh || return 1; . "$LIB/debugger.sh"; [ -n "$RDBG" ]; }
needrl()  { [ -n "$RL" ] && return 0; helper raylib.sh || return 1; . "$LIB/raylib.sh"; [ -n "$RL" ]; }
needvim()  { [ -n "$GVIM" ] && return 0; helper vim.sh || return 1; . "$LIB/vim.sh"; [ -n "$GVIM" ]; }
needfont() { [ -n "$FONTOK" ] && return 0; helper font.sh || return 1; . "$LIB/font.sh"; [ -n "$FONTOK" ]; }
needplug() { [ -n "$VIMPACK" ] && return 0; helper vimplugin.sh || return 1; . "$LIB/vimplugin.sh"; [ -n "$VIMPACK" ]; }
needsdl() { [ -n "$SDL3" ] && return 0; helper sdl3.sh || return 1; . "$LIB/sdl3.sh"; [ -n "$SDL3" ]; }
needjdk() {
    [ "$JDKV" = "$JVER" ] && return 0
    helper jdk.sh || return 1
    JDK_V=$JVER
    . "$LIB/jdk.sh"
    [ -n "$JAVA_HOME" ] && JDKV=$JVER
}
# clang per il C, JDK per Java; raylib in gfx, SDL3 in sdl3
needlang()  { if [ "$FAMILY" = java ]; then needjdk; else needtc; fi; }
needextra() { if [ -n "$GFX" ]; then needrl; elif [ -n "$SDL" ]; then needsdl; fi; }

# ==================================================================
#  Sketch
# ==================================================================

# --- imposta la modalita' ($2 = versione per java); 1 se non valida ---
setmode() {
    GFX= SDL=
    case "$1" in
        c99)  MODE=c99 LABEL=c99 FAMILY=c SRC=sketch.c CC=clang STDFLAG=-std=c99 UNITY=unity.c MAINF=main.c CSTD=c99 ;;
        c89)  MODE=c89 LABEL=c89 FAMILY=c SRC=sketch.c CC=clang STDFLAG="-std=c89 -pedantic" UNITY=unity.c MAINF=main.c CSTD=c89 ;;
        cpp)  MODE=cpp LABEL=cpp FAMILY=c SRC=sketch.cpp CC=clang++ STDFLAG=-std=c++17 UNITY=unity.cpp MAINF=main.cpp CSTD=c99 ;;
        # raylib.h richiede almeno C99
        gfx)  MODE=gfx LABEL=gfx FAMILY=c SRC=sketch.c CC=clang STDFLAG=-std=c99 UNITY=unity.c MAINF=main.c CSTD=c99 GFX=1 ;;
        sdl3) MODE=sdl3 LABEL=sdl3 FAMILY=c SRC=sketch.c CC=clang STDFLAG=-std=c99 UNITY=unity.c MAINF=main.c CSTD=c99 SDL=1 ;;
        java)
            _v=${2:-25}
            case "$_v" in
                8|11|17|21|25) ;;
                *) echo "[ERRORE] Versione di Java non disponibile: \"$_v\""
                   echo "Versioni valide: 8, 11, 17, 21, 25 (predefinita)"
                   return 1 ;;
            esac
            MODE=java JVER=$_v LABEL="java $_v" FAMILY=java SRC=Sketch.java ;;
        *)  echo "[ERRORE] Modalita' sconosciuta: \"$1\""
            echo "Modalita' valide: c99 (predefinita), c89, cpp, gfx, sdl3, java"
            return 1 ;;
    esac
}

# --- compile_flags.txt FILE [flag...]: dice a clangd (l'LSP di Vim) come
#     si compila, cosi' gli errori nell'editor sono quelli di F5.
#     Un flag per riga; i percorsi relativi partono dalla cartella del file ---
scrivi_flags() {
    _f=$1
    shift
    _x=c
    [ "$MODE" = cpp ] && _x=c++
    # -x: anche i .h vanno letti come C (o C++)
    for _w in "-x$_x" $STDFLAG -Wall -Wextra "$@"; do say "$_w"; done > "$_f"
}

# --- compile_flags.txt dello sketch (cambia con la modalita') ---
flags_sketch() {
    if [ "$FAMILY" = java ]; then
        rm -f compile_flags.txt
    elif [ -n "$GFX" ]; then
        scrivi_flags compile_flags.txt -isystem "$RL/include"
    elif [ -n "$SDL" ]; then
        scrivi_flags compile_flags.txt -isystem "$SDL3/include"
    else
        scrivi_flags compile_flags.txt
    fi
}

# --- compila lo sketch; gli argomenti sono flag in piu' per il C ---
compila() {
    _s=
    [ -n "$STRICT" ] && _s=-Werror
    if [ "$FAMILY" = java ]; then
        javac -encoding UTF-8 -Xlint:all $_s -d . "$SRC"
    elif [ -n "$GFX" ]; then
        $CC $STDFLAG -Wall -Wextra $_s "$@" -static "$SRC" -o sketch.exe \
            -isystem "$RL/include" -L"$RL/lib" -lraylib -lopengl32 -lgdi32 -lwinmm
    elif [ -n "$SDL" ]; then
        # SDL3 ha solo la libreria dinamica: con -static -lSDL3 non la trova,
        # si passa la import lib per intero, e SDL3.dll va accanto a sketch.exe
        cp -f "$SDL3/bin/SDL3.dll" . 2>/dev/null
        $CC $STDFLAG -Wall -Wextra $_s "$@" -static "$SRC" -o sketch.exe \
            -isystem "$SDL3/include" "$SDL3/lib/libSDL3.dll.a"
    else
        $CC $STDFLAG -Wall -Wextra $_s "$@" -static "$SRC" -o sketch.exe
    fi
    if [ $? -ne 0 ]; then
        FAILS=$((FAILS + 1))
        echo "==== Errori di compilazione: correggi e riprova con F5 ===="
        return 1
    fi
    [ -z "$KATADONE" ] && katarecord
    return 0
}

# --- Invio: compila ed esegue in una finestra separata ---
esegui() {
    compila -O2 || return 1
    if [ "$FAMILY" = java ]; then
        _run="\"$(dos "$JAVA_HOME")\\bin\\java.exe\" -cp . Sketch"
    else
        _run='.\sketch.exe'
    fi
    if [ -n "$VANGAB_HEADLESS" ]; then
        if [ "$FAMILY" = java ]; then "$JAVA_HOME/bin/java" -cp . Sketch; else ./sketch.exe; fi
        return 0
    fi
    # nel terminale lo esegue Vim (con :!), qui gli diciamo solo cosa
    if [ -n "$VANGAB_TERM" ]; then
        say "@exec $_run"
        return 0
    fi
    say "==== Avvio $_run in una nuova finestra ===="
    printf '@echo off\r\n%s\r\necho.\r\necho ==== programma terminato: codice %%errorlevel%% ====\r\npause\r\n' "$_run" > run.bat
    # senza //wait: Vim resta libero mentre il programma gira
    cmd //c start "vangab sketch" run.bat
}

debug_sketch() {
    if [ "$FAMILY" = java ]; then
        echo "Il debug per Java non c'e' ancora: per ora usa System.out.println."
        return 1
    fi
    if [ -n "$VANGAB_TERM" ]; then
        echo "RAD Debugger ha bisogno di una finestra: dal terminale non si apre."
        return 1
    fi
    compila -g -gcodeview -O0 -Wl,--pdb= || return 1
    needdbg
    [ -n "$RDBG" ] || { echo "[ERRORE] Debugger non disponibile."; return 1; }
    echo "==== Apro sketch.exe in RAD Debugger ===="
    gui "$(dos "$RDBG")" sketch.exe
}

# --- apre un programma con finestra; niente se VANGAB_HEADLESS o nel terminale ---
gui() {
    [ -n "$VANGAB_HEADLESS" ] && return 0
    [ -n "$VANGAB_TERM" ] && return 0
    cmd //c start "" "$@"
}

# --- foglio bianco: archivia quello attuale, parte il cronometro del kata ---
newsheet() {
    [ -f "$SRC" ] && archivia "$SRC"
    : > "$SRC"
    T0=$(date +%s)
    FAILS=0
    KATADONE=
}

# --- sposta un file nello storico con data e ora (i file vuoti si cancellano) ---
archivia() {
    if [ ! -s "$1" ]; then
        rm -f "$1"
        return
    fi
    mkdir -p "$STORICO"
    mv -f "$1" "$STORICO/$(stamp)_$(basename "$1")"
}

stamp() { date +%Y-%m-%d_%H-%M-%S; }
fmt()   { printf '%d:%02d' $(($1 / 60)) $(($1 % 60)); }

# --- tempo migliore (secondi) per la modalita' $1, vuoto se nessuno ---
best() {
    [ -f "$KATA" ] || return 0
    awk -F';' -v m="$1" '{ sub(/\r$/, "") } NR > 1 && $2 == m && (b == "" || $3 + 0 < b + 0) { b = $3 } END { print b }' "$KATA"
}

# --- kata: registra il tempo della prima compilazione riuscita ---
katarecord() {
    KATADONE=1
    _el=$(($(date +%s) - T0))
    _prev=$(best "$MODE")
    [ -f "$KATA" ] || echo "data;modo;secondi;falliti" > "$KATA"
    echo "$(stamp);$MODE;$_el;$FAILS" >> "$KATA"
    echo "==== Kata: prima compilazione riuscita in $(fmt "$_el") con $FAILS tentativi falliti ===="
    if [ -z "$_prev" ]; then
        echo "==== Primo risultato registrato per $MODE ===="
    elif [ "$_el" -lt "$_prev" ]; then
        echo "==== NUOVO RECORD per $MODE! ===="
    else
        echo "==== Record $MODE: $(fmt "$_prev") ===="
    fi
}

mostrakata() {
    if [ ! -f "$KATA" ]; then
        echo "Nessun risultato ancora: completa uno sketch con una compilazione riuscita."
        return
    fi
    echo
    echo "  data                 modo   tempo  falliti"
    tail -n +2 "$KATA" | tr -d '\r' | while IFS=';' read -r _d _m _t _f; do
        printf '  %s  %-5s  %5s  %s\n' "$_d" "$_m" "$(fmt "$_t")" "$_f"
    done
    echo
    for _m in c99 c89 cpp gfx sdl3 java; do
        _b=$(best "$_m")
        [ -n "$_b" ] && echo "  record $_m: $(fmt "$_b")"
    done
    return 0
}

cambiamodo() {
    if [ -z "$1" ]; then
        echo "Uso: :Mode c99 | c89 | cpp | gfx | sdl3 | java [8|11|17|21|25]      (ora: $LABEL)"
        return 1
    fi
    _om=$MODE _ov=$JVER _os=$SRC _of=$FAMILY
    setmode "$1" "$2" || return 1
    if ! needlang || ! needextra; then
        echo "Resto in modalita' $_om."
        setmode "$_om" "$_ov"
        return 1
    fi
    if [ "$_of" != "$FAMILY" ]; then
        # linguaggio diverso: il vecchio foglio va nello storico, se ne apre uno nuovo
        [ -f "$_os" ] && archivia "$_os"
        newsheet
        echo "Il foglio $_os e' nello storico: si riparte da un foglio nuovo."
    elif [ "$_os" != "$SRC" ]; then
        [ -f "$SRC" ] && archivia "$SRC"
        [ -f "$_os" ] && mv -f "$_os" "$SRC"
        [ -f "$SRC" ] || : > "$SRC"
        echo "Il tuo codice ora e' in $SRC."
    fi
    echo "Modalita': $LABEL"
    say "@file $SRC"
}

# ==================================================================
#  Progetti: persist (lo sketch diventa un progetto) e create (progetto vuoto)
# ==================================================================
persist() {
    PNAME=$1
    if [ -z "$PNAME" ]; then
        echo "Uso: :Persist nome   (senza spazi)"
        return 1
    fi
    if [ ! -s "$SRC" ]; then
        echo "$SRC e' vuoto: scrivi qualcosa prima di farne un progetto."
        return 1
    fi
    nomeprogetto || return 1
    if [ "$FAMILY" = java ]; then
        progetto_java || return 1
        _main=$PDIR/src/main/java/Main.java
        # "class Sketch" diventa "class Main"
        sed 's/\bclass[[:space:]]\{1,\}Sketch\b/class Main/' "$SRC" > "$_main" && rm -f "$SRC"
        rm -f ./*.class
    else
        progetto_c
        _main=$PDIR/src/$MAINF
        mv -f "$SRC" "$_main"
        rm -f sketch.exe sketch.pdb
    fi
    riepilogo vim
    echo
    echo "Il progetto si apre in una nuova scheda; in questa riparti da un foglio nuovo."
    newsheet
    say "@file $SRC"
    # Vim apre il progetto in una scheda tutta sua (vedi plugin/vangab.vim)
    say "@progetto $_main"
}

# --- vangab create NOME [modalita']: progetto vuoto, senza sketch ---
crea() {
    if [ -z "$1" ]; then
        echo "Uso: vangab create nome [c99 | c89 | cpp | gfx | sdl3 | java [8|11|17|21|25]]"
        return 1
    fi
    PNAME=$1
    shift
    setmode "${1:-c99}" "$2" || return 1
    nomeprogetto || return 1
    if ! needlang || ! needextra; then
        echo "[ERRORE] Strumenti per $LABEL non disponibili: progetto non creato."
        return 1
    fi
    if [ "$FAMILY" = java ]; then
        progetto_java || return 1
        scrivi_main_java
    else
        progetto_c
        scrivi_main_c
    fi
    riepilogo
}

# --- controlla PNAME e imposta PDIR; 1 se non va bene ---
nomeprogetto() {
    case "$PNAME" in
        *" "*) echo "Niente spazi nel nome: usa - oppure _"; return 1 ;;
        */*|*\\*|*:*) echo "Il nome non puo' contenere / \\ o :"; return 1 ;;
    esac
    projroot || { echo "[ERRORE] Non riesco a creare la cartella dei progetti."; return 1; }
    PDIR=$ROOT/$PNAME
    if [ -e "$PDIR" ]; then
        say "Esiste gia': $(dos "$PDIR")"
        return 1
    fi
}

# --- struttura dei progetti C/C++; il main lo mettono persist o create ---
progetto_c() {
    mkdir -p "$PDIR/src" "$PDIR/build" "$PDIR/.vscode"
    echo "#include \"$MAINF\"" > "$PDIR/src/$UNITY"
    vendor
    marca
    scrivi_build_c
    scrivi_vscode
    # per clangd: gli stessi flag di build.sh
    set -- -D_DEBUG -Isrc
    [ -n "$SDL" ] && set -- "$@" -isystem vendor/SDL3/include
    [ -n "$GFX" ] && set -- "$@" -isystem vendor/raylib/include
    scrivi_flags "$PDIR/compile_flags.txt" "$@"
    # .cache/ e' l'indice di clangd
    printf 'build/\n.cache/\n' > "$PDIR/.gitignore"
}

progetto_java() {
    needmvn || { echo "[ERRORE] Maven non disponibile: progetto non creato."; return 1; }
    mkdir -p "$PDIR/src/main/java"
    marca
    scrivi_pom
    scrivi_build_java
    echo "target/" > "$PDIR/.gitignore"
}

# --- le librerie vanno in vendor/NOME/{include,lib,bin}: il progetto
#     si compila con il solo clang, anche senza vangab ---
vendor() {
    if [ -n "$SDL" ]; then
        _d=$PDIR/vendor/SDL3
        mkdir -p "$_d/include" "$_d/lib" "$_d/bin"
        cp -R "$SDL3/include/SDL3" "$_d/include/"
        cp "$SDL3/lib/libSDL3.dll.a" "$_d/lib/"
        cp "$SDL3/bin/SDL3.dll" "$_d/bin/"
        cp "$SDL3"/../LICENSE* "$_d/" 2>/dev/null
    fi
    if [ -n "$GFX" ]; then
        _d=$PDIR/vendor/raylib
        mkdir -p "$_d"
        cp -R "$RL/include" "$RL/lib" "$_d/"
        cp "$RL"/LICENSE* "$_d/" 2>/dev/null
    fi
    return 0
}

# --- main vuoti per create ---
scrivi_main_c() {
    _m=$PDIR/src/$MAINF
    if [ -n "$SDL" ]; then
        printf '#include <SDL3/SDL.h>\n#include <SDL3/SDL_main.h>\n\nint main(int argc, char *argv[])\n{\n    (void)argc;\n    (void)argv;\n    return 0;\n}\n' > "$_m"
    elif [ -n "$GFX" ]; then
        printf '#include "raylib.h"\n\nint main(void)\n{\n    return 0;\n}\n' > "$_m"
    elif [ "$MODE" = cpp ]; then
        printf 'int main()\n{\n    return 0;\n}\n' > "$_m"
    else
        printf 'int main(void)\n{\n    return 0;\n}\n' > "$_m"
    fi
}

scrivi_main_java() {
    printf 'public class Main {\n    public static void main(String[] args) {\n    }\n}\n' > "$PDIR/src/main/java/Main.java"
}

# --- dopo persist o create: cosa c'e' nel progetto, poi Esplora risorse
#     (non con "vim": il progetto lo apre Vim) ---
riepilogo() {
    echo
    say "==== Progetto creato: $(dos "$PDIR") ===="
    if [ "$FAMILY" = java ]; then
        echo "  src/main/java/Main.java   il codice"
        echo "  pom.xml                   progetto Maven, Java $JVER"
        echo "  build.sh                  compila con Maven   (vangab build, vangab build run)"
    else
        echo "  src/$MAINF      il codice"
        echo "  src/$UNITY     unity build: include main e gli altri file"
        [ -n "$SDL" ] && echo "  vendor/SDL3/   SDL3: include, lib, bin"
        [ -n "$GFX" ] && echo "  vendor/raylib/ raylib: include, lib"
        echo "  build.sh      compila in build/$PNAME.exe   (vangab build)"
        echo "                release in build/release/     (vangab build release)"
        echo "  .vscode/      Ctrl+Shift+B compila, F5 debug, Ctrl+F5 esegue"
    fi
    [ "$1" = vim ] || gui explorer "$(dos "$PDIR")"
    return 0
}

# --- il file .vangab dice a "canc" che build/ e target/ di questo progetto sono sue ---
marca() {
    echo 'Progetto creato da vangab: "vangab canc" svuota solo build/ e target/' > "$PDIR/.vangab"
}

# --- cartella progetti: VANGAB_PROGETTI se impostata, poi C:/DEV/progetti,
#     altrimenti dentro l'utente ---
projroot() {
    if [ -n "$VANGAB_PROGETTI" ]; then
        ROOT=$(win "$VANGAB_PROGETTI")
        mkdir -p "$ROOT" 2>/dev/null && return 0
    fi
    ROOT=C:/DEV/progetti
    mkdir -p "$ROOT" 2>/dev/null
    if ( : > "$ROOT/.prova" ) 2>/dev/null; then
        rm -f "$ROOT/.prova"
        return 0
    fi
    say "C:\\DEV non e' scrivibile, uso la cartella utente."
    ROOT=$UP/DEV/progetti
    mkdir -p "$ROOT" 2>/dev/null
}

# --- build.sh dei progetti C/C++: le librerie sono in vendor/, serve solo
#     clang nel PATH (ce lo mette vangab build) ---
scrivi_build_c() {
    _inc="-Isrc"
    _lnk="-static"
    _dll=
    if [ -n "$SDL" ]; then
        _inc="$_inc -isystem vendor/SDL3/include"
        _lnk="$_lnk vendor/SDL3/lib/libSDL3.dll.a"
        _dll='cp vendor/SDL3/bin/SDL3.dll $out/'
    fi
    if [ -n "$GFX" ]; then
        _inc="$_inc -isystem vendor/raylib/include"
        _lnk="$_lnk vendor/raylib/lib/libraylib.a -lopengl32 -lgdi32 -lwinmm"
    fi
    {
        echo '#!/bin/sh'
        echo "# build.sh - $PNAME ($LABEL): vangab build, o qualsiasi sh con $CC nel PATH"
        echo "#   sh build.sh           debug:   build/$PNAME.exe + .pdb per il debugger"
        echo "#   sh build.sh release   release: build/release/$PNAME.exe, ottimizzato"
        echo 'set -e'
        echo 'cd "$(dirname "$0")"'
        echo
        echo "assembly=$PNAME"
        echo "compilerFlags=\"$STDFLAG -Wall -Wextra\""
        echo "includeFlags=\"$_inc\""
        echo "linkerFlags=\"$_lnk\""
        echo
        echo 'if [ "$1" = release ]; then'
        echo '    # -O2 ottimizza, -s toglie i simboli: exe piccolo e veloce, niente debug'
        echo '    out=build/release'
        echo '    compilerFlags="$compilerFlags -O2"'
        echo '    defines="-DNDEBUG"'
        echo '    linkerFlags="$linkerFlags -s"'
        echo 'else'
        echo '    # -g -gcodeview + --pdb=: informazioni di debug nel formato di Windows'
        echo '    # (build/*.pdb) per RAD Debugger; -O0: il codice resta come lo scrivi'
        echo '    out=build'
        echo '    compilerFlags="$compilerFlags -g -gcodeview -O0"'
        echo '    defines="-D_DEBUG"'
        echo '    linkerFlags="$linkerFlags -Wl,--pdb="'
        echo 'fi'
        echo
        echo 'mkdir -p $out'
        [ -n "$_dll" ] && echo "$_dll"
        echo
        echo 'set -x'
        echo "$CC src/$UNITY \$compilerFlags -o \$out/\$assembly.exe \$defines \$includeFlags \$linkerFlags"
    } > "$PDIR/build.sh"
}

# --- build.sh dei progetti Java: JDK e Maven di vangab ---
scrivi_build_java() {
    if [ "$JVER" = 8 ]; then _g='jdk8u*'; else _g="jdk-$JVER.*"; fi
    cat > "$PDIR/build.sh" <<EOF
#!/bin/sh
# build.sh - $PNAME (Java $JVER + Maven)   si lancia con: vangab build [run]
set -e
cd "\$(dirname "\$0")"
T=\$(printf '%s' "\$LOCALAPPDATA" | tr '\\\\' /)/vangab
for d in "\$T"/tools/jdk/$_g/*; do [ -f "\$d/bin/javac.exe" ] && export JAVA_HOME="\$d"; done
for d in "\$T"/tools/apache-maven-*; do MVN=\$d/bin/mvn.cmd; done
[ -n "\$JAVA_HOME" ] || { echo "Manca il JDK $JVER: vangab -i jdk $JVER"; exit 1; }
[ -f "\$MVN" ] || { echo "Manca Maven: vangab -i maven"; exit 1; }
# le dipendenze restano dentro vangab; Java usa i certificati di Windows
export MAVEN_ARGS="-Dmaven.repo.local=\$T/m2" MAVEN_OPTS=-Djavax.net.ssl.trustStoreType=Windows-ROOT

"\$MVN" -q compile
echo "OK: target/classes"
if [ "\$1" = run ]; then "\$JAVA_HOME/bin/java" -cp target/classes Main; fi
EOF
}

scrivi_pom() {
    if [ "$JVER" = 8 ]; then
        _rel='    <maven.compiler.source>1.8</maven.compiler.source>
    <maven.compiler.target>1.8</maven.compiler.target>'
    else
        _rel="    <maven.compiler.release>$JVER</maven.compiler.release>"
    fi
    cat > "$PDIR/pom.xml" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <groupId>vangab</groupId>
  <artifactId>$PNAME</artifactId>
  <version>0.1.0</version>
  <properties>
    <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
$_rel
  </properties>
</project>
EOF
}

# --- VS Code: Ctrl+Shift+B = vangab build, F5 = debug, Ctrl+F5 = esegui,
#     task "RAD Debugger" = vangab debug ---
scrivi_vscode() {
    _v=$PDIR/.vscode
    cat > "$_v/tasks.json" <<'EOF'
{
  "version": "2.0.0",
  "tasks": [
    {
      "label": "build",
      "type": "process",
      "command": "cmd.exe",
      "args": ["/c", "${env:LOCALAPPDATA}\\vangab\\vangab.bat", "build"],
      "options": { "cwd": "${workspaceFolder}" },
      "group": { "kind": "build", "isDefault": true },
      "problemMatcher": "$gcc"
    },
    {
      "label": "build release",
      "type": "process",
      "command": "cmd.exe",
      "args": ["/c", "${env:LOCALAPPDATA}\\vangab\\vangab.bat", "build", "release"],
      "options": { "cwd": "${workspaceFolder}" },
      "group": "build",
      "problemMatcher": "$gcc"
    },
    {
      "label": "RAD Debugger",
      "type": "process",
      "command": "cmd.exe",
      "args": ["/c", "${env:LOCALAPPDATA}\\vangab\\vangab.bat", "debug"],
      "options": { "cwd": "${workspaceFolder}" },
      "problemMatcher": "$gcc"
    }
  ]
}
EOF
    cat > "$_v/launch.json" <<EOF
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "$PNAME",
      "type": "cppvsdbg",
      "request": "launch",
      "program": "\${workspaceFolder}/build/$PNAME.exe",
      "cwd": "\${workspaceFolder}",
      "preLaunchTask": "build",
      "console": "integratedTerminal"
    }
  ]
}
EOF
    _inc='"${workspaceFolder}/src/**"'
    [ -n "$GFX" ] && _inc="$_inc, \"\${workspaceFolder}/vendor/raylib/include\""
    [ -n "$SDL" ] && _inc="$_inc, \"\${workspaceFolder}/vendor/SDL3/include\""
    # font: JetBrains Mono se c'e', se no Consolas; IntelliSense con il clang di vangab
    cat > "$_v/settings.json" <<EOF
{
  "editor.fontFamily": "'JetBrains Mono', Consolas, monospace",
  "editor.fontSize": 14,
  "editor.fontLigatures": false,
  "terminal.integrated.fontFamily": "'JetBrains Mono'",

  "C_Cpp.default.compilerPath": "\${env:LOCALAPPDATA}/vangab/tools/$(basename "$DK")/bin/$CC.exe",
  "C_Cpp.default.intelliSenseMode": "windows-clang-x64",
  "C_Cpp.default.includePath": [$_inc],
  "C_Cpp.default.defines": ["_DEBUG"],
  "C_Cpp.default.cStandard": "$CSTD",
  "C_Cpp.default.cppStandard": "c++17"
}
EOF
}

# ==================================================================
#  Progetti: vangab build / vangab debug nella cartella del progetto
# ==================================================================
costruisci() {
    if [ ! -f build.sh ]; then
        echo "Qui non c'e' build.sh: lancia vangab build dalla cartella del progetto."
        return 1
    fi
    # C/C++: clang nel PATH (i progetti Java trovano da soli JDK e Maven)
    if [ ! -f pom.xml ]; then
        needtc || { echo "[ERRORE] clang non disponibile."; return 1; }
    fi
    sh ./build.sh "$@"
}

debug_progetto() {
    costruisci || return 1
    _exe=build/$(basename "$PWD").exe
    [ -f "$_exe" ] || { echo "Non trovo $_exe"; return 1; }
    needdbg
    [ -n "$RDBG" ] || { echo "[ERRORE] Debugger non disponibile."; return 1; }
    say "Apro $(dos "$_exe") in RAD Debugger..."
    gui "$(dos "$RDBG")" "$(dos "$_exe")"
}

# --- -i X [V]: scarica solo un componente, senza aprire lo sketch ---
installa() {
    case "$1" in
        clang)    needtc && say "clang pronto: $(dos "$DK")" ;;
        jdk)      setmode java "$2" && needjdk && say "JDK $JVER pronto: $(dos "$JAVA_HOME")" ;;
        maven)    needmvn && say "Maven pronto: $(dos "$MAVEN_HOME")" ;;
        debugger) needdbg && say "RAD Debugger pronto: $(dos "$RDBG")" ;;
        raylib)   needrl && say "raylib pronta: $(dos "$RL")" ;;
        sdl3)     needsdl && say "SDL3 pronta: $(dos "$SDL3")" ;;
        vim)      needvim && say "Vim pronto: $(dos "$GVIM")" ;;
        font)     needfont && echo "Font JetBrains Mono installato." ;;
        plugin)   needplug && say "Plugin di Vim pronti: $(dos "$VIMPACK")" ;;
        *)
            [ -n "$1" ] && echo "[ERRORE] Componente sconosciuto: \"$1\""
            echo "Uso: vangab -i clang | jdk [8|11|17|21|25] | maven | debugger | raylib | sdl3 | vim | font | plugin"
            return 1 ;;
    esac
}

# ==================================================================
#  canc: cancella tutto quello che vangab ha creato. La cartella dei
#  componenti (con l'sh che sta girando) e vangab.bat li cancella
#  vangab.bat quando questo script ha finito: glielo dice il file .canc
# ==================================================================
canc() {
    echo
    echo "Verranno cancellati DEFINITIVAMENTE (niente Cestino):"
    say "  - $(dos "$WORK")   (sketch, storico, statistiche kata)"
    say "  - $(dos "$VHOME")   (clang, JDK, Maven e le sue dipendenze, debugger, raylib, SDL3, Vim)"
    echo "  - il font JetBrains Mono installato da vangab"
    echo "  - vangab dal PATH dell'utente"
    echo "  - gvim come editor dei sorgenti (doppio clic su .c .h .cpp .hpp)"
    say "  - le impostazioni del debugger in $(dos "$(win "$APPDATA")/raddbg")"
    echo "  - build/ e target/ nei progetti creati con persist (il codice resta)"
    echo "  - lo script vangab.bat"
    echo "Chiudi prima Vim se ha modifiche non salvate che ti servono."
    printf 'Confermi? [s/N] '
    IFS= read -r _r
    case "$_r" in
        s*|S*) ;;
        *) echo "Annullato, non ho cancellato niente."; return 1 ;;
    esac
    cd "$UP" || return 1
    rm -rf "$WORK" "$(win "$APPDATA")/raddbg"
    # solo i progetti marcati, cioe' creati da persist
    for _p in C:/DEV/progetti/* "$UP"/DEV/progetti/*; do pulisci_progetto "$_p"; done
    if [ -n "$VANGAB_PROGETTI" ]; then
        for _p in "$(win "$VANGAB_PROGETTI")"/*; do pulisci_progetto "$_p"; done
    fi
    togli_font
    togli_path
    togli_editor
    # file di lavoro di Java (si ricreano da soli)
    rm -rf "$LA/Temp/hsperfdata_$USERNAME"
    [ -e "$WORK" ] && say "[!] Non sono riuscito a cancellare $(dos "$WORK") del tutto (file aperto?)."
    echo "Pulizia completata."
    : > "$VHOME/.canc"
    return 0
}

# --- toglie JetBrains Mono: i file e le voci nel registro dell'utente ---
togli_font() {
    _k='HKCU\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
    reg query "$_k" 2>/dev/null | tr -d '\r' | grep 'JetBrainsMono' | sed 's/    REG_SZ    .*//; s/^    //' |
        while IFS= read -r _v; do reg delete "$_k" //v "$_v" //f >/dev/null 2>&1; done
    rm -f "$LA"/Microsoft/Windows/Fonts/JetBrainsMono*.ttf 2>/dev/null
    return 0
}

# --- il PATH dell'utente, cosi' com'e' nel registro (le %VARIABILI% non
#     espanse). 1 se il registro non si legge: in quel caso non va toccato ---
leggi_path() {
    reg query "$ENVKEY" >/dev/null 2>&1 || return 1
    UPATH=$(reg query "$ENVKEY" //v Path 2>/dev/null | tr -d '\r' |
        sed -n 's/^ *[Pp][Aa][Tt][Hh]  *REG_[A-Z_]*  *//p')
    # Path c'e' ma non sono riuscito a leggerlo: meglio non toccarlo
    if [ -z "$UPATH" ] && reg query "$ENVKEY" //v Path >/dev/null 2>&1; then return 1; fi
    return 0
}

# --- aggiunge %LOCALAPPDATA%\vangab al PATH dell'utente (una volta sola) ---
metti_path() {
    leggi_path || return 0
    case ";$UPATH;" in *";$VPATH;"*|*";$(dos "$VHOME");"*) return 0 ;; esac
    reg add "$ENVKEY" //v Path //t REG_EXPAND_SZ //d "${UPATH:+$UPATH;}$VPATH" //f >/dev/null || return 0
    # setx avvisa Windows del cambio: i cmd aperti da ora in poi vedono il PATH nuovo
    setx VANGAB_HOME "$(dos "$VHOME")" >/dev/null 2>&1
    echo "vangab ora e' nel PATH: nei cmd che apri da adesso basta scrivere vangab."
}

# --- toglie vangab dal PATH dell'utente (canc) ---
togli_path() {
    if leggi_path; then
        _n= _d=$(dos "$VHOME") _ifs=$IFS
        set -f
        IFS=';'
        for _e in $UPATH; do
            case "$_e" in ''|"$VPATH"|"$_d") continue ;; esac
            _n=${_n:+$_n;}$_e
        done
        IFS=$_ifs
        set +f
        if [ -z "$_n" ]; then
            reg delete "$ENVKEY" //v Path //f >/dev/null 2>&1
        elif [ "$_n" != "$UPATH" ]; then
            reg add "$ENVKEY" //v Path //t REG_EXPAND_SZ //d "$_n" //f >/dev/null
        fi
    fi
    # setx con valore vuoto toglie VANGAB_HOME e avvisa Windows del cambio
    setx VANGAB_HOME "" >/dev/null 2>&1
    reg delete "$ENVKEY" //v VANGAB_HOME //f >/dev/null 2>&1
    return 0
}

# --- doppio clic sui sorgenti: gvim (con vangab) come editor dell'utente ---
CLASSI='HKCU\Software\Classes'
PROGID=vangab.sorgente
ESTENSIONI='.c .h .cpp .hpp'

registra_editor() {
    _cmd='"%LOCALAPPDATA%\vangab\vangab.bat" apri "%1"'
    _ico="$(dos "$GVIM"),0"
    # gia' fatto (e Vim non e' cambiato): niente da fare
    reg query "$CLASSI\\$PROGID\\DefaultIcon" //ve 2>/dev/null | tr -d '\r' | grep -qF "$_ico" && return 0
    reg add "$CLASSI\\$PROGID" //ve //d "Sorgente (vangab)" //f >/dev/null || return 0
    reg add "$CLASSI\\$PROGID\\DefaultIcon" //ve //d "$_ico" //f >/dev/null
    reg add "$CLASSI\\$PROGID\\shell\\open\\command" //ve //t REG_EXPAND_SZ //d "$_cmd" //f >/dev/null
    for _e in $ESTENSIONI; do
        # doppio clic: solo se nessun altro programma ha gia' l'estensione
        # ("(valore non impostato)" e simili: reg lo scrive nella lingua di Windows)
        _att=$(reg query "$CLASSI\\$_e" //ve 2>/dev/null | tr -d '\r' | sed -n 's/^ *([^)]*) *REG_[A-Z_]* *//p')
        case "$_att" in ''|'('*) reg add "$CLASSI\\$_e" //ve //d $PROGID //f >/dev/null ;; esac
        # sempre in "Apri con"
        reg add "$CLASSI\\$_e\\OpenWithProgids" //v $PROGID //t REG_NONE //f >/dev/null
    done
    echo "gvim e' l'editor dei sorgenti C/C++: doppio clic su un .c e si apre qui."
}

togli_editor() {
    reg delete "$CLASSI\\$PROGID" //f >/dev/null 2>&1
    for _e in $ESTENSIONI; do
        reg delete "$CLASSI\\$_e\\OpenWithProgids" //v $PROGID //f >/dev/null 2>&1
        reg query "$CLASSI\\$_e" //ve 2>/dev/null | tr -d '\r' | grep -q " $PROGID\$" &&
            reg delete "$CLASSI\\$_e" //ve //f >/dev/null 2>&1
    done
    return 0
}

# --- vangab apri FILE: il doppio clic su un sorgente. Vim parte nella
#     cartella del progetto (dove sta build.sh, per F5 e l'LSP), se no in
#     quella del file; la finestra di cmd si chiude subito ---
apri_file() {
    [ -n "$1" ] || { echo "Uso: vangab apri file"; return 1; }
    OFFLINE=1
    _file=$(win "$1")
    _dir=$(dirname "$_file")
    _p=$_dir
    while :; do
        [ -f "$_p/build.sh" ] && break
        case "$_p" in */*) _p=${_p%/*} ;; *) _p=; break ;; esac
    done
    cd "${_p:-$_dir}" || return 1
    VANGAB_TERM=
    STACCA=1 apri_vim "$_file"
}

pulisci_progetto() {
    [ -f "$1/.vangab" ] || return 0
    if [ -d "$1/build" ]; then
        rm -rf "$1/build"
        mkdir -p "$1/build"
        say "Svuotata: $(dos "$1")\\build"
    fi
    if [ -d "$1/target" ]; then
        rm -rf "$1/target"
        say "Cancellata: $(dos "$1")\\target"
    fi
    return 0
}

aiuto() {
    cat <<'EOF'

 vangab - il tuo ambiente, su qualsiasi Windows

 Sketch:      vangab [c99 | c89 | cpp | gfx | sdl3]
              vangab java [8 | 11 | 17 | 21 | 25]
              apre lo sketch in Vim (gvim; via SSH vim nel terminale)

 Vim:         vangab vim [file...]   Vim con il tuo setup, nella cartella corrente
              vangab apri file       gvim sul file, nel suo progetto (e' il doppio clic)

 Progetti:    vangab create nome [modalita']   progetto vuoto (modalita' come sopra)
              vangab build    compila con build.sh (nella cartella del progetto)
              vangab build release   versione finale in build\release (C/C++)
              vangab debug    compila e apre RAD Debugger (C/C++)

 Componenti:  vangab -i X     scarica solo X, senza aprire lo sketch
              X = clang | jdk [8 | 11 | 17 | 21 | 25] | maven | debugger | raylib | sdl3 | vim | font | plugin

 Altro:       vangab canc     cancella tutto quello che vangab ha creato
              vangab help     questo elenco

 Dentro Vim (salva da solo prima di compilare):
   F5            compila ed esegui (sketch o progetto); gli errori vanno nella quickfix
   F6            compila in debug e apri RAD Debugger (solo C/C++)
   F7            compila la release ed eseguila (progetti C/C++)
   :Mode X [V]   cambia modalita': c99, c89, cpp, gfx, sdl3, java [versione]
   :Strict       attiva/disattiva -Werror (avvisi = errori)
   :Kata         tempi e record delle tue sessioni
   :Nuovo        lo sketch va nello storico, foglio nuovo e cronometro da capo
   :Storico      apri la cartella con gli sketch dei giorni passati
   :Persist nome trasforma lo sketch in un progetto e lo apre in una scheda nuova
   gt / gT       scheda successiva / precedente (F5 vale per la scheda in cui sei)
   Ctrl+n        albero dei file del progetto
   F12 K F2      definizione, documentazione, rinomina (LSP, C/C++)
   \f  \g        cerca un file per nome / un testo in tutto il progetto
   :Vangab       questo elenco

 Java: la classe si deve chiamare Sketch. Da Java 25 basta scrivere void main() { ... }
EOF
}

# --- apre Vim (gvim, o vim nel terminale) con il setup di vangab ---
apri_vim() {
    needvim || { echo "[ERRORE] Vim non disponibile."; return 1; }
    helper vim/vimrc || return 1
    helper vim/plugin/vangab.vim || return 1
    # i plugin (vimplugin.sh): se mancano Vim parte lo stesso
    needplug
    # clangd per l'LSP sta nel clang di vangab (non serve per lo sketch Java)
    VANGAB_CLANGD=
    if [ "$FAMILY" != java ] && needtc && [ -f "$DK/bin/clangd.exe" ]; then
        VANGAB_CLANGD=$DK/bin/clangd.exe
    fi
    _cfg=$(printf '%s' "$LIB/vim" | sed 's/ /\\ /g')
    _pack=$(printf '%s' "$VIMPACK" | sed 's/ /\\ /g')
    # Vim legge solo il setup di vangab: niente _vimrc o vimfiles del PC.
    # packpath: i plugin di vangab, e $VIMRUNTIME perche' da Vim 9.1 alcuni
    # plugin standard (netrw) sono pacchetti in $VIMRUNTIME/pack/dist/opt
    set -- -u "$LIB/vim/vimrc" -i "$VHOME/viminfo" \
        --cmd "set runtimepath=$_cfg,\$VIMRUNTIME,\$VIMRUNTIME/after,$_cfg/after packpath=$_cfg,${_pack:+$_pack,}\$VIMRUNTIME" "$@"
    export VANGAB_SH VANGAB_SCRIPT="$SCRIPT" VANGAB_TERM VANGAB_CLANGD
    # Vim per Windows usa cmd.exe per :! e system(): niente SHELL dell'sh di Git
    unset SHELL
    [ -n "$VANGAB_HEADLESS" ] && return 0
    if [ -n "$VANGAB_TERM" ]; then
        "$VIMEXE" "$@"
    else
        needfont
        registra_editor
        if [ -n "$STACCA" ]; then
            # doppio clic: gvim va avanti da solo, la finestra di cmd si chiude
            "$GVIM" "$@" &
        else
            "$GVIM" "$@"
        fi
    fi
}

# --- la sessione dello sketch: la legge e la scrive ogni comando che arriva da Vim ---
salva_stato() {
    printf 'MODE=%s\nJVER=%s\nSTRICT=%s\nT0=%s\nFAILS=%s\nKATADONE=%s\n' \
        "$MODE" "$JVER" "$STRICT" "$T0" "$FAILS" "$KATADONE" > "$SESSIONE"
}

carica_stato() {
    MODE=c99 JVER= T0=$(date +%s) FAILS=0 KATADONE=
    [ -f "$SESSIONE" ] && . "$SESSIONE"
    setmode "$MODE" "$JVER" || setmode c99
    needlang && needextra
}

# --- comandi che arrivano da Vim (plugin/vangab.vim) ---
davim() {
    OFFLINE=1
    _c=$1
    shift
    # nella cartella di un progetto F5, F6 e F7 lavorano sul progetto
    if [ -f build.sh ]; then
        case "$_c" in
            _esegui) esegui_progetto; return ;;
            _debug)  debug_progetto; return ;;
            _release) esegui_progetto release; return ;;
            *) echo "Questo comando vale solo per lo sketch (vangab senza argomenti)."; return 1 ;;
        esac
    fi
    mkdir -p "$WORK" && cd "$WORK" || return 1
    carica_stato || return 1
    _e=0
    case "$_c" in
        _esegui)  esegui || _e=1 ;;
        _debug)   debug_sketch || _e=1 ;;
        _release) echo "F7 (release) vale per i progetti: :Persist nome per farne uno."; _e=1 ;;
        _modo)    cambiamodo "$@" || _e=1 ;;
        _strict)
            if [ -n "$STRICT" ]; then
                STRICT=
                echo "strict OFF: gli avvisi sono di nuovo solo avvisi."
            else
                STRICT=1
                echo "strict ON: ogni avviso blocca la compilazione (-Werror)."
            fi ;;
        _kata)    mostrakata ;;
        _storico)
            if [ ! -d "$STORICO" ]; then
                echo "Lo storico e' ancora vuoto."
            elif [ -n "$VANGAB_TERM" ]; then
                say "Storico: $(dos "$STORICO")"
            else
                gui explorer "$(dos "$STORICO")"
            fi ;;
        _nuovo)   newsheet; echo "Foglio nuovo, cronometro da capo."; say "@file $SRC" ;;
        _persist) persist "$@" || _e=1 ;;
        *)        echo "Comando sconosciuto: $_c"; _e=1 ;;
    esac
    flags_sketch
    salva_stato
    return $_e
}

# --- F5 in un progetto: build.sh, poi l'eseguibile (Java: build.sh run);
#     F7: build.sh release, poi build/release/NOME.exe ---
esegui_progetto() {
    if [ -f pom.xml ]; then
        [ -n "$1" ] && { echo "La build release c'e' solo nei progetti C/C++."; return 1; }
        _run='sh build.sh run'
        [ -n "$VANGAB_SH" ] && _run="\"$VANGAB_SH\" build.sh run"
    else
        costruisci $1 || return 1
        _out=build
        [ -n "$1" ] && _out=build/release
        _exe=$_out/$(basename "$PWD").exe
        if [ ! -f "$_exe" ]; then
            echo "Non trovo $_exe"
            [ -n "$1" ] && echo "Il build.sh di questo progetto non ha la release: e' di una versione vecchia di vangab."
            return 1
        fi
        _run=".\\$(printf '%s' "$_exe" | tr / '\\')"
    fi
    if [ -n "$VANGAB_TERM" ]; then
        say "@exec $_run"
        return 0
    fi
    # run.bat nella cartella che git ignora gia': build/ (C) o target/ (Java)
    _rb=build
    [ -f pom.xml ] && _rb=target
    mkdir -p "$_rb"
    printf '@echo off\r\n%s\r\necho.\r\necho ==== programma terminato: codice %%errorlevel%% ====\r\npause\r\n' "$_run" > "$_rb/run.bat"
    say "==== Avvio $_run in una nuova finestra ===="
    # il titolo deve contenere uno spazio: senza, l'sh toglie le virgolette
    # e start lo scambia per il programma da lanciare
    cmd //c start "vangab $(basename "$PWD")" "$_rb\\run.bat"
}

# ==================================================================
#  Avvio
# ==================================================================
case "$1" in
    _*)     davim "$@"; exit ;;
    canc)   canc; exit 0 ;;
    -i)     shift; installa "$@"; exit ;;
    help)   aiuto; exit 0 ;;
    create) shift; crea "$@"; exit ;;
    build)  shift; costruisci "$@"; exit ;;
    debug)  debug_progetto; exit ;;
    vim)    shift; apri_vim "$@"; exit ;;
    apri)   shift; apri_file "$@"; exit ;;
esac

setmode "${1:-c99}" "$2" || exit 1
metti_path
mkdir -p "$WORK" && cd "$WORK" || exit 1

if ! needlang; then
    echo "[ERRORE] Strumenti per $LABEL non disponibili."
    exit 1
fi
needextra || exit 1
newsheet
flags_sketch
salva_stato
if [ "$FAMILY" = java ]; then say "JDK pronto: $(dos "$JAVA_HOME")"; else say "Compilatore pronto: $(dos "$DK")"; fi
say "Cartella di lavoro: $(dos "$WORK")"
echo "Apro $SRC in Vim: F5 compila ed esegue, :Vangab per i comandi."
apri_vim "$SRC"
