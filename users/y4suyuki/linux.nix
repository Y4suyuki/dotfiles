{ config, pkgs, currentSystemName, ... }:
let
  barFontSizes = {
    thinkpad-p14s = 10;
  };
  barFontSize = barFontSizes.${currentSystemName} or 18;

  applyReplacements =
    file: text: replacements:
    builtins.foldl' (
      acc: r:
      if pkgs.lib.hasInfix r.from acc then
        builtins.replaceStrings [ r.from ] [ r.to ] acc
      else
        throw "${file} no longer contains '${r.from}'; update users/y4suyuki/linux.nix"
    ) text replacements;

  i3statusTicker = pkgs.writers.writePython3Bin "i3status-ticker" { doCheck = false; } ''
    import json
    import signal
    import subprocess
    import sys
    import threading
    import time

    TICKER_WIDTHS = {
        "ipv6": 16,
        "wireless": 20,
    }
    INTERVAL = 0.4
    GAP = "   "

    latest = None
    lock = threading.Lock()
    ready = threading.Event()
    stop = threading.Event()


    def scroll_text(text, width, step, prefix=""):
        inner_width = max(1, width - len(prefix))
        body = text[len(prefix):] if prefix and text.startswith(prefix) else text
        actual_prefix = prefix if prefix and text.startswith(prefix) else ""
        if len(body) <= inner_width:
            return actual_prefix + body.ljust(inner_width)
        loop = body + GAP
        idx = step % len(loop)
        doubled = loop + loop
        return actual_prefix + doubled[idx:idx + inner_width]


    def reader(proc):
        global latest
        for raw in proc.stdout:
            line = raw.strip()
            if not line:
                continue
            if line.startswith(","):
                line = line[1:]
            try:
                blocks = json.loads(line)
            except json.JSONDecodeError:
                continue
            with lock:
                latest = blocks
            ready.set()
        stop.set()


    def main():
        proc = subprocess.Popen(
            ["${pkgs.i3status}/bin/i3status"],
            stdout=subprocess.PIPE,
            text=True,
            bufsize=1,
        )

        def handle_signal(_signum, _frame):
            stop.set()

        signal.signal(signal.SIGTERM, handle_signal)
        signal.signal(signal.SIGINT, handle_signal)

        try:
            header = proc.stdout.readline()
            array_open = proc.stdout.readline()
            if not header or not array_open:
                return
            sys.stdout.write(header)
            sys.stdout.write(array_open)
            sys.stdout.flush()

            t = threading.Thread(target=reader, args=(proc,), daemon=True)
            t.start()

            ready.wait(timeout=5.0)
            step = 0
            first = True
            while not stop.is_set():
                with lock:
                    blocks = latest
                if blocks is not None:
                    out = []
                    for block in blocks:
                        b = dict(block)
                        name = b.get("name")
                        if name in TICKER_WIDTHS:
                            w = TICKER_WIDTHS[name]
                            prefix = "\uf1eb " if name == "wireless" else ""
                            b["full_text"] = scroll_text(
                                b.get("full_text", ""), w, step, prefix=prefix
                            )
                            b["min_width"] = "0" * w
                            b["align"] = "left"
                        out.append(b)
                    sep = "" if first else ","
                    sys.stdout.write(sep + json.dumps(out, ensure_ascii=False) + "\n")
                    sys.stdout.flush()
                    first = False
                    step += 1
                stop.wait(INTERVAL)
        except BrokenPipeError:
            pass
        finally:
            proc.terminate()
            try:
                proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                proc.kill()


    if __name__ == "__main__":
        main()
  '';
in
{
  programs.fish.shellAbbrs = {
    enix = "v ~/gh/y4suyuki/dotfiles/flake.nix";
    rnix = "make -C ~/gh/y4suyuki/dotfiles switch";
  };

  programs.emacs.package = pkgs.emacs-pgtk;
  services.emacs = {
    enable = true;
    client.enable = true;
  };
  systemd.user.sessionVariables = config.home.sessionVariables;
  systemd.user.services.emacs.Service.Environment = [
    "LSP_BRIDGE_PYTHON_COMMAND=${config.home.sessionVariables.LSP_BRIDGE_PYTHON_COMMAND}"
  ];

  programs.ghostty = {
    enable = true;
    enableFishIntegration = true;
  };

  services.mako.enable = true;

  # Syncthing (outbound-only laptop config: zero inbound firewall ports, no LAN broadcasts, no UPnP)
  services.syncthing = {
    enable = true;
    guiAddress = "127.0.0.1:8384";
    overrideDevices = false;
    overrideFolders = false;
    settings.options = {
      localAnnounceEnabled = false;
      natEnabled = false;
      globalAnnounceEnabled = true;
      relaysEnabled = true;
      urAccepted = -1;
    };
  };

  home.packages = with pkgs; [
    (google-chrome.override {
      commandLineArgs = [
        "--enable-wayland-ime"
        "--wayland-text-input-version=3"
      ];
    })
    (discord.override {
      disableUpdates = true;
      commandLineArgs = "--enable-wayland-ime --wayland-text-input-version=3";
    })
    i3status
    antigravity-ide
    antigravity-hub
    antigravity-cli
    pavucontrol
    playerctl
  ];

  xdg.configFile."i3status/config".text =
    applyReplacements "i3status/.config/i3status/config"
      (builtins.readFile ../../i3status/.config/i3status/config)
      [
        {
          from = "colors = true";
          to = ''
            output_format = "i3bar"
                    colors = true'';
        }
      ];

  xdg.configFile."sway/config".text =
    applyReplacements "sway/dot-config/sway/config"
      (builtins.readFile ../../sway/dot-config/sway/config)
      [
        {
          from = "output * bg /usr/share/backgrounds/sway/Sway_Wallpaper_Blue_1920x1080.png fill";
          to = "output * bg #1e1e2e solid_color";
        }
        {
          from = "font pango:monospace 18";
          to = "font pango:monospace ${toString barFontSize}";
        }
        {
          from = ''status_command exec "$HOME/.config/sway/status.sh"'';
          to = "status_command ${i3statusTicker}/bin/i3status-ticker";
        }
      ]
    + ''

      # NixOS laptop overrides
      input "type:touchpad" {
          dwt enabled
          tap enabled
          natural_scroll enabled
      }
    '';
  xdg.configFile."ghostty".source = ../../ghostty/dot-config/ghostty;
}
