{
  pkgs,
  lib,
  config,
  ...
}:
let
  cfg = config.programs.direnv-instant;

  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    optionalString
    ;

  inherit (lib.types)
    int
    listOf
    nullOr
    package
    str
    ;
in
{
  options.programs.direnv-instant = {
    enable = mkEnableOption "non-blocking direnv integration daemon with tmux support";
    package = mkOption {
      type = package;
      default = pkgs.callPackage ./default.nix { };
      defaultText = lib.literalExpression "pkgs.callPackage ./default.nix { }";
      description = "The direnv-instant package to use.";
    };
    finalPackage = mkOption {
      description = "Resulting direnv-instant package";
      type = package;
      readOnly = true;
      visible = false;
    };

    enableBashIntegration = mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to enable Bash integration.";
    };

    enableZshIntegration = mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to enable Zsh integration.";
    };

    enableFishIntegration = mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to enable Fish integration.";
    };

    settings = {
      use_cache = (mkEnableOption "cached environment loading for instant prompts") // {
        default = true;
      };
      mux_delay = mkOption {
        description = "Delay in seconds before spawning multiplexer pane";
        type = int;
        default = 4;
        example = 1;
      };
      kitty_launch_args = mkOption {
        description = "Arguments passed to kitty launch before the watch command";
        type = listOf str;
        default = [
          "--location"
          "vsplit"
          "--keep-focus"
          "--self"
        ];
        example = [
          "--location"
          "hsplit"
          "--keep-focus"
          "--self"
        ];
      };
      debug_log = mkOption {
        description = "Path to debug log for daemon output";
        type = nullOr str;
        default = null;
        example = "/tmp/direnv-instant.log";
      };
    };
  };

  config =
    let
      finalPackage =
        pkgs.runCommand "direnv-instant-wrapped"
          {
            nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
            inherit (cfg.package) meta;
          }
          ''
            mkdir -p $out/bin
            makeWrapper ${cfg.package}/bin/direnv-instant $out/bin/direnv-instant \
              --set-default DIRENV_INSTANT_USE_CACHE ${if cfg.settings.use_cache then "1" else "0"} \
              --set-default DIRENV_INSTANT_MUX_DELAY ${builtins.toString cfg.settings.mux_delay} \
              --set-default DIRENV_INSTANT_KITTY_LAUNCH_ARGS ${lib.escapeShellArg (lib.concatStringsSep "\n" cfg.settings.kitty_launch_args)} \
              ${optionalString (
                cfg.settings.debug_log != null
              ) "--set-default DIRENV_INSTANT_DEBUG_LOG '${cfg.settings.debug_log}'"}
          '';
    in
    mkIf cfg.enable {
      programs.direnv-instant = { inherit finalPackage; };
      programs.direnv = {
        enable = lib.mkDefault true;
        # direnv and direnv-instant have mutually exclusive hooks
        enableBashIntegration = lib.mkIf cfg.enableBashIntegration (lib.mkForce false);
        enableZshIntegration = lib.mkIf cfg.enableZshIntegration (lib.mkForce false);
        enableFishIntegration = lib.mkIf cfg.enableFishIntegration (lib.mkForce false);
      };

      environment.systemPackages = [ finalPackage ];

      programs.bash.interactiveShellInit = mkIf cfg.enableBashIntegration ''
        eval "$(direnv-instant hook bash)"
      '';

      programs.zsh.interactiveShellInit = mkIf cfg.enableZshIntegration ''
        eval "$(direnv-instant hook zsh)"
      '';

      programs.fish.interactiveShellInit = mkIf cfg.enableFishIntegration ''
        direnv-instant hook fish | source
      '';
    };
}
