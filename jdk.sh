# ==================================================================
#  jdk.sh - vangab: un JDK (Eclipse Temurin)
#
#  Lo carica vangab.sh (". jdk.sh") con JDK_V = 8, 11, 17, 21 o 25.
#  Al ritorno:  JAVA_HOME = cartella del JDK, con bin nel PATH
#               (vuota se qualcosa e' andato storto)
#
#  Solo versioni LTS, fissate e verificate con SHA-256: per aggiornarne
#  una cambia le tre righe del suo caso (release, hash, URL).
# ==================================================================
JDK_REL=
case "$JDK_V" in
    8)  JDK_REL=jdk8u514-b01
        JDK_SHA=c26f8d03fdebd096851fd1affedf1bffea065073931caa898ea4af64d06e8a47
        JDK_URL=https://github.com/adoptium/temurin8-binaries/releases/download/jdk8u514-b01/OpenJDK8U-jdk_x64_windows_hotspot_8u514b01.zip ;;
    11) JDK_REL=jdk-11.0.33.1+1
        JDK_SHA=e4018284a707cbf7b76ac0daaaa8cfad256fb3282a4b0c1d8b2da2e8f3d14fcb
        JDK_URL=https://github.com/adoptium/temurin11-binaries/releases/download/jdk-11.0.33.1%2B1/OpenJDK11U-jdk_x64_windows_hotspot_11.0.33.1_1.zip ;;
    17) JDK_REL=jdk-17.0.21.1+2
        JDK_SHA=eafba0944f777abdc74d5aad16049c9b5a1275b6ce99e2939ba9f7f3e6f08c87
        JDK_URL=https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_windows_hotspot_17.0.21.1_2.zip ;;
    21) JDK_REL=jdk-21.0.13.1+2
        JDK_SHA=bbebea1469996b276683c9299c227b294f85c847039c82633218186a4ad4fbf2
        JDK_URL=https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13.1%2B2/OpenJDK21U-jdk_x64_windows_hotspot_21.0.13.1_2.zip ;;
    25) JDK_REL=jdk-25.0.5.1+2
        JDK_SHA=849d380ab0a64d9098e7d3a2de28beb73841c3b255c8284f019ccd8748c5eb5b
        JDK_URL=https://github.com/adoptium/temurin25-binaries/releases/download/jdk-25.0.5.1%2B2/OpenJDK25U-jdk_x64_windows_hotspot_25.0.5.1_2.zip ;;
esac

# --- JAVA_HOME = la cartella estratta che contiene bin/javac.exe ---
jdk_trova() {
    JAVA_HOME=
    for _d in "$JDK_DIR"/*; do [ -f "$_d/bin/javac.exe" ] && JAVA_HOME=$_d; done
    return 0
}

JAVA_HOME=
if [ -n "$JDK_REL" ]; then
    JDK_DIR=$TOOLS/jdk/$JDK_REL
    jdk_trova
    if [ -z "$JAVA_HOME" ]; then
        echo "Scarico il JDK $JDK_V ($JDK_REL), solo la prima volta su questo PC..."
        echo "(100-200 MB, puo' richiedere qualche minuto)"
        installa_zip "$JDK_URL" SHA256 "$JDK_SHA" "$JDK_DIR" && jdk_trova
    fi
fi
if [ -n "$JAVA_HOME" ]; then
    export JAVA_HOME
    addpath "$JAVA_HOME/bin"
else
    echo "[ERRORE] JDK $JDK_V non disponibile. Rete o antivirus lo bloccano?"
fi
