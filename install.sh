#!/usr/bin/env bash
# Instala Taildrop para GNOME en el usuario actual (~/.local).
#
#   ./install.sh               instalar o actualizar
#   ./install.sh --uninstall   desinstalar
#   ./install.sh --no-service  instalar sin activar la recepción automática
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")"

PREFIX="${PREFIX:-$HOME/.local}"
UNITDIR="${XDG_DATA_HOME:-$HOME/.local/share}/systemd/user"
MAKE_ARGS=(PREFIX="$PREFIX" SYSTEMDUSERUNITDIR="$UNITDIR")

bold=$'\e[1m'; green=$'\e[32m'; yellow=$'\e[33m'; red=$'\e[31m'; reset=$'\e[0m'
info() { printf '%s==>%s %s\n' "$bold" "$reset" "$*"; }
ok()   { printf '%s  ✓%s %s\n' "$green" "$reset" "$*"; }
warn() { printf '%s  !%s %s\n' "$yellow" "$reset" "$*"; }
die()  { printf '%serror:%s %s\n' "$red" "$reset" "$*" >&2; exit 1; }

refresh_caches() {
  gtk-update-icon-cache -qtf "$PREFIX/share/icons/hicolor" 2>/dev/null || true
  update-desktop-database -q "$PREFIX/share/applications" 2>/dev/null || true
}

uninstall() {
  info "Desinstalando Taildrop"
  systemctl --user disable --now taildrop-receive.service 2>/dev/null || true
  make -s uninstall "${MAKE_ARGS[@]}"
  systemctl --user daemon-reload 2>/dev/null || true
  refresh_caches
  nautilus -q 2>/dev/null || true
  ok "Listo. Los archivos recibidos en tu carpeta de Descargas no se tocaron."
}

check_deps() {
  info "Revisando dependencias"
  local missing=()
  command -v tailscale  >/dev/null || missing+=("tailscale")
  command -v notify-send >/dev/null || missing+=("libnotify")
  python3 - <<'PY' 2>/dev/null || missing+=("python-gobject gtk4 libadwaita")
import gi
gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gtk  # noqa: F401
PY
  if ((${#missing[@]})); then
    die "faltan dependencias: ${missing[*]}
       En Arch:  sudo pacman -S --needed tailscale python-gobject gtk4 libadwaita libnotify python-nautilus"
  fi
  ok "tailscale, GTK 4 y libadwaita"

  if [[ -e /usr/lib/nautilus/extensions-4/libnautilus-python.so ]]; then
    ok "python-nautilus (menú «Enviar con Taildrop…»)"
  else
    warn "python-nautilus no está instalado: no vas a tener el menú en Nautilus."
    warn "  sudo pacman -S python-nautilus"
  fi
}

install() {
  check_deps
  info "Instalando en $PREFIX"
  make -s install "${MAKE_ARGS[@]}"
  refresh_caches
  ok "taildrop y taildrop-receive en $PREFIX/bin"

  if [[ ":$PATH:" != *":$PREFIX/bin:"* ]]; then
    warn "$PREFIX/bin no está en tu PATH; agregalo para usar 'taildrop' desde la terminal."
  fi

  if [[ ${NO_SERVICE:-0} == 1 ]]; then
    warn "Recepción automática no activada (--no-service)."
  else
    systemctl --user daemon-reload
    if systemctl --user enable --now taildrop-receive.service >/dev/null 2>&1 \
       && systemctl --user restart taildrop-receive.service; then
      ok "Recepción automática activada (taildrop-receive.service)"
    else
      warn "No se pudo activar taildrop-receive.service; revisá 'systemctl --user status taildrop-receive'."
    fi
  fi

  if tailscale debug prefs 2>/dev/null | grep -q "\"OperatorUser\": \"$USER\""; then
    ok "Tu usuario puede recibir archivos de Tailscale"
  else
    warn "Para recibir archivos sin root, ejecutá una sola vez:"
    warn "  sudo tailscale set --operator=\$USER"
  fi

  nautilus -q 2>/dev/null || true
  echo
  ok "${bold}Taildrop instalado.${reset} Clic derecho en un archivo → «Enviar con Taildrop…»"
}

case "${1:-}" in
  --uninstall|-u) uninstall ;;
  --no-service)   NO_SERVICE=1 install ;;
  ""|--install)   install ;;
  -h|--help)      sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//' ;;
  *)              die "opción desconocida: $1 (probá --help)" ;;
esac
