{ self, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      treefmt = pkgs.treefmt.withConfig {
        runtimeInputs = [
          pkgs.nixfmt
          pkgs.ruff
          pkgs.rustfmt
        ];
        settings.formatter = {
          nixfmt = {
            command = "nixfmt";
            includes = [ "*.nix" ];
          };
          ruff-check = {
            command = "ruff";
            options = [
              "check"
              "--fix"
            ];
            includes = [ "*.py" ];
          };
          ruff-format = {
            command = "ruff";
            options = [ "format" ];
            includes = [ "*.py" ];
          };
          rustfmt = {
            command = "rustfmt";
            options = [
              "--config"
              "skip_children=true"
              "--edition"
              "2024"
            ];
            includes = [ "*.rs" ];
          };
        };
      };
    in
    {
      formatter = treefmt;
      checks.treefmt = treefmt.check self;
    };
}
