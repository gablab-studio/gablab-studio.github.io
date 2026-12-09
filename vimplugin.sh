# ==================================================================
#  vimplugin.sh - vangab: i plugin di Vim
#
#  Lo carica vangab.sh (". vimplugin.sh") prima di aprire Vim.
#  Al ritorno:  VIMPACK = cartella dei plugin (vangab la mette in 'packpath')
#
#  Ogni plugin e' uno zip di GitHub di una versione (tag) precisa,
#  verificato con SHA-256. Vim carica da solo tutto quello che sta in
#  $VIMPACK/pack/vangab/start/, senza gestori di plugin.
#
#  Aggiungere o aggiornare un plugin: una riga in fondo, con
#    plugin NOME VERSIONE UTENTE/REPO SHA256
#  (NOME = nome del repo; l'hash si ottiene scaricando lo zip del tag
#  e lanciando: certutil -hashfile file.zip SHA256)
# ==================================================================
VIMPACK=$TOOLS/vimpack
_vp=$VIMPACK/pack/vangab/start

# --- plugin NOME VERSIONE UTENTE/REPO SHA256 ---
plugin() {
    [ -d "$_vp/$1-$2" ] && return 0
    echo "Scarico il plugin di Vim $1 $2, solo la prima volta su questo PC..."
    # le altre versioni dello stesso plugin non servono piu'
    rm -rf "$_vp/$1"-*
    installa_zip "https://github.com/$3/archive/refs/tags/$2.zip" SHA256 "$4" "$_vp" ||
        echo "[!] Plugin $1 non disponibile: Vim parte senza."
}

# albero dei file a sinistra, come in VS Code
plugin nerdtree 7.1.3 preservim/nerdtree 50efbe01a9cff44e0cdbe7d257f1094f424914451b6fd215c5803266aad0f199
