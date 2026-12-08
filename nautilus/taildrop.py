"""Nautilus: clic derecho → «Enviar con Taildrop…»."""
import os
import shutil
import subprocess

from gi.repository import GObject, Nautilus

# Nautilus no siempre hereda ~/.local/bin en el PATH, así que lo buscamos a mano.
TAILDROP = (shutil.which("taildrop")
            or next((p for p in (os.path.expanduser("~/.local/bin/taildrop"), "/usr/bin/taildrop")
                     if os.path.exists(p)), "taildrop"))


class TaildropMenu(GObject.GObject, Nautilus.MenuProvider):
    def get_file_items(self, files):
        paths = [f.get_location().get_path() for f in files
                 if not f.is_directory() and f.get_location().get_path()]
        if not paths or len(paths) != len(files):
            return []
        item = Nautilus.MenuItem(name="Taildrop::send", label="Enviar con Taildrop…",
                                 icon="taildrop")
        item.connect("activate", lambda *_: subprocess.Popen([TAILDROP, *paths]))
        return [item]
