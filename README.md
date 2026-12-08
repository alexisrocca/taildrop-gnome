<div align="center">

<img src="data/taildrop.svg" width="96" alt="">

# Taildrop para GNOME

**Enviá y recibí archivos entre tus dispositivos de Tailscale con la misma comodidad que en macOS.**

[![CI](https://github.com/alexisrocca/taildrop-gnome/actions/workflows/ci.yml/badge.svg)](https://github.com/alexisrocca/taildrop-gnome/actions/workflows/ci.yml)
[![Licencia: MIT](https://img.shields.io/badge/licencia-MIT-blue.svg)](LICENSE)
![GTK 4 + libadwaita](https://img.shields.io/badge/GTK%204-libadwaita-4a86cf)
![Arch Linux](https://img.shields.io/badge/Arch%20Linux-1793D1?logo=archlinux&logoColor=white)

</div>

---

En macOS, Taildrop está integrado al sistema: elegís un archivo, tocás **Compartir → Taildrop**, seleccionás el dispositivo y listo. Los archivos que te mandan aparecen solos en *Descargas*.

En Linux, Tailscale solo trae los comandos `tailscale file cp` y `tailscale file get`. **Taildrop para GNOME** suma la parte que falta: una ventana nativa para enviar, un menú en Nautilus y la recepción automática con notificaciones.

## Características

- **Menú en Nautilus:** clic derecho en uno o más archivos → **Enviar con Taildrop…**
- **Ventana nativa de GNOME** hecha con GTK 4 y libadwaita. Respeta el modo claro u oscuro y el color de acento del sistema.
- **Arrastrar y soltar** archivos sobre la ventana, o elegirlos con el selector de archivos.
- **Lista de dispositivos en vivo:** muestra los que están en línea primero, con su sistema operativo, y los desconectados aparte con cuándo se vieron por última vez. Se actualiza cada 5 segundos.
- **Progreso del envío** por dispositivo, y podés mandar a varios a la vez.
- **Recepción automática** en tu carpeta de Descargas (respeta `xdg-user-dirs`, así que en un sistema en español es `~/Descargas`).
- **Notificación al recibir**, con los botones *Abrir* y *Mostrar en carpeta*.
- **No pisa archivos:** si ya existe uno con el mismo nombre, el nuevo se guarda con un número agregado.
- **Sin dependencias raras:** usa la CLI oficial de `tailscale` y las bibliotecas que ya trae GNOME.

## Requisitos

| Componente | Versión probada | Paquete en Arch |
|---|---|---|
| Tailscale | 1.106 | `tailscale` |
| GNOME / Nautilus | 51 | `nautilus` |
| GTK 4 + libadwaita | 4.24 / 1.10 | `gtk4`, `libadwaita` |
| PyGObject | 3.58 | `python-gobject` |
| Notificaciones | — | `libnotify` |
| Menú de Nautilus *(opcional)* | 4.x | `python-nautilus` |

Además, Tailscale tiene que estar conectado (`tailscale up`) y **Taildrop habilitado** en tu tailnet. Viene activado por defecto; se controla desde la [consola de administración](https://login.tailscale.com/admin/settings/features).

## Instalación

### Opción 1 — Script de instalación (recomendada)

Instala todo en tu usuario (`~/.local`), sin tocar el sistema:

```bash
sudo pacman -S --needed tailscale python-gobject gtk4 libadwaita libnotify python-nautilus

git clone https://github.com/alexisrocca/taildrop-gnome.git
cd taildrop-gnome
./install.sh
```

El script revisa las dependencias, copia los archivos, activa el servicio de recepción y te avisa si falta algún paso.

### Opción 2 — Paquete de Arch (PKGBUILD)

Instala a nivel sistema con `pacman`, así se actualiza y se desinstala como cualquier otro paquete:

```bash
git clone https://github.com/alexisrocca/taildrop-gnome.git
cd taildrop-gnome/packaging/arch
makepkg -si

# La recepción automática es un servicio de usuario: activalo una vez
systemctl --user enable --now taildrop-receive.service
```

### Opción 3 — Otras distribuciones

Funciona en cualquier distribución con GNOME. Instalá las dependencias equivalentes y después:

```bash
make install PREFIX=/usr/local          # con sudo si el prefijo lo requiere
systemctl --user enable --now taildrop-receive.service
```

> En Fedora: `python3-gobject gtk4 libadwaita libnotify nautilus-python`.
> En Debian/Ubuntu: `python3-gi gir1.2-gtk-4.0 gir1.2-adw-1 libnotify-bin python3-nautilus`.

### Paso obligatorio: permiso para recibir

Por defecto, solo `root` puede sacar archivos de la bandeja de entrada de Tailscale. Para que tu usuario pueda recibirlos, ejecutá **una sola vez**:

```bash
sudo tailscale set --operator=$USER
```

## Uso

### Enviar archivos

| Desde | Cómo |
|---|---|
| **Nautilus** | Seleccioná los archivos → clic derecho → **Enviar con Taildrop…** |
| **Menú de aplicaciones** | Abrí **Taildrop**, arrastrá los archivos a la ventana o tocá *Elegir archivos* |
| **Terminal** | `taildrop archivo1.pdf foto.jpg` |

Después tocá **Enviar** en el dispositivo de destino. Cuando termina, la fila muestra ✓ y la ventana queda abierta por si querés mandar lo mismo a otro dispositivo.

### Recibir archivos

No tenés que hacer nada. El servicio `taildrop-receive` corre en segundo plano mientras tenés la sesión iniciada. Los archivos llegan a tu carpeta de Descargas y aparece una notificación.

## Configuración

**Cambiar la carpeta de recepción.** Por defecto se usa la carpeta de Descargas de `xdg-user-dirs`. Para usar otra:

```bash
systemctl --user edit taildrop-receive.service
```

```ini
[Service]
Environment=TAILDROP_DIR=%h/Taildrop
```

**Desactivar la recepción automática** (por ejemplo, para recibir a mano con `tailscale file get`):

```bash
systemctl --user disable --now taildrop-receive.service
```

## Cómo funciona

```
 Nautilus ──clic derecho──▶ taildrop (GTK 4) ──tailscale file cp──▶ otro dispositivo
                                 │
                                 └─ lista de destinos: tailscale file cp --targets
                                                       + tailscale status --json

 otro dispositivo ──Taildrop──▶ tailscaled (bandeja de entrada)
                                        │
             taildrop-receive ◀─────────┘  tailscale file get --wait --conflict=rename
                     │
                     ├─▶ ~/Descargas
                     └─▶ notificación (Abrir · Mostrar en carpeta)
```

| Archivo | Qué hace |
|---|---|
| `src/taildrop` | Ventana de envío (Python, GTK 4, libadwaita) |
| `src/taildrop-receive` | Recepción automática y notificaciones |
| `nautilus/taildrop.py` | Extensión de Nautilus con la entrada del menú contextual |
| `data/taildrop-receive.service.in` | Servicio de usuario de systemd |
| `data/taildrop.desktop.in` | Entrada del menú de aplicaciones |
| `packaging/arch/PKGBUILD` | Receta para crear el paquete de Arch |

## Solución de problemas

<details>
<summary><b>No aparece «Enviar con Taildrop…» en Nautilus</b></summary>

1. Verificá que `python-nautilus` esté instalado.
2. Reiniciá Nautilus: `nautilus -q`.
3. La opción solo aparece con archivos locales seleccionados. Las carpetas no se pueden enviar con Taildrop; comprimilas primero.
</details>

<details>
<summary><b>No recibo archivos</b></summary>

```bash
systemctl --user status taildrop-receive
journalctl --user -u taildrop-receive -f
```

Si el registro dice `Access denied`, falta el paso del [operador](#paso-obligatorio-permiso-para-recibir).
</details>

<details>
<summary><b>Un dispositivo no aparece en la lista</b></summary>

Taildrop solo permite enviar a **tus propios dispositivos**, no a los de otros usuarios del tailnet. Para ver qué destinos acepta Tailscale: `tailscale file cp --targets`.
</details>

<details>
<summary><b>Aviso «client version != tailscaled server version»</b></summary>

Se actualizó el paquete pero el servicio sigue corriendo la versión anterior. Reinicialo con `sudo systemctl restart tailscaled`.
</details>

## Desinstalar

```bash
./install.sh --uninstall      # si instalaste con el script
sudo pacman -R taildrop-gnome # si instalaste con el PKGBUILD
```

Los archivos que ya recibiste no se borran.

## Contribuir

Los issues y pull requests son bienvenidos. Antes de mandar cambios, corré lo mismo que la CI:

```bash
make check
ruff check --select E,F,W,B --ignore E501 src/taildrop src/taildrop-receive nautilus/taildrop.py
shellcheck install.sh
```

Para probar la interfaz sin depender de tu tailnet, hay un modo demo con dispositivos ficticios:

```bash
TAILDROP_DEMO=1 ./src/taildrop
```

## Aviso

Este es un proyecto independiente y **no oficial**. No está afiliado a Tailscale Inc. ni cuenta con su aval. *Tailscale* y *Taildrop* son marcas de Tailscale Inc.

## Licencia

[MIT](LICENSE) © 2026 Alexis Rocca
