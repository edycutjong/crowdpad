# Security Policy

Crowdpad is a CHIP-8 emulator that runs inside the Gno.land VM (`p/chip8`, `r/crowdpad`), built for the Gnome Tavern hackathon. It is testnet-only software. Nothing here holds real funds.

## Supported versions

Only the current `main` branch and the realm paths it names in the README are supported. Deployed Gno realms are immutable. A fix ships as a new versioned path (for example `crowdpad/v2`), not as an edit to the old one.

## Reporting a vulnerability

Please do not open a public issue for a vulnerability.

1. Use GitHub's private advisory form: **Security → Report a vulnerability** on this repository.
2. Include the realm path or file, the call or input that triggers it, and what you expected instead. A failing `gno test` filetest is the best report.

This is a hackathon project with a small team. We aim to acknowledge a report within 3 days and say what we will do about it within 7.

## In scope

- A way for one player to press, run, reset or overwrite another player's private machine (the owner gate in `r/crowdpad`). The shared arcade machine is open to everyone by design, and machine pages are public.
- A way to make a `Render` route exceed its gas or size budget (`scripts/render-budget.sh` measures this).
- A way to bypass the per-address upload limit, the cooldown or the machine cap.
- A divergence between `p/chip8` and its documented quirk profiles that the conformance suite does not catch.
- Secrets committed to the repository history (CI runs a full-history gitleaks scan).

## Out of scope

- Denial of service against the Onyx testnet itself, the public RPC or the faucet.
- Issues in upstream Gno, `gnodev`, `gnokey` or Adena. Report those to their own projects.
- Anything that needs a private key you were not given.
