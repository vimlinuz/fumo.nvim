{
  projectRootFile = "flake.nix";
  programs = {
    clang-format.enable = true;
    nixfmt.enable = true;
    stylua.enable = true;
    prettier.enable = true;
  };
  settings.global.excludes = [
    "flake.lock"
    "skills-lock.json"
    ".agents/skills/find-skills/**"
    ".agents/skills/git-commit/**"
    ".codex/skills/find-skills/**"
    ".codex/skills/git-commit/**"
    ".direnv/**"
    "vendor/**"
    "result*"
    "dist/**"
    ".env*"
    "secrets/**"
  ];
}
