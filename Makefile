GO ?= go
BINARY ?= slurm-top

PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
MANDIR ?= $(PREFIX)/share/man

.PHONY: all build test vet fmt clean install

all: build

build:
	$(GO) build -o $(BINARY) .

test:
	$(GO) test ./...

vet:
	$(GO) vet ./...

fmt:
	$(GO) fmt ./...

install: build
	install -d -- $(DESTDIR)$(BINDIR)
	install -m 0755 -- $(BINARY) $(DESTDIR)$(BINDIR)/$(BINARY)
	install -d -- $(DESTDIR)$(MANDIR)/man1
	install -m 0644 -- man/slurm-top.1 $(DESTDIR)$(MANDIR)/man1/slurm-top.1

clean:
	rm -f -- $(BINARY)
