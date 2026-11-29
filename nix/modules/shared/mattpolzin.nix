{
  lib,
  pkgs,
  neovimApp,
  config,
  ...
}:
let
  commonDirectFileSources = (import ../../common-home-files.nix) // neovimApp.homeManagerConfigs;
  directFileSources =
    commonDirectFileSources
    // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux (import ../../linux-home-files.nix);
in
{
  editorconfig = {
    enable = true;
    settings = {
      "*" = {
        indent_style = "space";
        indent_size = 2;
      };
    };
  };

  home.stateVersion = "26.05";

  # programs to manage configs for:
  programs.neovim = {
    enable = true;
    inherit (neovimApp) package plugins extraLuaPackages;
    extraConfig = neovimApp.homeManagerExtraConfig;
  };

  programs.git = {
    enable = true;
    lfs.enable = lib.mkDefault true;

    settings = {
      user.name = "Mathew Polzin";
      init = {
        defaultBranch = "main";
      };
      rerere.enabled = true;
      core.excludesFile = "${config.home.homeDirectory}/${config.home.file.".git_excludes".target}";
    };
  };

  # additional configs to manage:
  home.file = directFileSources;

  targets = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin { darwin.search = "DuckDuckGo"; };
}
