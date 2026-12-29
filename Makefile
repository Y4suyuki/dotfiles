HOST := $(shell hostname)

.PHONY: init switch test build

init:
	stow -t ~ --dotfiles stow

switch:
	sudo nixos-rebuild switch --flake .#$(HOST)

test:
	sudo nixos-rebuild test --flake .#$(HOST)

build:
	nixos-rebuild build --flake .#$(HOST)
