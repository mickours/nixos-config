{
  config,
  lib,
  pkgs,
  modulesPath,
  inputs,
  ...
}:
let
  pkgs_lists = import ../config/my_pkgs_list.nix {
    inherit pkgs;
    dotfiles = inputs.my_dotfiles;
    adrienPkgs = inputs.adrien_config.packages;
  };
  cfg = config.environments.mickours.common;
in
with lib;
{
  options.environments.mickours.common = {
    enable = mkEnableOption "common";
    keyFiles = mkOption {
      type = types.listOf types.path;
      default = [ ];
      example = [ ];
      description = ''
        The list of Ssh keys allowed to log.
      '';
    };
  };

  config = mkIf config.environments.mickours.common.enable {
    environment.systemPackages = pkgs_lists.common;

    # use NeoVim by default
    environment.sessionVariables.EDITOR = "hx";
    environment.sessionVariables.VISUAL = "hx";
    environment.shellAliases = {
      "vim" = "hx";
      "v" = "hx";
      # Drop the NixOS default ls aliases: they are defined after grml has
      # loaded ~/.zshrc.local and would override the eza aliases from dotfiles
      "l" = null;
      "ll" = null;
      "ls" = null;
    };

    # Keyboard and locale support
    console.keyMap = "fr";
    i18n = {
      defaultLocale = "en_US.UTF-8";
      extraLocaleSettings = {
        LC_MESSAGES = "en_US.UTF-8";
        LC_TIME = "fr_FR.UTF-8";
      };
      inputMethod.ibus.engines = with pkgs.ibus-engines; [ typing-booster ];
    };

    programs = {
      # Enable system wide zsh and ssh agent
      zsh.enable = true;
      # grml sources ~/.zshrc.local (from the dotfiles repo) and the user's
      # prompt config lives in ~/.p10k.zsh (also from the dotfiles repo).
      # On non-NixOS hosts the dotfiles' zshrc.local loads both itself.
      zsh.interactiveShellInit = ''
        source ${pkgs.grml-zsh-config}/etc/zsh/zshrc
        source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme
        [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
      '';
      zsh.promptInit = ""; # otherwise it'll override the grml prompt
      # Default is 2000: any shell not loading ~/.zshrc.local would truncate
      # the history file to that size when saving
      zsh.histSize = 1000000;
      gnupg.agent.enable = true;
      # fzf key bindings (ctrl-r, ctrl-t, alt-c) and ** completion
      fzf.keybindings = true;
      fzf.fuzzyCompletion = true;

      bash = {
        completion.enable = true;
        # Make shell history shared and saved at each command
        interactiveShellInit = ''
          shopt -s histappend
          PROMPT_COMMAND="history -n; history -a"
          unset HISTFILESIZE
          HISTSIZE=5000
        '';
      };
      # NOTE: Disabled because we use nix-index instead and they are mutually exclusive
      # Whether interactive shells should show which Nix package (if any)
      # provides a missing command.
      # command-not-found.enable = true;
      nix-index = {
        enable = true;
        enableBashIntegration = true;
        enableZshIntegration = true;
      };

    };

    # Make sudo funnier!
    #security.sudo.extraConfig = ''
    #    Defaults   insults
    #'';
    nixpkgs.config.packageOverrides = pkgs: {
      sudo = pkgs.sudo.override { withInsults = true; };
    };

    # Get ctrl+arrows works in nix-shell bash
    environment.etc."inputrc".text = builtins.readFile (modulesPath + "/programs/bash/inputrc") + ''
      "\e[A": history-search-backward
      "\e[B": history-search-forward
      set completion-ignore-case on
    '';

    # Avoid journald to store GigaBytes of logs
    services.journald.extraConfig = ''
      SystemMaxUse=1G
    '';

    # Alernate DNS resolution server to avoid French website blocking
    networking.nameservers = [
      "1.1.1.1"
      "9.9.9.9"
    ];

    # Allow usage of not wrapped binaries
    programs.nix-ld.enable = true;

    programs.nix-ld.libraries = with pkgs; [
      stdenv.cc.cc
      zlib
      openssl
    ];

    # Add my user
    users.extraUsers.mmercier = {
      description = "Michael Mercier";
      isNormalUser = true;
      extraGroups = [ "wheel" ];
      shell = pkgs.zsh;
      openssh.authorizedKeys.keyFiles = cfg.keyFiles;
    };
  };
}
