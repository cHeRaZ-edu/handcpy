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
./handcpy.sh ip 192.168.1.20:41234   # cambiaste de red / de puerto: reasigna y reconecta
./handcpy.sh usb     # jugar por cable
./handcpy.sh check   # diagnóstico
```

Los flags extra se pasan directo a scrcpy: `./handcpy.sh run --no-audio`.

La config (resolución, bitrate, codec, etc.) vive en `~/.config/handcpy/handcpy.conf`.

## Tipo de control (Xbox o PlayStation)

Por default scrcpy presenta el control a Android como **Xbox 360**. Si el juego cambia sus íconos según el control (por ejemplo, MH Outlanders muestra los de PlayStation con un DualShock), puedes compilarlo como **DualShock 4**:

```bash
PAD_TYPE=ds4 SKIP_APT=1 ./install.sh    # PlayStation (✕ ○ □ △)
PAD_TYPE=xbox SKIP_APT=1 ./install.sh   # volver a Xbox
```

El mapeo es por posición: el botón de abajo del Joy-Con es ✕, el de la derecha ○, el de la izquierda □ y el de arriba △.

Para ver cómo lo detecta Android, corre en otra terminal mientras juegas:

```bash
./handcpy.sh pad
```

Debe decir `vendor=0x054c, product=0x09cc` y `KeyLayoutFile: .../Vendor_054c_Product_09cc.kl`.

El parche (`patches/ds4.patch`) solo toca el cliente de scrcpy: cambia el VID/PID y el nombre, y reacomoda botones y ejes al layout del DS4. Solo se probó con `--gamepad=uhid`.

## Atajos útiles de scrcpy

- `Alt+F`: fullscreen on/off
- `Alt+O`: apagar la pantalla del cel
- `Alt+Shift+O`: prenderla

## Aviso

Esto requiere la **depuración USB/inalámbrica** activada en el cel. Mientras esté activada, cualquier equipo vinculado tiene acceso total al teléfono. Desactívala cuando no estés jugando.
