## What and why

<!-- One or two sentences. -->

## Checklist

- [ ] `scripts/test.sh` passes (gno test, gno lint, go test, realm filetests)
- [ ] `python3 scripts/measure.py --check` passes if gas or storage code changed
- [ ] New behaviour has a table case or filetest
- [ ] Any number I added or changed comes from a file under `evidence/` (link it)
- [ ] No deployed version was edited; a changed realm gets a new versioned path
- [ ] No secrets, keys or private notes in the diff
