#!/bin/sh
set -e
cd "$(dirname "$0")"

assembly=vg_notepad
compilerFlags="-std=c99 -pedantic-errors -g -gcodeview -Wall -Wextra -Werror"
includeFlags="-Isrc -isystem vendor/SDL3/include"
linkerFlags="vendor/SDL3/lib/libSDL3.dll.a -Wl,--pdb="
defines="-D_DEBUG"

mkdir -p build
cp vendor/SDL3/bin/SDL3.dll build/

set -x
clang src/unity.c $compilerFlags -o build/$assembly.exe $defines $includeFlags $linkerFlags
