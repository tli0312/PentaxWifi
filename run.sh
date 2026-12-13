#!/bin/bash
#
# Build (if needed) and launch the Pentax tether GUI on macOS / Linux.
#
# Usage:
#   ./run.sh          # Wi-Fi mode
#   ./run.sh usb      # USB mode (spawns the native sidecar in bin/)
#   ./run.sh --rebuild  <mode>   # force a clean rebuild first
#
set -euo pipefail

# Always operate relative to the repository root, not the caller's cwd.
cd "$(dirname "$0")"

MODE="wifi"
REBUILD=0

for arg in "$@"; do
    case "$arg" in
        usb|wifi) MODE="$arg" ;;
        --rebuild|-r) REBUILD=1 ;;
        -h|--help)
            sed -n '3,9p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "Unknown argument: $arg" >&2
            echo "Usage: $0 [usb|wifi] [--rebuild]" >&2
            exit 2
            ;;
    esac
done

JAR="dist/PentaxWifi.jar"
CLASSES="build/classes"

if [ "$REBUILD" -eq 1 ] && [ -d dist ]; then
    echo "Removing previous build..."
    rm -rf build dist
fi

# --- Compile -----------------------------------------------------------------
# The Ant build normally does this, but Ant is not always installed. Compiling
# directly keeps the project usable with nothing but a JDK.
needs_build=0

if [ ! -f "$JAR" ]; then
    needs_build=1
elif [ -n "$(find src -name '*.java' -newer "$JAR" -print -quit)" ]; then
    echo "Sources are newer than $JAR - recompiling."
    needs_build=1
fi

if [ "$needs_build" -eq 1 ]; then
    echo "Compiling..."
    mkdir -p "$CLASSES"
    javac -nowarn -encoding UTF-8 -cp "libs/*" -d "$CLASSES" $(find src -name "*.java")

    # Swing loads its icons from the classpath at runtime.
    cp -r src/resources "$CLASSES"/

    # Write the manifest by hand rather than reusing manifest.mf: that file is a
    # placeholder, and only Ant's -do-jar-set-mainclass / copylibs targets fill in
    # Main-Class and Class-Path. Without them "java -jar" fails with
    # "no main manifest attribute", which is what bin/run_mac_unix_*.sh invoke.
    #
    # Class-Path entries resolve relative to the jar's own directory, so they are
    # written ../libs/... This works both from a source checkout (jar in dist/,
    # jars in libs/) and from an Ant-built dist/ where the jars sit beside it.
    mkdir -p dist build
    {
        echo "Manifest-Version: 1.0"
        echo "Main-Class: startGui"
        printf 'Class-Path:'
        for lib in libs/*.jar; do
            printf ' ../libs/%s' "$(basename "$lib")"
        done
        echo
    } > build/MANIFEST.MF

    jar cfm "$JAR" build/MANIFEST.MF -C "$CLASSES" .
    echo "Built $JAR"
fi

# --- Native sidecar ----------------------------------------------------------
# Only the Ant build (-post-compile in build.xml) copies these into dist/bin.
# Without them, USB mode fails immediately with a dyld "Library not loaded"
# error, because the sidecar looks for its library next to itself.
if [ "$MODE" = "usb" ]; then
    mkdir -p dist/bin

    if [ "$(uname -s)" = "Darwin" ]; then
        NATIVES=(bin/usb_interface_macos64 bin/libcamera-usb-sdk-cpp.dylib)
    else
        NATIVES=(bin/usb_interface_linux64 bin/libmtp.so bin/libmtp.so.9
                 bin/libmtp.so.9.3.0 bin/libRicohCameraSDKCpp.so)
    fi

    for native in "${NATIVES[@]}"; do
        if [ ! -f "dist/bin/$(basename "$native")" ]; then
            echo "Installing $(basename "$native") into dist/bin/"
            cp "$native" dist/bin/
        fi
    done

    chmod +x dist/bin/usb_interface_* 2>/dev/null || true
fi

# --- Launch ------------------------------------------------------------------
# Both entries are required: the jar holds the app, libs/* holds the Ricoh SDK.
echo "Starting Pentax tether ($MODE mode)..."
exec java -cp "$JAR:libs/*" startGui "$MODE"