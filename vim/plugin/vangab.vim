vim9script noclear
# ==================================================================
#  vangab.vim - vangab dentro Vim
#
#  Lo scarica e lo carica vangab (vangab, vangab vim): non serve toccarlo,
#  il TUO setup va in vimrc.
#
#  F5 compila ed esegue, F6 apre RAD Debugger, F7 compila ed esegue la release
#  (progetti C/C++), :Vangab elenca i comandi.
#  Ogni comando salva i file e richiama vangab.sh con l'sh di Git
#  (VANGAB_SH e VANGAB_SCRIPT li imposta vangab prima di aprire Vim).
#  vangab.sh risponde con testo normale piu' due righe speciali:
#    @file F   apri il file F (lo sketch e' cambiato: :Mode, :Persist, :Nuovo)
#    @exec C   esegui C con :! (solo nel terminale, dove non ci sono finestre)
#    @progetto F  apri F in una scheda nuova, con la cartella del progetto
#                 (quella di build.sh) come cartella di lavoro della scheda:
#                 li' F5 compila ed esegue il progetto (:Persist)
#  Se la compilazione fallisce, gli errori vanno nella quickfix:
#  Invio su una riga ti porta all'errore, :cnext e :cprev scorrono.
# ==================================================================

if exists('g:loaded_vangab') || empty($VANGAB_SH) || empty($VANGAB_SCRIPT)
    finish
endif
g:loaded_vangab = 1

# errori di clang (file:riga:colonna: error: testo) e javac (file:riga: error: testo);
# le altre righe si scartano
const ERRORI = '%f:%l:%c: %t%*[^:]: %m,%f:%l: %t%*[^:]: %m,%-G%.%#'

# --- richiama vangab.sh e divide la risposta ---
def Vangab(args: string): dict<any>
    var cmd = shellescape($VANGAB_SH) .. ' ' .. shellescape($VANGAB_SCRIPT) .. ' ' .. args
    var righe = systemlist(cmd)
    var r: dict<any> = {testo: [], file: '', exec: '', progetto: '', esito: v:shell_error}
    for riga in righe
        var t = substitute(riga, '\r$', '', '')
        if t =~# '^@file '
            r.file = t[6 :]
        elseif t =~# '^@exec '
            r.exec = t[6 :]
        elseif t =~# '^@progetto '
            r.progetto = t[10 :]
        else
            add(r.testo, t)
        endif
    endfor
    return r
enddef

# --- errori nella quickfix; true se ce n'e' almeno uno riconosciuto ---
def Quickfix(testo: list<any>): bool
    var efm = &errorformat
    &errorformat = ERRORI
    cgetexpr testo
    &errorformat = efm
    if empty(getqflist()->filter((_, e) => e.valid != 0))
        return false
    endif
    botright cwindow
    wincmd p
    silent! cfirst
    return true
enddef

# --- apre il file indicato da vangab.sh; se il vecchio sketch e' stato
#     spostato (cambio di modalita') ne chiude il buffer ---
def Apri(file: string)
    if file == ''
        return
    endif
    var vecchio = expand('%:p')
    execute 'edit! ' .. fnameescape(file)
    if vecchio != '' && vecchio !=? expand('%:p') && !filereadable(vecchio) && bufexists(vecchio)
        execute 'bwipeout! ' .. fnameescape(vecchio)
    endif
enddef

# --- apre un file del progetto in una scheda nuova; :tcd fa della cartella
#     del progetto (dove sta build.sh) la cartella di lavoro di quella scheda ---
def ApriProgetto(file: string)
    if file == ''
        return
    endif
    execute 'tabnew ' .. fnameescape(file)
    # cerca build.sh salendo dalla cartella del file (spazi e virgole
    # vanno protetti: findfile li tratta come separatori)
    var build = findfile('build.sh', escape(fnamemodify(file, ':p:h'), ' ,') .. ';')
    execute 'tcd ' .. fnameescape(fnamemodify(build != '' ? build : file, ':p:h'))
enddef

# --- tutti i comandi passano di qui; globale perche' la usano mappature e comandi ---
def g:VangabComando(args: string)
    silent! wall
    var r = Vangab(args)
    if r.esito != 0 && Quickfix(r.testo)
        return
    endif
    if r.esito == 0
        cclose
    endif
    Apri(r.file)
    ApriProgetto(r.progetto)
    var testo = filter(copy(r.testo), (_, v) => v !~ '^\s*$')
    if !empty(testo)
        echo join(testo, "\n")
    endif
    if r.exec != ''
        execute '!' .. r.exec
    endif
enddef

# --- l'indice dell'aiuto dei plugin di vangab (:help NERDTree...) ---
def AiutoPlugin()
    for d in globpath(&packpath, 'pack/vangab/start/*/doc', 0, 1)
        if !filereadable(d .. '/tags')
            execute 'silent! helptags ' .. fnameescape(d)
        endif
    endfor
enddef
autocmd VimEnter * ++once AiutoPlugin()

nnoremap <F5> <Cmd>call g:VangabComando('_esegui')<CR>
inoremap <F5> <Esc><Cmd>call g:VangabComando('_esegui')<CR>
nnoremap <F6> <Cmd>call g:VangabComando('_debug')<CR>
inoremap <F6> <Esc><Cmd>call g:VangabComando('_debug')<CR>
nnoremap <F7> <Cmd>call g:VangabComando('_release')<CR>
inoremap <F7> <Esc><Cmd>call g:VangabComando('_release')<CR>

command! -nargs=+ Mode call g:VangabComando('_modo ' .. <q-args>)
command! -nargs=1 Persist call g:VangabComando('_persist ' .. <q-args>)
command! Strict call g:VangabComando('_strict')
command! Kata call g:VangabComando('_kata')
command! Nuovo call g:VangabComando('_nuovo')
command! Storico call g:VangabComando('_storico')
command! Vangab call g:VangabComando('help')
