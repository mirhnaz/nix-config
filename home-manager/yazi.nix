{
  config,
  lib,
  pkgs,
  ...
}:

# Terminal file manager (local + remote SFTP via VFS).
#
# Shared by every host (imported from common.nix). Omarchy does not touch
# ~/.config/yazi, so Home Manager can own it safely on both macOS and Linux.
# Theme is deliberately left unset so Yazi inherits the terminal's ANSI palette
# (Ghostty Doom One on macOS, active Omarchy theme on Linux).
#
# Remote SFTP hosts are NOT duplicated here: `yazi-sync-vfs` derives
# ~/.config/yazi/vfs.toml directly from each host's existing ~/.ssh/config via
# `ssh -G` (on HM activation and whenever ~/.ssh/config changes before `y`).
#
# Note: nixpkgs' `pkgs.yazi` already wraps jq, poppler-utils, 7zz,
# ffmpeg-headless, fd, ripgrep, fzf, zoxide, imagemagick, chafa, and resvg.
let
  # Uses the host's OpenSSH (`ssh -G`) rather than pkgs.openssh so macOS-only
  # options like `UseKeychain` in ~/.ssh/config parse cleanly.
  yaziSyncVfs = pkgs.writeShellScriptBin "yazi-sync-vfs" ''
    set -euo pipefail

    ssh_cfg="''${HOME}/.ssh/config"
    vfs_dir="''${XDG_CONFIG_HOME:-$HOME/.config}/yazi"
    vfs_cfg="''${vfs_dir}/vfs.toml"

    [ -r "$ssh_cfg" ] || exit 0
    if [ "''${1:-}" != "--force" ] && [ -f "$vfs_cfg" ] && [ "$vfs_cfg" -nt "$ssh_cfg" ]; then
      exit 0
    fi

    ssh_bin="$(command -v ssh || echo /usr/bin/ssh)"
    [ -x "$ssh_bin" ] || exit 0

    mkdir -p "$vfs_dir"
    tmp="$(mktemp "''${vfs_dir}/vfs.toml.XXXXXX")"
    trap 'rm -f -- "$tmp"' EXIT

    {
      echo "# Auto-generated from ~/.ssh/config by yazi-sync-vfs (home-manager/yazi.nix)."
      echo "# Edit ~/.ssh/config; this file refreshes automatically when running \`y\`."
    } > "$tmp"

    seen="|"
    while IFS= read -r line || [ -n "$line" ]; do
      line="''${line%%#*}"
      case "$line" in
        *[!$' \t']*) ;;
        *) continue ;;
      esac

      read -r key rest <<< "$line"
      case "''${key,,}" in
        host) ;;
        *) continue ;;
      esac

      for alias in $rest; do
        case "$alias" in
          *"*"*|*"?"*|!*) continue ;;
        esac

        # Yazi VFS domain names must be lowercase kebab-case, <= 20 chars.
        domain="''${alias,,}"
        if [ "''${#domain}" -gt 20 ] || [[ ! "$domain" =~ ^[a-z0-9-]+$ ]]; then
          continue
        fi

        case "$seen" in
          *"|''${domain}|"*) continue ;;
        esac
        seen="''${seen}''${domain}|"

        host=""
        user=""
        port="22"
        proxy=""
        key_file=""

        while IFS=' ' read -r k v; do
          case "$k" in
            hostname) host="$v" ;;
            user) user="$v" ;;
            port) port="$v" ;;
            proxycommand|proxyjump)
              if [ -n "$v" ] && [ "$v" != "none" ]; then
                proxy="$v"
              fi
              ;;
            identityfile)
              if [ -z "$key_file" ]; then
                expanded="''${v/#\~/$HOME}"
                if [ -r "$expanded" ]; then
                  key_file="$expanded"
                fi
              fi
              ;;
          esac
        done < <("$ssh_bin" -G "$alias" 2>/dev/null || true)

        # Skip ProxyCommand/ProxyJump hosts (Yazi SFTP speaks direct TCP) and git-only remotes.
        [ -n "$proxy" ] && continue
        [ "$user" = "git" ] && continue
        [ -n "$host" ] && [ -n "$user" ] || continue

        {
          echo ""
          echo "[sftp.''${domain}]"
          printf 'host = "%s"\n' "$host"
          printf 'user = "%s"\n' "$user"
          printf 'port = %s\n' "$port"
          if [ -n "$key_file" ]; then
            printf 'key_file = "%s"\n' "$key_file"
          fi
        } >> "$tmp"
      done
    done < "$ssh_cfg"

    chmod 600 "$tmp"
    mv -f -- "$tmp" "$vfs_cfg"
    trap - EXIT
  '';

  # Wrap Yazi's built-in graphic/media previewers and preloaders so they start
  # disabled by default (keeping folder, text, code, and archive previews on)
  # and can be toggled on/off at runtime with `M`.
  mediaPreviewRules = [
    {
      mime = "image/{avif,hei?,jxl}";
      run = "media-preview magick";
    }
    {
      mime = "image/svg+xml";
      run = "media-preview svg";
    }
    {
      mime = "image/*";
      run = "media-preview image";
    }
    {
      mime = "video/*";
      run = "media-preview video";
    }
    {
      mime = "application/pdf";
      run = "media-preview pdf";
    }
    {
      mime = "font/*";
      run = "media-preview font";
    }
    {
      mime = "application/ms-opentype";
      run = "media-preview font";
    }
  ];
in
{
  home.packages = [ yaziSyncVfs ];

  programs.yazi = {
    enable = true;

    # Explicit because common.nix pins home.stateVersion = "23.05" (HM defaults
    # to "yy" for stateVersion < 26.05).
    shellWrapperName = "y";

    # Managed explicitly below (Fish + Omarchy bash) so the `y` wrapper refreshes
    # ~/.config/yazi/vfs.toml from ~/.ssh/config before launching Yazi.
    enableFishIntegration = false;

    settings = {
      mgr = {
        show_hidden = true;
        sort_dir_first = true;
        linemode = "size";
      };

      plugin = {
        # Run git.yazi status badges on files and directories.
        prepend_fetchers = [
          {
            group = "git";
            url = "*";
            run = "git";
          }
          {
            group = "git";
            url = "*/";
            run = "git";
          }
        ];

        # Gate graphic/media previews and background preloaders behind `M` toggle.
        prepend_previewers = mediaPreviewRules;
        prepend_preloaders = mediaPreviewRules;
      };
    };

    keymap = {
      mgr.prepend_keymap = [
        {
          on = "l";
          run = "plugin smart-enter";
          desc = "Enter the child directory, or open the file";
        }
        {
          on = "T";
          run = "plugin toggle-pane max-preview";
          desc = "Maximize or restore the preview pane";
        }
        {
          on = "M";
          run = "plugin media-preview";
          desc = "Toggle media previews on/off";
        }
      ];
    };

    plugins = {
      git = {
        package = pkgs.yaziPlugins.git;
        setup = true;
      };
      media-preview = {
        package = pkgs.writeTextDir "main.lua" (builtins.readFile ./yazi-media-preview.lua);
      };
      smart-enter = {
        package = pkgs.yaziPlugins.smart-enter;
      };
      toggle-pane = {
        package = pkgs.yaziPlugins.toggle-pane;
      };
    };
  };

  # Sync ~/.config/yazi/vfs.toml from ~/.ssh/config during activation so
  # `yazi sftp://<host>` works immediately without running `y` first.
  home.activation.syncYaziVfs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${yaziSyncVfs}/bin/yazi-sync-vfs --force
  '';

  # Fish `y` wrapper (cwd-on-exit + fast ~/.ssh/config -> vfs.toml sync).
  programs.fish.functions.${config.programs.yazi.shellWrapperName} = ''
    yazi-sync-vfs
    set -l tmp (mktemp -t "yazi-cwd.XXXXX")
    command yazi $argv --cwd-file="$tmp"
    if read cwd < "$tmp"; and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
      builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
  '';

  # Counterpart of the `y` wrapper for Omarchy's bash, which Home Manager does
  # not manage. Sourced from ~/.config/hm/bashrc.sh (aliases.nix).
  xdg.configFile."hm/yazi.sh" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    text = ''
      # Generated by Home Manager from home-manager/yazi.nix.
      function ${config.programs.yazi.shellWrapperName}() {
        yazi-sync-vfs
        local tmp="$(mktemp -t "yazi-cwd.XXXXX")"
        command yazi "$@" --cwd-file="$tmp"
        if cwd="$(<"$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
          builtin cd -- "$cwd"
        fi
        rm -f -- "$tmp"
      }
    '';
  };
}
