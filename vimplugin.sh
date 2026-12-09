# ==================================================================
#  vimplugin.sh - vangab: i plugin di Vim
#
#  Lo carica vangab.sh (". vimplugin.sh") prima di aprire Vim.
#  Al ritorno:  VIMPACK = cartella dei plugin (vangab la mette in 'packpath')
#
#  Ogni plugin e' lo zip di GitHub di una versione precisa (un tag, o un
#  commit se il plugin non ha tag), verificato con SHA-256. Vim carica da
#  solo tutto quello che sta in $VIMPACK/pack/vangab/start/, senza gestori
#  di plugin.
#
#  Aggiungere o aggiornare un plugin: una riga in fondo, con
#    plugin NOME VERSIONE UTENTE/REPO SHA256
#  (NOME = nome del repo, VERSIONE = tag o commit intero; l'hash si ottiene
#  scaricando https://github.com/UTENTE/REPO/archive/VERSIONE.zip e
#  lanciando: certutil -hashfile file.zip SHA256)
# ==================================================================
VIMPACK=$TOOLS/vimpack
_vp=$VIMPACK/pack/vangab/start

# --- plugin NOME VERSIONE UTENTE/REPO SHA256 ---
plugin() {
    [ -d "$_vp/$1-$2" ] && return 0
    echo "Scarico il plugin di Vim $1 $2, solo la prima volta su questo PC..."
    # le altre versioni dello stesso plugin non servono piu'
    rm -rf "$_vp/$1"-*
    # lo zip contiene la cartella NOME-VERSIONE
    installa_zip "https://github.com/$3/archive/$2.zip" SHA256 "$4" "$_vp" ||
        echo "[!] Plugin $1 non disponibile: Vim parte senza."
}

# albero dei file a sinistra, come in VS Code
plugin nerdtree 7.1.3 preservim/nerdtree 50efbe01a9cff44e0cdbe7d257f1094f424914451b6fd215c5803266aad0f199
# LSP: Vim parla con clangd (definizioni, completamento, errori mentre
# scrivi, colori in base al significato). Non ha tag: commit dell'8/12/2026
plugin lsp c6bf81c9e28c47fd8b16a358376db447ed4577ae yegappan/lsp 606469fdbb6dee4e8469a19a3a3b9cd7ddd39f9658814c2e153dca72903a5a1f
