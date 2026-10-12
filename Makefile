init:
	stow -t ~ --dotfiles stow

switch:
	sudo nixos-rebuild switch --flake .#$(shell hostname)
