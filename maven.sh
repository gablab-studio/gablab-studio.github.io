# ==================================================================
#  maven.sh - vangab: Apache Maven
#
#  Lo carica vangab.sh (". maven.sh").
#  Al ritorno:  MAVEN_HOME = cartella di Maven, con bin nel PATH
#               (vuota se qualcosa e' andato storto)
#               MAVEN_ARGS / MAVEN_OPTS impostati per vangab (vedi sotto)
#
#  Versione fissata e verificata con SHA-512: per aggiornarla cambia
#  MVN_VER e MVN_SHA (l'hash e' nel file .sha512 accanto allo zip).
# ==================================================================
MVN_VER=3.10.2
MVN_SHA=a24007fbf26eb885de8ba07c54fa05bb12e97082d16bfcd37283708b9db60232768435a0165ef0ed7c1309af843c11bf797f9959b9ca0a7343b055a165d8761c

MAVEN_HOME=$TOOLS/apache-maven-$MVN_VER
if [ ! -f "$MAVEN_HOME/bin/mvn.cmd" ]; then
    echo "Scarico Maven $MVN_VER, solo la prima volta su questo PC..."
    installa_zip "https://archive.apache.org/dist/maven/maven-3/$MVN_VER/binaries/apache-maven-$MVN_VER-bin.zip" SHA512 "$MVN_SHA" "$TOOLS"
fi
if [ -f "$MAVEN_HOME/bin/mvn.cmd" ]; then
    addpath "$MAVEN_HOME/bin"
    # le dipendenze scaricate restano dentro vangab (non in %USERPROFILE%\.m2),
    # cosi' "vangab canc" le cancella insieme a tutto il resto
    export MAVEN_ARGS="-Dmaven.repo.local=$VHOME/m2"
    # Java usa i certificati di Windows: funziona anche con antivirus o proxy
    # aziendali che analizzano le connessioni HTTPS
    export MAVEN_OPTS=-Djavax.net.ssl.trustStoreType=Windows-ROOT
else
    echo "[ERRORE] Maven non disponibile. Rete o antivirus lo bloccano?"
    MAVEN_HOME=
fi
