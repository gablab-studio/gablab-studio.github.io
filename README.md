# vangab

Il mio ambiente, su qualsiasi Windows: basta internet.

```bat
curl -LO https://gablab-studio.github.io/vangab.bat && vangab
```

In PowerShell: `curl.exe -LO https://gablab-studio.github.io/vangab.bat; .\vangab`

Dopo il primo avvio `vangab` è nel PATH del tuo utente: nei cmd aperti da
quel momento funziona da qualsiasi cartella.

Diventa anche l'editor dei sorgenti: doppio clic su un `.c`, `.h`, `.cpp` o
`.hpp` e si apre gvim con il tuo setup, nella cartella del progetto. Solo per
le estensioni che nessun altro programma aveva già preso; vangab compare
comunque in "Apri con".

Niente permessi di amministratore e niente installazioni di sistema. I componenti
si scaricano solo quando servono, in versioni fissate e controllate con un hash.

`vangab.bat` è l'unico file per cmd: trova l'sh di Git (se Git non c'è scarica
[MinGit](https://github.com/git-for-windows/git), versione fissata) e lancia
`vangab.sh`, che fa tutto il resto. Anche i progetti usano `build.sh`.

L'editor è **Vim**: gvim nella sua finestra, oppure vim nel terminale quando
sei collegato via SSH. Il setup di Vim viaggia nel repo (`vim/`), così è
uguale su ogni PC.

## Comandi

| Comando | Cosa fa |
|---|---|
| `vangab` | sketch in C99: foglio bianco in Vim, F5 compila ed esegue |
| `vangab c89` / `cpp` / `gfx` / `sdl3` | sketch in C89, C++17, C99 con raylib o C99 con SDL3 |
| `vangab java [8\|11\|17\|21\|25]` | sketch in Java (predefinita 25) |
| `vangab vim [file...]` | Vim con il tuo setup, nella cartella corrente (in un progetto F5 compila ed esegue) |
| `vangab apri file` | apre il file in gvim, nella cartella del suo progetto: è il comando del doppio clic sui sorgenti |
| `vangab create nome [modalità]` | progetto vuoto, senza sketch (modalità come sopra, predefinita c99) |
| `vangab build [...]` | nella cartella di un progetto: mette clang nel PATH e lancia `build.sh` |
| `vangab build release` | nella cartella di un progetto C/C++: versione finale ottimizzata (`-O2`, senza debug) in `build\release\` |
| `vangab debug` | nella cartella di un progetto C/C++: compila e apre RAD Debugger |
| `vangab -i X [V]` | scarica solo il componente X: `clang`, `jdk [V]`, `maven`, `debugger`, `raylib`, `sdl3`, `vim`, `font`, `plugin` |
| `vangab help` | tutti i comandi |
| `vangab canc` | cancella tutto quello che vangab ha creato, script compreso |

Dentro Vim (prima di compilare salva da solo):

| Tasto o comando | Cosa fa |
|---|---|
| F5 | compila ed esegue (lo sketch, o il progetto della cartella); gli errori vanno nella quickfix |
| F6 | compila in debug e apre RAD Debugger (solo C/C++) |
| F7 | in un progetto C/C++: compila la release (`build.sh release`) e la esegue |
| `:Mode X [V]` | cambia modalità: `c99`, `c89`, `cpp`, `gfx`, `sdl3`, `java 17`... |
| `:Strict` | avvisi = errori |
| `:Kata` | tempi e record delle sessioni |
| `:Nuovo` | lo sketch va nello storico: foglio nuovo, cronometro da capo |
| `:Storico` | sketch dei giorni passati |
| `:Persist nome` | trasforma lo sketch in un progetto e lo apre in una scheda nuova (lì F5 compila il progetto); nella scheda dello sketch, foglio nuovo |
| `:Vangab` | tutti i comandi |

Nella quickfix Invio porta all'errore, `:cnext` e `:cprev` scorrono gli errori.
Schede: `gt` va alla successiva, `gT` alla precedente; ogni scheda ha la sua
cartella di lavoro (lo sketch o il progetto), e F5 vale per quella.
Il programma parte in una finestra separata (via SSH: dentro Vim, con `:!`).

## Vim

- `vim/vimrc` è il tuo setup: si costruisce un passo alla volta.
- `vim/plugin/vangab.vim` collega Vim a vangab (F5, F6, i comandi): non serve toccarlo.
- Vim legge solo questi file: non usa né modifica `_vimrc` e `vimfiles` del PC.
- **gvim o vim:** gvim di default; vim nel terminale se sei collegato via SSH
  (o con `VANGAB_TERM=1`). Il font di gvim è JetBrains Mono, che vangab installa
  solo per il tuo utente.
- **Plugin:** li elenca `vimplugin.sh` (versione fissata + hash) e vangab li
  scarica da solo; Vim li carica senza gestori di plugin.

**Albero dei file (NERDTree):** Ctrl+n lo apre e lo chiude sulla cartella della
scheda (il progetto). Nell'albero: Invio apre il file accanto, `t` in una
scheda nuova, `s`/`i` dividendo la finestra, `m` menu per creare, rinominare e
cancellare file, `?` tutti i tasti. Ctrl+w poi w passa dall'albero al codice.

**LSP (plugin lsp + clangd):** Vim capisce il codice C/C++ come VS Code. clangd
è già nel clang di vangab; come compilare glielo dice `compile_flags.txt`, che
vangab scrive accanto allo sketch e in ogni progetto C/C++ (gli stessi flag di
F5 e di `build.sh`).

| Tasto | Cosa fa |
|---|---|
| F12 | vai alla definizione (Ctrl+o torna indietro) |
| Maiusc+F12 | dove viene usato |
| K | documentazione di quello che sta sotto il cursore |
| F2 | rinomina ovunque |
| `]d` / `[d` | errore successivo / precedente |

Mentre scrivi: suggerimenti di completamento, errori sottolineati con il
messaggio in fondo alla riga, colori in base al significato (funzioni,
variabili, parametri, macro). `:LspShowAllServers` mostra lo stato di clangd.

**Cercare nel progetto (come IntelliJ, senza plugin):** `\f` (cioè `:find `)
cerca un file per nome, fuzzy (`plup` trova `player_update.c`); `\g` (cioè
`:Grep `) cerca un testo in tutti i file, con i risultati mentre scrivi. Invio
apre. Si saltano `build/`, `.cache/`, `.git/` e `target/`. Sono ricette della
documentazione di Vim (`:help fuzzy-file-picker`); `:Grep` usa il grep di Git.

## Progetti

`persist` trasforma lo sketch in un progetto, `vangab create` ne crea uno vuoto.
Il progetto va in `C:\DEV\progetti\<nome>`:

- **C/C++:** `src\main.c` (o `.cpp`), `src\unity.c` per la unity build,
  `build.sh` che compila in `build\<nome>.exe` (debug, con il `.pdb` per il debugger)
  o con `release` in `build\release\<nome>.exe` (ottimizzato, senza debug), le librerie in
  `vendor\<libreria>\{include,lib,bin}` (SDL3 con `sdl3`, raylib con `gfx`), e `.vscode\`:
  Ctrl+Maiusc+B compila (`vangab build`), F5 debug con VS Code, Ctrl+F5 esegue,
  il task "build release" lancia `vangab build release`, il task "RAD Debugger" lancia `vangab debug`.
- **Java:** progetto Maven con `src\main\java\Main.java` (la classe `Sketch`
  diventa `Main`); `vangab build` compila, `vangab build run` compila ed esegue.

Il `build.sh` dei progetti C/C++ è una riga di `clang`: le librerie sono in
`vendor\`, quindi il progetto si compila anche senza vangab, con qualsiasi sh
che abbia clang nel PATH. Il `build.sh` dei progetti Java trova JDK e Maven
dentro vangab; se ne manca uno dice quale `vangab -i` lanciare.

**Java:** nello sketch la classe si chiama `Sketch`; da Java 25 basta `void main() { ... }`.

## Dove finiscono le cose

| Cartella | Contenuto |
|---|---|
| `%USERPROFILE%\vangab` | sketch, storico, statistiche kata |
| `%LOCALAPPDATA%\vangab\tools` | clang, JDK, Maven, RAD Debugger, raylib, SDL3, Vim e i suoi plugin (e MinGit se Git non c'è) |
| `%LOCALAPPDATA%\vangab\m2` | dipendenze scaricate da Maven |
| `%LOCALAPPDATA%\vangab\lib` | copie locali degli script e del setup di Vim |
| `C:\DEV\progetti` | progetti creati con `persist` (marcati dal file `.vangab`) |

`vangab canc` cancella le prime quattro e il font JetBrains Mono, toglie vangab dal PATH e dal doppio clic sui sorgenti, e svuota solo `build\` e `target\`
dei progetti marcati: il codice resta, gli altri progetti non li tocca.

## Componenti

| Script | Componente | Versione | Hash |
|---|---|---|---|
| `vangab.bat` | [MinGit](https://github.com/git-for-windows/git) (solo se Git non c'è) | 2.56.1.2 | SHA-256 |
| `toolchain.sh` | [llvm-mingw](https://github.com/mstorsjo/llvm-mingw) (clang/clang++) | 20261117 | SHA-256 |
| `jdk.sh` | [Eclipse Temurin](https://adoptium.net) | 8, 11, 17, 21, 25 | SHA-256 |
| `maven.sh` | [Apache Maven](https://maven.apache.org) | 3.10.2 | SHA-512 |
| `debugger.sh` | [RAD Debugger](https://github.com/EpicGamesExt/raddebugger) | v0.9.29-alpha | SHA-256 |
| `raylib.sh` | [raylib](https://github.com/raysan5/raylib) | 6.2 | SHA-256 |
| `sdl3.sh` | [SDL3](https://github.com/libsdl-org/SDL) (devel mingw) | 3.4.22 | SHA-256 |
| `vim.sh` | [Vim](https://github.com/vim/vim-win32-installer) (gvim e vim, firmati) | 9.2.1479 | SHA-256 |
| `font.sh` | [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) | 2.304 | SHA-256 |
| `vimplugin.sh` | plugin di Vim: [NERDTree](https://github.com/preservim/nerdtree), [lsp](https://github.com/yegappan/lsp) | 7.1.3, commit c6bf81c | SHA-256 |

Per aggiornare un componente cambia versione e hash in cima al suo script
(l'hash è nella pagina della release). vangab scarica la nuova versione
alla prima esecuzione.

Maven usa i certificati di Windows (`trustStoreType=Windows-ROOT`), così
funziona anche con antivirus o proxy aziendali che analizzano HTTPS.

## Variabili facoltative

| Variabile | Effetto |
|---|---|
| `VANGAB_PROGETTI` | cartella dove `persist` crea i progetti |
| `VANGAB_TERM=1` | Vim nel terminale anche senza SSH |
| `VANGAB_HEADLESS=1` | nessuna finestra, programmi nella stessa console (test automatici) |
| `VANGAB_BASEURL` | da dove scaricare gli script, per provarli in locale (es. `file:///c:/DEV/gablab-studio.github.io`) |
