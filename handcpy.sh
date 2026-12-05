#!/usr/bin/env bash
# handcpy - launcher de scrcpy para handheld Linux (Joy-Con / gamepad físico)
set -euo pipefail

CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/handcpy"
CONF="$CONF_DIR/handcpy.conf"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Defaults (se sobreescriben con $CONF)
DEVICE=""            # ip:puerto del cel (se guarda al hacer pair/connect)
MAX_SIZE=1280        # la pantalla de la Switch es 720p, más no sirve
MAX_FPS=60
VIDEO_CODEC=h264     # h264 es el más ligero de decodificar por software
VIDEO_BIT_RATE=8M
GAMEPAD=uhid         # uhid funciona por Wi-Fi; aoa solo por USB
HWDEC=disabled       # Tegra no tiene VA-API; prueba "auto" si quieres
SCREEN_OFF=1         # apaga la pantalla del cel mientras juegas
EXTRA_ARGS=""        # flags extra de scrcpy

mkdir -p "$CONF_DIR"
[[ -f "$CONF" ]] || cp "$HERE/handcpy.conf.example" "$CONF"
# shellcheck disable=SC1090
source "$CONF"

log() { printf '\033[1;36m[handcpy]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[handcpy]\033[0m %s\n' "$*" >&2; exit 1; }

save_device() {
    if grep -q '^DEVICE=' "$CONF"; then
        sed -i "s|^DEVICE=.*|DEVICE=\"$1\"|" "$CONF"
    else
        echo "DEVICE=\"$1\"" >> "$CONF"
    fi
    DEVICE="$1"
}

cmd_pair() {
    log "En el cel: Opciones de desarrollador → Depuración inalámbrica → Vincular con código"
    read -rp "IP:PUERTO de vinculación (el de la ventanita del código): " pair_addr
    adb pair "$pair_addr"
    log "Ahora el IP:PUERTO que sale arriba en 'Depuración inalámbrica' (NO el de vinculación)"
    read -rp "IP:PUERTO de conexión: " conn_addr
    adb connect "$conn_addr"
    save_device "$conn_addr"
    log "Guardado en $CONF. Ya puedes: ./handcpy.sh run"
}

CONNECT_TIMEOUT="${CONNECT_TIMEOUT:-5}"   # segundos antes de rendirse con una IP muerta

# adb connect con timeout: con una IP de otra red se queda colgado ~1 min
try_connect() {
    local out
    out="$(timeout "$CONNECT_TIMEOUT" adb connect "$1" 2>&1 || true)"
    if grep -q "connected to" <<<"$out"; then
        return 0
    fi
    log "No conectó a $1 ${out:+($out)}"
    return 1
}

# Pregunta IP:PUERTO (o lo toma de $1), conecta y lo guarda
set_device() {
    local addr="${1:-}"
    if [[ -z "$addr" ]]; then
        log "En el cel: Depuración inalámbrica → el IP:PUERTO de arriba (NO el de vinculación)"
        read -rp "IP:PUERTO de conexión: " addr
    fi
    [[ "$addr" == *:* ]] || die "Formato esperado IP:PUERTO (ej. 192.168.1.20:41234)"
    [[ -n "$DEVICE" && "$DEVICE" != "$addr" ]] && adb disconnect "$DEVICE" >/dev/null 2>&1 || true
    try_connect "$addr" || die "Tampoco conectó a $addr. ¿Misma red? ¿Depuración inalámbrica activa?"
    save_device "$addr"
    log "Guardado $addr en $CONF"
}

cmd_connect() {
    # ./handcpy.sh connect IP:PUERTO  → reasigna directo
    if [[ -n "${1:-}" ]]; then
        set_device "$1"
        return 0
    fi
    [[ -n "$DEVICE" ]] || die "No hay DEVICE guardado. Corre: ./handcpy.sh pair"
    if adb devices 2>/dev/null | grep -q "^${DEVICE}[[:space:]]*device"; then
        return 0
    fi
    log "Conectando a $DEVICE..."
    if ! try_connect "$DEVICE"; then
        log "El puerto cambia cada vez que reactivas la depuración inalámbrica (y la IP si cambias de red)."
        set_device
    fi
    return 0
}

cmd_ip() {
    # ./handcpy.sh ip [IP:PUERTO]  → olvida la IP vieja, conecta a la nueva y la guarda
    set_device "${1:-}"
}

build_args() {
    ARGS=(
        --gamepad="$GAMEPAD"
        --max-size="$MAX_SIZE"
        --max-fps="$MAX_FPS"
        --video-codec="$VIDEO_CODEC"
        --video-bit-rate="$VIDEO_BIT_RATE"
        --hwdec="$HWDEC"
        --fullscreen
        --print-fps
    )
    if [[ "$SCREEN_OFF" == "1" ]]; then
        ARGS+=(--turn-screen-off)
    fi
    if [[ -n "$EXTRA_ARGS" ]]; then
        # shellcheck disable=SC2206
        ARGS+=($EXTRA_ARGS)
    fi
    return 0
}

cmd_run() {
    cmd_connect
    build_args
    log "scrcpy -s $DEVICE ${ARGS[*]} $*"
    exec scrcpy -s "$DEVICE" "${ARGS[@]}" "$@"
}

cmd_usb() {
    build_args
    log "Modo USB: scrcpy -d ${ARGS[*]} $*"
    exec scrcpy -d "${ARGS[@]}" "$@"
}

cmd_check() {
    log "scrcpy:"; scrcpy --version 2>/dev/null | head -1 || echo "  NO instalado (corre ./install.sh)"
    log "Tipo de control compilado:"
    if grep -q "Wireless Controller" "$(command -v scrcpy 2>/dev/null || echo /dev/null)" 2>/dev/null; then
        echo "  ds4 (DualShock 4)"
    else
        echo "  xbox (Xbox 360)"
    fi
    log "SDL3:";   pkg-config --modversion sdl3 2>/dev/null || echo "  no encontrado"
    log "adb devices:"; adb devices 2>/dev/null || echo "  adb NO instalado"
    log "Gamepads que ve el kernel:"
    grep -iE '^N: Name=' /proc/bus/input/devices | grep -iE 'joy|pad|controller|nintendo' || echo "  ninguno (¿Joy-Con en los rieles?)"
    log "CPU (gobernador / frecuencia):"
    cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || true
    cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null || true
    log "Config: $CONF"
}

cmd_pad() {
    # Corre esto en otra terminal MIENTRAS scrcpy está abierto
    cmd_connect
    log "Cómo ve Android el control virtual (nombre, VID/PID, mapa de botones):"
    adb -s "$DEVICE" shell dumpsys input \
        | grep -E -A14 '^\s+[0-9]+: (Wireless Controller|Microsoft X-Box 360 Pad)$' \
        | grep -E 'Wireless|X-Box|Identifier|KeyLayoutFile|Sources' \
        || echo "  No aparece. ¿Está scrcpy corriendo con --gamepad=uhid?"
}

usage() {
    cat <<EOF
uso: ./handcpy.sh <comando> [flags extra de scrcpy]

  pair      vincular el cel por depuración inalámbrica (una vez)
  connect   reconectar al cel guardado (o: connect IP:PUERTO)
  ip        cambiar IP:PUERTO guardado y reconectar (ip [IP:PUERTO])
  run      conectar y jugar por Wi-Fi
  usb       jugar por cable USB-C
  check     diagnóstico (scrcpy, SDL3, adb, gamepads, CPU)
  pad       cómo ve Android el control (córrelo con scrcpy abierto)

Config: $CONF
EOF
}

case "${1:-}" in
    pair)    shift; cmd_pair ;;
    connect) shift; cmd_connect "${1:-}" && log "Conectado a $DEVICE" ;;
    ip)      shift; cmd_ip "${1:-}" ;;
    run)     shift; cmd_run "$@" ;;
    usb)     shift; cmd_usb "$@" ;;
    check)   shift; cmd_check ;;
    pad)     shift; cmd_pad ;;
    *)       usage ;;
esac
