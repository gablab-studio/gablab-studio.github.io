# vangab

Il mio ambiente, su qualsiasi Windows: basta internet.

```bat
curl -LO https://gablab-studio.github.io/vangab.bat && vangab
```

In PowerShell: `curl.exe -LO https://gablab-studio.github.io/vangab.bat; .\vangab`

Niente permessi di amministratore e niente installazioni di sistema. I componenti
si scaricano solo quando servono, in versioni fissate e controllate con un hash.

`vangab.bat` è l'unico file per cmd: trova l'sh di Git (se Git non c'è scarica
[MinGit](https://github.com/git-for-windows/git), versione fissata) e lancia
`vangab.sh`, che fa tutto il resto. Anche i progetti usano `build.sh`.

## Comandi

| Comando | Cosa fa |
|---|---|
| `vangab` | sketch in C99: foglio bianco, Invio compila ed esegue |
| `vangab c89` / `cpp` / `gfx` / `sdl3` | sketch in C89, C++17, C99 con raylib o C99 con SDL3 |
| `vangab java [8\|11\|17\|21\|25]` | sketch in Java (predefinita 25) |
| `vangab create nome [modalità]` | progetto vuoto, senza sketch (modalità come sopra, predefinita c99) |
| `vangab build [...]` | nella cartella di un progetto: mette clang nel PATH e lancia `build.sh` |
| `vangab debug` | nella cartella di un progetto C/C++: compila e apre RAD Debugger |
| `vangab -i X [V]` | scarica solo il componente X: `clang`, `jdk [V]`, `maven`, `debugger`, `raylib`, `sdl3` |
| `vangab help` | tutti i comandi |
| `vangab canc` | cancella tutto quello che vangab ha creato, script compreso |

Al prompt `>`:

| Comando | Cosa fa |
|---|---|
| Invio | compila ed esegue |
| `debug` | compila in debug e apre RAD Debugger (solo C/C++) |
| `mode X [V]` | cambia modalità: `c99`, `c89`, `cpp`, `gfx`, `sdl3`, `java 17`... |
| `strict` | avvisi = errori |
| `kata` | tempi e record delle sessioni |
| `storico` | sketch dei giorni passati |
| `persist` | trasforma lo sketch (salvato) in un progetto, poi foglio nuovo |
| `apri` / `esci` | riapre Notepad / chiude lo script |

## Progetti

`persist` trasforma lo sketch in un progetto, `vangab create` ne crea uno vuoto.
Il progetto va in `C:\DEV\progetti\<nome>`:

- **C/C++:** `src\main.c` (o `.cpp`), `src\unity.c` per la unity build,
  `build.sh` che compila in `build\<nome>.exe`, le librerie in
  `vendor\<libreria>\{include,lib,bin}` (SDL3 con `sdl3`, raylib con `gfx`), e `.vscode\`:
  Ctrl+Maiusc+B compila (`vangab build`), F5 debug con VS Code, Ctrl+F5 esegue,
  il task "RAD Debugger" lancia `vangab debug`.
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
| `%LOCALAPPDATA%\vangab\tools` | clang, JDK, Maven, RAD Debugger, raylib, SDL3 (e MinGit se Git non c'è) |
| `%LOCALAPPDATA%\vangab\m2` | dipendenze scaricate da Maven |
| `%LOCALAPPDATA%\vangab\lib` | copie locali degli script |
| `C:\DEV\progetti` | progetti creati con `persist` (marcati dal file `.vangab`) |

`vangab canc` cancella le prime quattro e svuota solo `build\` e `target\`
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

Per aggiornare un componente cambia versione e hash in cima al suo script
(l'hash è nella pagina della release). vangab scarica la nuova versione
alla prima esecuzione.

Maven usa i certificati di Windows (`trustStoreType=Windows-ROOT`), così
funziona anche con antivirus o proxy aziendali che analizzano HTTPS.

## Variabili facoltative

| Variabile | Effetto |
|---|---|
| `VANGAB_PROGETTI` | cartella dove `persist` crea i progetti |
| `VANGAB_HEADLESS=1` | nessuna finestra, programmi nella stessa console (test automatici) |
| `VANGAB_BASEURL` | da dove scaricare gli script, per provarli in locale (es. `file:///c:/DEV/gablab-studio.github.io`) |
