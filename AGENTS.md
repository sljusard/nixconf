# AGENTS.md

## File access: repository only

Do NOT read, search, list or open any file or directory outside this
repository. This rule is strict and has no exceptions unless
the user explicitly grants one in a specific prompt.

A permission applies only to the prompt that grants it. It does not carry
over to later prompts in the same conversation: ask again every time.

This includes, but is not limited to:

- `/nix/store`, including nixpkgs and flake input sources
- `/etc/nixos`, `/run/current-system` and other system profiles
- dotfiles and anything else under `$HOME`
- system paths such as `/etc`, `/usr`, `/var` (including service state under `/var/lib`)
- live system state: `journalctl`, `systemctl status`, `podman`, logs

It applies to every tool: Read, Grep/Glob, and shell commands such as `cat`,
`find`, `grep`, `ls`, `head`, as well as scripts that read those files.
It also applies to subagents.

Running `nix` commands on this flake (`nix eval`, `nix build`, `nix flake check`)
is allowed, as long as they are not used to dump files from outside the repository.

If answering a question needs something outside the repository (for example
the source of a NixOS module in nixpkgs), ask the user first, even if access was
granted in an earlier prompt, or answer from general
knowledge and say that it was not checked against the pinned nixpkgs.

## Code comments

Do not write excessive comments. Add a comment only when it explains something
the code cannot say itself: a non-obvious reason, a workaround, or a gotcha.

- Do not restate what the code does (`# enable openssh`, `# set the hostname`).
- Do not add comments describing a change you made (`# added for X`, `# fixed`).
- Prefer a clear option/attribute name over a comment.
- Keep necessary comments to one short line where possible.
- Follow the style of the user-created existing comments.

## Splitting changes into separate commits

When a task involves several independent fixes or changes, do them one at a
time so that each becomes its own commit.

- Finish one change, then stop and wait for the user to review and commit it
  before starting the next.
- Keep commits short and focused. Do not produce huge chunks of changes in
  one commit: if a change grows large, split it into smaller steps that each
  make sense on their own.
- Do not mix unrelated changes in one commit (for example a new feature
  module and an unrelated package change on a host).
- Use Conventional Commits messages matching the existing history; the scope
  is the module or host name (`feat(niri): ...`, `fix(sftpgo): ...`,
  `chore(ecoserver): ...`, `refactor: ...`).
- Do not commit, push or tag unless the user asks.
