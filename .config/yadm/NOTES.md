# Machine setup notes

`yadm clone`, then `yadm bootstrap` (`~/.config/yadm/bootstrap`) installs the Brewfiles, makes an SSH key and sets fish.

## To nix-ify later

- SSH key: made by bootstrap if missing (`~/.ssh/id_ed25519`, ed25519, no passphrase), never in the repo. Its public
  half is trusted by the augo-dash stopgap server (Hetzner); a new machine's key must be added there.
- hcloud (Hetzner Cloud CLI) is in the Brewfile; no saved context: the API token is used once and deleted.

## Vendored Claude skills

`~/.claude/skills/{handoff,grill-me,grilling,wait-what}` are copied unchanged from
[mattpocock/skills](https://github.com/mattpocock/skills) (`skills/productivity/`, MIT, licence beside them) at commit
`665a2d04a818b88e57e5f535f958794134857c25`. `grill-me` only calls `grilling`, so they go together. To update, copy
each `SKILL.md` again from a newer commit and change the hash here.
