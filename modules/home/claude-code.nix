{ lib, ... }:

{
  home.activation.linkClaudeCodeInstructions =
    import ./link-agent-instructions.nix lib
      ".claude/CLAUDE.md";
}
