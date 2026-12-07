GO ?= go
BINARY ?= slurm-top

PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin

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

clean:
	rm -f -- $(BINARY)
