# Instalación de sistema (paquetes):  make install PREFIX=/usr DESTDIR=$pkgdir
# Instalación de usuario:             ./install.sh

PREFIX              ?= /usr/local
BINDIR              ?= $(PREFIX)/bin
DATADIR             ?= $(PREFIX)/share
SYSTEMDUSERUNITDIR  ?= $(PREFIX)/lib/systemd/user
NAUTILUSEXTDIR      ?= $(DATADIR)/nautilus-python/extensions
DESTDIR             ?=

INSTALL ?= install

.PHONY: all install uninstall check

all:
	@echo "Nada que compilar. Usá 'make install' o './install.sh'."

install:
	$(INSTALL) -Dm755 src/taildrop          "$(DESTDIR)$(BINDIR)/taildrop"
	$(INSTALL) -Dm755 src/taildrop-receive  "$(DESTDIR)$(BINDIR)/taildrop-receive"
	$(INSTALL) -Dm644 nautilus/taildrop.py  "$(DESTDIR)$(NAUTILUSEXTDIR)/taildrop.py"
	$(INSTALL) -Dm644 data/taildrop.svg     "$(DESTDIR)$(DATADIR)/icons/hicolor/scalable/apps/taildrop.svg"
	$(INSTALL) -d "$(DESTDIR)$(DATADIR)/applications" "$(DESTDIR)$(SYSTEMDUSERUNITDIR)"
	sed 's|@BINDIR@|$(BINDIR)|g' data/taildrop.desktop.in > "$(DESTDIR)$(DATADIR)/applications/taildrop.desktop"
	sed 's|@BINDIR@|$(BINDIR)|g' data/taildrop-receive.service.in > "$(DESTDIR)$(SYSTEMDUSERUNITDIR)/taildrop-receive.service"
	chmod 644 "$(DESTDIR)$(DATADIR)/applications/taildrop.desktop" "$(DESTDIR)$(SYSTEMDUSERUNITDIR)/taildrop-receive.service"

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/taildrop" \
	      "$(DESTDIR)$(BINDIR)/taildrop-receive" \
	      "$(DESTDIR)$(NAUTILUSEXTDIR)/taildrop.py" \
	      "$(DESTDIR)$(DATADIR)/icons/hicolor/scalable/apps/taildrop.svg" \
	      "$(DESTDIR)$(DATADIR)/applications/taildrop.desktop" \
	      "$(DESTDIR)$(SYSTEMDUSERUNITDIR)/taildrop-receive.service"

check:
	python3 -m py_compile src/taildrop src/taildrop-receive nautilus/taildrop.py
	desktop-file-validate data/taildrop.desktop.in 2>/dev/null || true
