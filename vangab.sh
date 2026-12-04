#!/bin/sh
# ==================================================================
#  vangab.sh - il tuo ambiente, su qualsiasi Windows
#
#  Lo scarica e lo avvia vangab.bat con l'sh di Git: non serve lanciarlo a mano.
#
#  Uso:  vangab                   sketch in C99 (sketch.c)
#        vangab c89|cpp|gfx|sdl3  sketch in C89, C++17, C99 + raylib, C99 + SDL3
#        vangab java [V]          sketch in Java (Sketch.java), V = 8 11 17 21 25
#        vangab create NOME [M]   progetto vuoto NOME in modalita' M (come sopra)
#        vangab build [...]       clang nel PATH, poi build.sh del progetto qui
#        vangab debug             build.sh, poi apre l'eseguibile in RAD Debugger
#        vangab -i X [V]          scarica solo il componente X
#        vangab canc              cancella tutto quello che vangab ha creato
#        vangab help              elenco comandi
#
#  Dove finiscono le cose:
#    %USERPROFILE%\vangab    sketch, storico, statistiche kata
#    %LOCALAPPDATA%\vangab   componenti (clang, JDK, Maven, debugger, raylib, SDL3)
#
#  Componenti, nello stesso repo (versioni fissate + hash):
#    toolchain.sh (clang), jdk.sh, maven.sh, debugger.sh, raylib.sh, sdl3.sh
#
#  Variabili facoltative:
#    VANGAB_PROGETTI=cartella  dove persist crea i progetti (se no C:\DEV\progetti)
#    VANGAB_HEADLESS=1         non apre finestre ed esegue i programmi nella stessa
#                              console: serve per i test automatici
#    VANGAB_BASEURL=url        da dove scaricare gli script (per provarli in locale)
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
STRICT= DK= JDKV= MVNOK= RL= SDL3= RDBG= JAVA_HOME= MAVEN_HOME=

# ==================================================================
#  Download
# ==================================================================

# --- $1 = script di supporto: aggiorna la copia locale in $LIB;
#     se la rete non c'e' usa quella gia' salvata ---
helper() {
    mkdir -p "$LIB"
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
        echo "==== Errori di compilazione: correggi in Notepad e riprova ===="
        return 1
    fi
    [ -z "$KATADONE" ] && katarecord
    return 0
}

# --- Invio: compila ed esegue in una finestra separata ---
esegui() {
    compila -O2 || return
    if [ -n "$VANGAB_HEADLESS" ]; then
        if [ "$FAMILY" = java ]; then java -cp . Sketch; else ./sketch.exe; fi
        return
    fi
    if [ "$FAMILY" = java ]; then _run="java -cp . Sketch"; else _run='.\sketch.exe'; fi
    say "==== Avvio $_run in una nuova finestra (Ctrl+C la chiude, vangab resta aperto) ===="
    printf '@echo off\r\n%s\r\necho.\r\necho ==== programma terminato: codice %%errorlevel%% ====\r\npause\r\n' "$_run" > run.bat
    cmd //c start "vangab sketch" //wait run.bat
}

debug_sketch() {
    if [ "$FAMILY" = java ]; then
        echo "Il debug per Java non c'e' ancora: per ora usa System.out.println."
        return
    fi
    compila -g -gcodeview -O0 -Wl,--pdb= || return
    needdbg
    [ -n "$RDBG" ] || { echo "[ERRORE] Debugger non disponibile."; return; }
    echo "==== Apro sketch.exe in RAD Debugger: chiudilo per tornare qui ===="
    "$RDBG" sketch.exe
}

# --- apre un programma con finestra; niente se VANGAB_HEADLESS ---
gui() {
    [ -n "$VANGAB_HEADLESS" ] && return 0
    cmd //c start "" "$@"
}

# --- foglio bianco: archivia quello attuale, apre Notepad, parte il cronometro ---
newsheet() {
    [ -f "$SRC" ] && archivia "$SRC"
    : > "$SRC"
    gui notepad "$SRC"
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
        echo "Uso: mode c99 | c89 | cpp | gfx | sdl3 | java [8|11|17|21|25]      (ora: $LABEL)"
        return
    fi
    _om=$MODE _ov=$JVER _os=$SRC _of=$FAMILY
    setmode "$1" "$2" || return
    if ! needlang || ! needextra; then
        echo "Resto in modalita' $_om."
        setmode "$_om" "$_ov"
        return
    fi
    if [ "$_of" != "$FAMILY" ]; then
        # linguaggio diverso: il vecchio foglio va nello storico, se ne apre uno nuovo
        [ -f "$_os" ] && archivia "$_os"
        newsheet
        echo "Modalita': $LABEL. Il foglio $_os e' nello storico: chiudi il suo Notepad."
        return
    fi
    if [ "$_os" != "$SRC" ]; then
        [ -f "$SRC" ] && archivia "$SRC"
        [ -f "$_os" ] && mv -f "$_os" "$SRC"
        [ -f "$SRC" ] || : > "$SRC"
        gui notepad "$SRC"
        echo "Il tuo codice ora e' in $SRC e l'ho aperto in un nuovo Notepad."
        echo "Chiudi il Notepad di $_os SENZA salvare."
    fi
    echo "Modalita': $LABEL"
}

# ==================================================================
#  Progetti: persist (lo sketch diventa un progetto) e create (progetto vuoto)
# ==================================================================
persist() {
    echo
    # persist sposta il file su disco: quello che non e' salvato non c'e'
    if [ ! -s "$SRC" ]; then
        echo "$SRC su disco e' vuoto: salva con Ctrl+S, poi riprova persist."
        return
    fi
    printf 'Nome del progetto (senza spazi, Invio per annullare): '
    IFS= read -r PNAME || return
    PNAME=$(printf '%s' "$PNAME" | tr -d '\r')
    if [ -z "$PNAME" ]; then
        echo "Annullato."
        return
    fi
    nomeprogetto || return
    if [ "$FAMILY" = java ]; then
        progetto_java || return
        # "class Sketch" diventa "class Main"
        sed 's/\bclass[[:space:]]\{1,\}Sketch\b/class Main/' "$SRC" > "$PDIR/src/main/java/Main.java" && rm -f "$SRC"
        rm -f ./*.class
    else
        progetto_c
        mv -f "$SRC" "$PDIR/src/$MAINF"
        rm -f sketch.exe sketch.pdb
    fi
    riepilogo
    echo
    echo "Chiudi il vecchio Notepad SENZA salvare: il codice ora vive nel progetto."
    echo "Ti ho aperto un foglio nuovo, si riparte."
    newsheet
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
    echo "build/" > "$PDIR/.gitignore"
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

# --- dopo persist o create: cosa c'e' nel progetto, poi Esplora risorse e VS Code ---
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
        echo "  .vscode/      Ctrl+Shift+B compila, F5 debug, Ctrl+F5 esegue"
    fi
    gui explorer "$(dos "$PDIR")"
    if [ -z "$VANGAB_HEADLESS" ] && command -v code >/dev/null 2>&1; then gui code "$(dos "$PDIR")"; fi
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
    _lnk="-static -Wl,--pdb="
    _dll=
    if [ -n "$SDL" ]; then
        _inc="$_inc -isystem vendor/SDL3/include"
        _lnk="$_lnk vendor/SDL3/lib/libSDL3.dll.a"
        _dll='cp vendor/SDL3/bin/SDL3.dll build/'
    fi
    if [ -n "$GFX" ]; then
        _inc="$_inc -isystem vendor/raylib/include"
        _lnk="$_lnk vendor/raylib/lib/libraylib.a -lopengl32 -lgdi32 -lwinmm"
    fi
    {
        echo '#!/bin/sh'
        echo "# build.sh - $PNAME ($LABEL): vangab build, o qualsiasi sh con $CC nel PATH"
        echo 'set -e'
        echo 'cd "$(dirname "$0")"'
        echo
        echo "assembly=$PNAME"
        echo "compilerFlags=\"$STDFLAG -g -gcodeview -O0 -Wall -Wextra\""
        echo "includeFlags=\"$_inc\""
        echo "linkerFlags=\"$_lnk\""
        echo 'defines="-D_DEBUG"'
        echo
        echo 'mkdir -p build'
        [ -n "$_dll" ] && echo "$_dll"
        echo
        echo 'set -x'
        echo "$CC src/$UNITY \$compilerFlags -o build/\$assembly.exe \$defines \$includeFlags \$linkerFlags"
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
    cat > "$_v/c_cpp_properties.json" <<EOF
{
  "configurations": [
    {
      "name": "llvm-mingw",
      "compilerPath": "$DK/bin/$CC.exe",
      "intelliSenseMode": "windows-clang-x64",
      "includePath": [$_inc],
      "cStandard": "$CSTD",
      "cppStandard": "c++17"
    }
  ],
  "version": 4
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
        *)
            [ -n "$1" ] && echo "[ERRORE] Componente sconosciuto: \"$1\""
            echo "Uso: vangab -i clang | jdk [8|11|17|21|25] | maven | debugger | raylib | sdl3"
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
    say "  - $(dos "$VHOME")   (clang, JDK, Maven e le sue dipendenze, debugger, raylib, SDL3)"
    say "  - le impostazioni del debugger in $(dos "$(win "$APPDATA")/raddbg")"
    echo "  - build/ e target/ nei progetti creati con persist (il codice resta)"
    echo "  - resti delle versioni precedenti (vangab-sketch, vesna, llvm-mingw, raylib, raddbg)"
    echo "  - lo script vangab.bat"
    echo "Chiudi prima Notepad se ha modifiche non salvate che ti servono."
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
    # file di lavoro di Java (si ricreano da soli)
    rm -rf "$LA/Temp/hsperfdata_$USERNAME"
    # resti delle versioni precedenti (vangab-sketch.bat, vesna.bat, sketch.bat, g.bat)
    taskkill //im vesna.exe //f >/dev/null 2>&1
    reg delete 'HKCU\Software\Microsoft\Windows\CurrentVersion\Run' //v Vesna //f >/dev/null 2>&1
    rm -rf "$LA/vangab-sketch" "$UP/vangab-sketch" "$LA/vesna" "$UP/vesna" \
        "$LA"/llvm-mingw-* "$LA"/raylib-* "$LA/raddbg" "$LA/Temp/llvm-mingw-x"
    rm -f "$LA"/Temp/vangab-*.zip "$LA"/Temp/vesna-*.zip "$LA"/Temp/llvm-mingw.zip \
        "$LA"/Temp/raddbg.zip "$LA"/Temp/raylib.zip
    [ -e "$WORK" ] && say "[!] Non sono riuscito a cancellare $(dos "$WORK") del tutto (file aperto?)."
    echo "Pulizia completata."
    : > "$VHOME/.canc"
    return 0
}

pulisci_progetto() {
    [ -f "$1/.vangab" ] || [ -f "$1/.vangab-sketch" ] || [ -f "$1/.vesna" ] || return 0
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

# --- sposta i dati delle versioni precedenti (vangab-sketch, vesna, gabcode) in $WORK ---
migra() {
    [ -d "$WORK" ] && return 0
    for _o in "$UP/vangab-sketch" "$UP/vesna" "$UP/gabcode"; do
        [ -d "$_o" ] || continue
        if mv "$_o" "$WORK" 2>/dev/null; then
            say "Ho spostato i tuoi sketch, lo storico e i kata da $(dos "$_o") a $(dos "$WORK")."
        else
            say "[!] Non sono riuscito a spostare $(dos "$_o"): lo lascio dov'e'."
        fi
        return 0
    done
}

aiuto() {
    cat <<'EOF'

 vangab - il tuo ambiente, su qualsiasi Windows

 Avvio:       vangab [c99 | c89 | cpp | gfx | sdl3]
              vangab java [8 | 11 | 17 | 21 | 25]
              vangab canc     vangab help

 Progetti:    vangab create nome [modalita']   progetto vuoto (modalita' come sopra)
              vangab build    compila con build.sh (nella cartella del progetto)
              vangab debug    compila e apre RAD Debugger (C/C++)

 Componenti:  vangab -i X     scarica solo X, senza aprire lo sketch
              X = clang | jdk [8 | 11 | 17 | 21 | 25] | maven | debugger | raylib | sdl3

 Al prompt >:
   [Invio]       compila ed esegui (in una finestra separata)
   debug         compila in debug e apri RAD Debugger (solo C/C++)
   apri          riapri Notepad sul file dello sketch
   mode X [V]    cambia modalita': c99, c89, cpp, gfx, sdl3, java [versione]
   strict        attiva/disattiva -Werror (avvisi = errori)
   kata          tempi e record delle tue sessioni
   storico       apri la cartella con gli sketch dei giorni passati
   persist       trasforma lo sketch in un progetto (poi foglio nuovo)
   canc          cancella tutto quello che vangab ha creato
   esci          chiudi lo script

 Java: la classe si deve chiamare Sketch. Da Java 25 basta scrivere void main() { ... }
EOF
}

# --- il prompt > ---
ciclo() {
    while :; do
        _st=
        [ -n "$STRICT" ] && _st=" strict"
        printf '\n---- [%s%s] Salva con Ctrl+S, poi Invio = compila ed esegui   (help = comandi) ----\n> ' "$LABEL" "$_st"
        IFS= read -r _riga || return 0
        _riga=$(printf '%s' "$_riga" | tr -d '\r' | sed 's/^\xEF\xBB\xBF//')
        set -f
        set -- $_riga
        set +f
        case "$1" in
            "")      esegui ;;
            help)    aiuto ;;
            apri)    [ -f "$SRC" ] || : > "$SRC"; gui notepad "$SRC" ;;
            debug)   debug_sketch ;;
            mode)    cambiamodo "$2" "$3" ;;
            strict)
                if [ -n "$STRICT" ]; then
                    STRICT=
                    echo "strict OFF: gli avvisi sono di nuovo solo avvisi."
                else
                    STRICT=1
                    echo "strict ON: ogni avviso blocca la compilazione (-Werror)."
                fi ;;
            kata)    mostrakata ;;
            storico)
                if [ -d "$STORICO" ]; then gui explorer "$(dos "$STORICO")"; else echo "Lo storico e' ancora vuoto."; fi ;;
            persist) persist ;;
            canc)    canc && exit 0 ;;
            esci)    return 0 ;;
            *)       echo "Comando sconosciuto: $1   (scrivi help)" ;;
        esac
    done
}

# ==================================================================
#  Avvio
# ==================================================================
case "$1" in
    canc)  canc; exit 0 ;;
    -i)    shift; installa "$@"; exit ;;
    help)  aiuto; exit 0 ;;
    create) shift; crea "$@"; exit ;;
    build) shift; costruisci "$@"; exit ;;
    debug) debug_progetto; exit ;;
esac

setmode "${1:-c99}" "$2" || exit 1
migra
mkdir -p "$WORK" && cd "$WORK" || exit 1

# foglio bianco subito: scrivi mentre si scarica il resto
newsheet

if ! needlang; then
    echo "[ERRORE] Strumenti per $LABEL non disponibili."
    exit 1
fi
needextra || exit 1
if [ "$FAMILY" = java ]; then say "JDK pronto: $(dos "$JAVA_HOME")"; else say "Compilatore pronto: $(dos "$DK")"; fi
say "Cartella di lavoro: $(dos "$WORK")"
echo "Scrivi help per l'elenco dei comandi."
ciclo
