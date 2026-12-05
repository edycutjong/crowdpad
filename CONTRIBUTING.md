# Contributing to Crowdpad

Thanks for looking. This is a hackathon project, so the bar is simple: every change keeps the tests green and does not make a claim the repo cannot back with a file.

## Set up

You need Go (1.25 or newer) and `gno` built from gnolang/gno at commit `296f29ac3`, the commit the Onyx testnet runs. The README's "Getting Started" section has the exact steps. Point `GNOROOT` at that checkout.

## Run the checks CI runs

```sh
scripts/test.sh            # gno test + gno lint + go test (mirror of p/chip8) + realm filetests
python3 scripts/measure.py --check   # the /gas page matches its receipts
scripts/render-budget.sh   # every page within its size and gas budget
scripts/mutate.sh          # mutation check: each seeded bug must make a test fail
scripts/conformance.sh     # third-party oracles, ROMs, golden filetests
gitleaks git . --redact    # no secrets in history
```

## Rules

- **Package `p/chip8` stays pure** and importable. No realm state, no chain calls.
- **Deployed bytes are frozen.** Do not edit a deployed version. Add a new versioned path and record it.
- **No invented numbers.** Gas, fees, test counts and timings must come from a receipt or a test log under `evidence/`. If you change code that a number depends on, regenerate it.
- **ROMs** must be original, or carry an explicit permissive licence, recorded in the registry's licence field (the registry requires the field but does not validate its value). No classic commercial ROMs.
- **Tests with the change.** A new opcode behaviour, quirk or realm function needs a table case or filetest in the same pull request.
- **Small commits** with a message that says what changed and why.

## Pull requests

1. Fork, branch from `main`.
2. Run the checks above.
3. Open the pull request and fill in the template.

By contributing you agree your work is released under the [MIT License](LICENSE).
