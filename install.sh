#!/usr/bin/env bash
# handcpy - instalador para Linux ARM64 (probado en L4T Ubuntu Noble)
# Compila SDL3 (Noble no lo trae) y scrcpy desde fuente.
set -euo pipefail

SDL_TAG="${SDL_TAG:-release-3.4.20}"
SCRCPY_TAG="${SCRCPY_TAG:-v5.0.1}"
SCRCPY_SERVER_SHA256="${SCRCPY_SERVER_SHA256:-764eb6f79811d5211fe9df341120882ba9994c7a61b897d7bf3fb662e53bc536}"
BUILD_ROOT="${BUILD_ROOT:-$HOME/.cache/handcpy-build}"
JOBS="${JOBS:-$(nproc)}"
PAD_TYPE="${PAD_TYPE:-xbox}"   # xbox (scrcpy original) | ds4 (DualShock 4, íconos de PlayStation)
SKIP_APT="${SKIP_APT:-0}"      # 1 = no correr apt (para recompilar rápido)
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

log() { printf '\n\033[1;36m[handcpy]\033[0m %s\n' "$*"; }

case "$PAD_TYPE" in
    xbox|ds4) ;;
    *) echo "PAD_TYPE inválido: $PAD_TYPE (usa xbox o ds4)" >&2; exit 1 ;;
esac

if [[ "$SKIP_APT" == "1" ]]; then
    log "SKIP_APT=1, me salto apt."
else
log "Instalando dependencias (apt)..."
sudo apt-get update
sudo apt-get install -y \
    build-essential git wget pkg-config cmake meson ninja-build \
    adb ffmpeg evtest \
    libavcodec-dev libavdevice-dev libavformat-dev libavutil-dev libswresample-dev \
    libusb-1.0-0 libusb-1.0-0-dev libv4l-dev libdrm-dev libgbm-dev \
    libasound2-dev libpulse-dev libpipewire-0.3-dev \
    libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxfixes-dev libxi-dev \
    libxss-dev libxtst-dev libxkbcommon-dev libwayland-dev libdecor-0-dev \
    libegl-dev libgles-dev libgl-dev \
    libdbus-1-dev libibus-1.0-dev libudev-dev
fi

mkdir -p "$BUILD_ROOT"
export PKG_CONFIG_PATH="/usr/local/lib/pkgconfig:/usr/local/lib/aarch64-linux-gnu/pkgconfig:${PKG_CONFIG_PATH:-}"

# ---------- SDL3 ----------
if pkg-config --atleast-version=3.2.0 sdl3 2>/dev/null; then
    log "SDL3 $(pkg-config --modversion sdl3) ya instalado, me lo salto."
else
    log "Compilando SDL3 ($SDL_TAG)... (tarda un rato en la Tegra)"
    rm -rf "$BUILD_ROOT/SDL"
    git clone --depth 1 --branch "$SDL_TAG" https://github.com/libsdl-org/SDL "$BUILD_ROOT/SDL"
    cmake -S "$BUILD_ROOT/SDL" -B "$BUILD_ROOT/SDL/build" -G Ninja \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/usr/local \
        -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF
    cmake --build "$BUILD_ROOT/SDL/build" -j"$JOBS"
    sudo cmake --install "$BUILD_ROOT/SDL/build"
    sudo ldconfig
fi

# ---------- scrcpy ----------
log "Compilando scrcpy ($SCRCPY_TAG)..."
rm -rf "$BUILD_ROOT/scrcpy"
git clone --depth 1 --branch "$SCRCPY_TAG" https://github.com/Genymobile/scrcpy "$BUILD_ROOT/scrcpy"
cd "$BUILD_ROOT/scrcpy"

if [[ "$PAD_TYPE" == "ds4" ]]; then
    log "Aplicando parche DS4 (el control se presenta como DualShock 4)..."
    git apply "$HERE/patches/ds4.patch"
fi

wget -q "https://github.com/Genymobile/scrcpy/releases/download/${SCRCPY_TAG}/scrcpy-server-${SCRCPY_TAG}" -O scrcpy-server
echo "$SCRCPY_SERVER_SHA256  scrcpy-server" | sha256sum --check

meson setup build-auto --buildtype=release --strip -Db_lto=true -Dprebuilt_server=scrcpy-server
ninja -C build-auto -j"$JOBS"
sudo ninja -C build-auto install

log "Listo (control: $PAD_TYPE):"
scrcpy --version | head -3
echo
echo "Siguiente: ./handcpy.sh pair   (una sola vez)"
