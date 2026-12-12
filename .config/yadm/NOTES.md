# Machine setup notes

`yadm clone`, then `yadm bootstrap` (`~/.config/yadm/bootstrap`) installs the Brewfiles, makes an SSH key and sets fish.

## To nix-ify later

- SSH key: made by bootstrap if missing (`~/.ssh/id_ed25519`, ed25519, no passphrase), never in the repo. Its public
  half is trusted by the augo-dash stopgap server (Hetzner); a new machine's key must be added there.
- hcloud (Hetzner Cloud CLI) is in the Brewfile; no saved context: the API token is used once and deleted.
