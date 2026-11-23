# handcpy

Cliente handheld de [scrcpy](https://github.com/Genymobile/scrcpy) para Linux ARM64. Juega en tu handheld Linux los juegos de tu Android: el video y el audio llegan del cel, y el gamepad físico del handheld se manda al cel como control HID real (`--gamepad=uhid`). Funciona por Wi-Fi o por USB-C.

Probado en L4T Ubuntu Noble (Tegra X1) con los Joy-Con en los rieles.

> handcpy no es parte de scrcpy ni está afiliado a Genymobile. Solo es un instalador y launcher.

## Instalación

```bash
git clone https://github.com/cHeRaZ-edu/handcpy
cd handcpy
chmod +x install.sh handcpy.sh
./install.sh
```

`install.sh` compila **SDL3** (Ubuntu 24.04 no lo trae y scrcpy 5 lo necesita) y **scrcpy** desde fuente.

## Uso

En el cel: **Opciones de desarrollador → Depuración inalámbrica**.

```bash
./handcpy.sh pair    # una sola vez
./handcpy.sh run     # jugar por Wi-Fi
./handcpy.sh usb     # jugar por cable
./handcpy.sh check   # diagnóstico
```

Los flags extra se pasan directo a scrcpy: `./handcpy.sh run --no-audio`.

La config (resolución, bitrate, codec, etc.) vive en `~/.config/handcpy/handcpy.conf`.

## Atajos útiles de scrcpy

- `Alt+F`: fullscreen on/off
- `Alt+O`: apagar la pantalla del cel
- `Alt+Shift+O`: prenderla

## Aviso

Esto requiere la **depuración USB/inalámbrica** activada en el cel. Mientras esté activada, cualquier equipo vinculado tiene acceso total al teléfono. Desactívala cuando no estés jugando.
