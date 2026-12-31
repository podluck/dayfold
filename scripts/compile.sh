#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
arch="$1"
target="$arch-apple-macosx14.0"
out=".build/standalone/$arch"
mkdir -p "$out" .build/clang
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang"
flags=(-target "$target" -swift-version 5 -parse-as-library -file-prefix-map "$PWD"=. -whole-module-optimization)
swiftc "${flags[@]}" -O -module-name DayfoldCore -emit-module -emit-module-path "$out/DayfoldCore.swiftmodule" \
    -emit-object Sources/DayfoldCore/*.swift -o "$out/Core.o"
case "${2:-app}" in
    preview)
        swiftc "${flags[@]}" -I "$out" -D PREVIEW Sources/Dayfold/*.swift scripts/Preview.swift scripts/PreviewPNG.swift "$out/Core.o" -o "$out/Preview" ;;
    test)
        swiftc "${flags[@]}" -I "$out" Tests/DayfoldCoreTests/*.swift "$out/Core.o" -o "$out/Checks"
        "$out/Checks"
        swiftc "${flags[@]}" -I "$out" Sources/Dayfold/Store.swift Tests/DayfoldAppTests/*.swift "$out/Core.o" -o "$out/StoreChecks"
        "$out/StoreChecks" ;;
    app)
        swiftc "${flags[@]}" -I "$out" -O -module-name Dayfold Sources/Dayfold/*.swift "$out/Core.o" -o "$out/Dayfold" ;;
    *) exit 2 ;;
esac
