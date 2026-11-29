#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."

case "${1:-openswiftui}" in
    uikit)
        exec swift run --package-path UIKit-cross-platform \
            --scratch-path UIKit-cross-platform/.build UIKitDemo
        ;;
    openswiftui|game2048)
        export OPENSWIFTUI_USE_LOCAL_DEPS=1 OPENATTRIBUTEGRAPH_USE_LOCAL_DEPS=1 OPENRENDERBOX_USE_LOCAL_DEPS=1
        export OPENSWIFTUI_OPENATTRIBUTESHIMS_COMPUTE=1 OPENATTRIBUTEGRAPH_OPENATTRIBUTESHIMS_COMPUTE=1
        export OPENSWIFTUI_UIKIT_CROSS_PLATFORM=1 OPENSWIFTUI_RENDER_GTK=0
        swift_lib="$(swiftc -print-target-info | python3 -c 'import json, sys; print(json.load(sys.stdin)["paths"]["runtimeResourcePath"])')"
        export OPENSWIFTUI_LIB_SWIFT_PATH="$swift_lib" OPENATTRIBUTEGRAPH_LIB_SWIFT_PATH="$swift_lib" OPENRENDERBOX_LIB_SWIFT_PATH="$swift_lib"
        if [[ "${1:-openswiftui}" == game2048 ]]; then
            package=OpenSwiftUI-Samples/Samples/Game2048
            product=Game2048Linux
        else
            package=OpenSwiftUI
            product=OpenSwiftUILinuxDemo
        fi
        exec swift run --package-path "$package" --scratch-path "build/${1:-openswiftui}" \
            -Xlinker "-L${swift_lib%/*}" -Xlinker -rpath -Xlinker "${swift_lib%/*}" "$product"
        ;;
    *)
        echo "Usage: $0 [uikit|openswiftui|game2048]" >&2
        exit 2
        ;;
esac
