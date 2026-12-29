# Dotfiles & Nix Configuration Philosophy

This repository manages both **traditional dotfiles** (used directly on Arch Linux via GNU Stow) and **declarative Nix configurations** (NixOS for personal machines, `nix-darwin` for work macOS).

The goal is a single, low-friction workflow where standard dotfiles stay portable and readable, while Nix systems load and compose them purely and reproducibly.

---

## Core Principles

### 1. Standard dotfiles stay the single source of truth
Tool configurations (`sway/`, `i3status/`, `starship/`, `ghostty/`, `nvim/`, etc.) live in their native formats and directory layout at the repo root. Editing them directly keeps non-Nix machines (such as Arch Linux with Stow) working without requiring Nix everywhere.

### 2. Read and expand dotfiles in Nix — avoid `mkOutOfStoreSymlink`
On Nix-managed machines, Home Manager should **read, parse, or bundle** dotfiles at evaluation time rather than creating out-of-store symlinks back to `~/gh/y4suyuki/dotfiles`:

- Every generation is self-contained inside `/nix/store`.
- Rolling back a NixOS generation also rolls back config changes.
- Nix can validate, parse, and transform files before linking them into `~/.config`.

### 3. Layer OS- and machine-specific overrides in Nix
Never break a shared dotfile to accommodate one machine or distro. Instead, keep the shared file clean and layer overrides inside the relevant Nix module:

- **Structured formats (TOML / JSON)**: Parse into native Home Manager options so individual fields can be merged or overridden cleanly:
  ```nix
  programs.starship.settings =
    builtins.fromTOML (builtins.readFile ../../starship/dot-config/starship.toml);
  ```
- **Plain-text configs needing NixOS/host adjustments** (e.g., `sway/config`, `i3status/config`): Read via `builtins.readFile` and apply targeted `builtins.replaceStrings` or appended host blocks in `users/<user>/linux.nix`.
- **Files/directories needing no transformation** (e.g., `nvim/lua`, `ghostty/`): Reference directly via relative paths (`../../...`) so Nix copies them into the store cleanly.
- **Tooling better expressed natively in Nix** (e.g., `programs.fish`, `programs.git`, `programs.direnv`, `programs.neovim.plugins`): Declare directly in Home Manager modules.

### 4. Split system, shared user, and OS-specific layers
Keep configuration boundaries clear so modules stay easy to share and maintain:

- `machines/common.nix` — Shared NixOS workstation baseline (bootloader defaults, networking, locale, `fcitx5`/Mozc, Sway/XFCE, PipeWire, Bluetooth, fonts).
- `machines/<hostname>.nix` + `machines/hardware/<hostname>.nix` — Host-specific hardware scan, `nixos-hardware` profile, hostname, power/touchpad settings, and `system.stateVersion`.
- `users/<user>/nixos.nix` — System-level user account definition and groups.
- `users/<user>/common.nix` — Cross-platform Home Manager config (shell, CLI tools, Git, Starship, Neovim).
- `users/<user>/linux.nix` — Linux/Wayland-specific Home Manager config (Sway, i3status, Ghostty, notifications, Linux apps).

### 5. Respect organizational boundaries (`nix-darwin` vs. personal NixOS)
The work macOS configuration under `nix-darwin/` depends on a company-managed flake (`codex`) that pins its own `nixpkgs` release and manages both `nix-darwin` and Home Manager.

- Keep `nix-darwin/` as its own flake so personal machines are never blocked on private/work inputs or forced onto the work release channel.
- Keep `users/y4suyuki/common.nix` OS-agnostic so shared pieces can be imported into `nix-darwin/` later if desired without coupling the two flakes.

---

## Everyday Workflow (NixOS)

1. Edit the dotfile in its repo directory (e.g., `starship/dot-config/starship.toml`, `sway/dot-config/sway/config`, `nvim/dot-config/nvim/...`) or a Nix module under `machines/` or `users/`.
2. If you added a **new** file, register it with Git (`git add -N <file>` or `git add <file>`) so Nix flakes can see it.
3. Apply the configuration:
   - `make test` — test changes without adding a boot entry.
   - `make switch` (or `rnix` in Fish) — rebuild and switch the system + Home Manager generation.
   - `make build` — verify the build without activating.

## Adding a New NixOS Machine

Host entries are named after their actual `networking.hostName` (e.g., `thinkpad-p14s`) so `nixos-rebuild switch --flake .` matches automatically. To add another host (`<hostname>`):

1. Capture its hardware scan:
   ```bash
   nixos-generate-config --show-hardware-config > machines/hardware/<hostname>.nix
   ```
2. Create `machines/<hostname>.nix` importing `./common.nix` and `./hardware/<hostname>.nix`, setting `networking.hostName = "<hostname>"`, and adding any host-specific hardware/power modules and `system.stateVersion`.
3. Register it in `flake.nix` with `nixosConfigurations.<hostname> = mkSystem "<hostname>" { ... };` — `users/y4suyuki/` is shared automatically.
