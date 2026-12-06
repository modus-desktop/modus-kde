PREFIX ?= /usr/local
DESTDIR ?=
DATADIR ?= $(PREFIX)/share

BUILD_DIR ?= build
SRC_DIR := src

PYTHON ?= python3
INSTALL ?= install

SRC_FILES := $(SRC_DIR)/build.py \
	$(wildcard $(SRC_DIR)/palettes/*.json) \
	$(SRC_DIR)/color-schemes/modus.colors.in \
	$(SRC_DIR)/konsole/modus.colorscheme.in \
	$(SRC_DIR)/org.kde.syntax-highlighting/modus.theme.in \
	$(SRC_DIR)/plasma/desktoptheme/metadata.json.in \
	$(SRC_DIR)/plasma/desktoptheme/plasmarc.in \
	$(SRC_DIR)/plasma/look-and-feel/metadata.json.in \
	$(SRC_DIR)/plasma/look-and-feel/contents/defaults.in \
	$(SRC_DIR)/plasma/look-and-feel/contents/splash/Splash.qml.in

STAMP := $(BUILD_DIR)/.stamp

.PHONY: all clean install uninstall

all: $(STAMP)

$(STAMP): $(SRC_FILES)
	rm -rf "$(BUILD_DIR)"
	$(PYTHON) "$(SRC_DIR)/build.py" \
		--src "$(SRC_DIR)" \
		--out "$(BUILD_DIR)/share"
	touch "$@"

install: all
	@cd "$(BUILD_DIR)/share" && find . -type f | sort | while read -r f; do \
		rel="$${f#./}"; \
		$(INSTALL) -Dm644 "$$rel" "$(DESTDIR)$(DATADIR)/$$rel"; \
	done

LNF_DIR := $(DESTDIR)$(DATADIR)/plasma/look-and-feel
SYNTAX_DIR := $(DESTDIR)$(DATADIR)/org.kde.syntax-highlighting/themes

uninstall:
	rm -rf \
		"$(DESTDIR)$(DATADIR)/color-schemes/ModusOperandi.colors" \
		"$(DESTDIR)$(DATADIR)/color-schemes/ModusVivendi.colors" \
		"$(DESTDIR)$(DATADIR)/plasma/desktoptheme/modus-operandi" \
		"$(DESTDIR)$(DATADIR)/plasma/desktoptheme/modus-vivendi" \
		"$(LNF_DIR)/io.github.modus-desktop.operandi" \
		"$(LNF_DIR)/io.github.modus-desktop.vivendi" \
		"$(DESTDIR)$(DATADIR)/konsole/ModusOperandi.colorscheme" \
		"$(DESTDIR)$(DATADIR)/konsole/ModusVivendi.colorscheme" \
		"$(SYNTAX_DIR)/modus-operandi.theme" \
		"$(SYNTAX_DIR)/modus-vivendi.theme"

clean:
	rm -rf "$(BUILD_DIR)"
