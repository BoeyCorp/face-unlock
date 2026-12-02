# face-unlock. `sudo make install` puts the system files under PREFIX.
# Then each user runs `face-unlock setup`.
PREFIX ?= /usr/local
DESTDIR ?=
BINDIR  = $(PREFIX)/bin
LIBDIR  = $(PREFIX)/lib/face-unlock
SHAREDIR = $(PREFIX)/share/face-unlock

.PHONY: all install uninstall test

all:
	@echo "Run: sudo make install   (PREFIX=$(PREFIX))"

install:
	install -d $(DESTDIR)$(BINDIR) $(DESTDIR)$(LIBDIR) $(DESTDIR)$(SHAREDIR)
	# Replace only the two path lines: the script uses @LIBDIR@ as a pattern
	# elsewhere, to fill in the PAM and systemd templates.
	sed -e 's|^LIBDIR="@LIBDIR@"$$|LIBDIR="$(LIBDIR)"|' -e 's|^SHAREDIR="@SHAREDIR@"$$|SHAREDIR="$(SHAREDIR)"|' bin/face-unlock > $(DESTDIR)$(BINDIR)/face-unlock
	chmod 755 $(DESTDIR)$(BINDIR)/face-unlock
	install -m 755 lib/pam-gate $(DESTDIR)$(LIBDIR)/pam-gate
	install -m 644 lib/common.sh lib/attention.py lib/posecheck.py $(DESTDIR)$(LIBDIR)/
	install -d $(DESTDIR)$(SHAREDIR)/pam $(DESTDIR)$(SHAREDIR)/systemd $(DESTDIR)$(SHAREDIR)/hooks \
	  $(DESTDIR)$(SHAREDIR)/sounds $(DESTDIR)$(SHAREDIR)/lockscreen/i18n $(DESTDIR)$(SHAREDIR)/plugin
	install -m 644 share/pam/* $(DESTDIR)$(SHAREDIR)/pam/
	install -m 644 share/systemd/* $(DESTDIR)$(SHAREDIR)/systemd/
	install -m 755 share/hooks/* $(DESTDIR)$(SHAREDIR)/hooks/
	install -m 644 share/sounds/* $(DESTDIR)$(SHAREDIR)/sounds/
	install -m 644 share/config.default README.md $(DESTDIR)$(SHAREDIR)/
	install -m 644 lockscreen/face-unlock.patch $(DESTDIR)$(SHAREDIR)/lockscreen/
	install -m 644 lockscreen/i18n/* $(DESTDIR)$(SHAREDIR)/lockscreen/i18n/
	rm -rf $(DESTDIR)$(SHAREDIR)/plugin/boeycorp.face-unlock
	cp -r plugin/boeycorp.face-unlock $(DESTDIR)$(SHAREDIR)/plugin/
	sed 's|plugin/boeycorp\.face-unlock/||g' manifest.json > $(DESTDIR)$(SHAREDIR)/plugin/boeycorp.face-unlock/manifest.json
	chmod -R u=rwX,go=rX $(DESTDIR)$(SHAREDIR)/plugin

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/face-unlock
	rm -rf $(DESTDIR)$(LIBDIR) $(DESTDIR)$(SHAREDIR)

test:
	tests/run.sh
