# Package paths of a deploy channel, in ONE place (sourced by every deploy, seed and rehearsal script):
#   crowdpad_paths <channel>   sets PPATH (chip8), RPATH (realm), RURL (realm's gnoweb path)
#   final: gno.land/p/nym-crowdpad001/chip8/v0        gno.land/r/nym-crowdpad001/crowdpad/v1
#   devN:  gno.land/p/nym-crowdpad001/devN/chip8/v0   gno.land/r/nym-crowdpad001/devN/crowdpad/v1
# (gno requires the package name to equal the path element before a vN suffix, so a rehearsal gets a devN prefix.)
CROWDPAD_NS=nym-crowdpad001
CROWDPAD_DEPLOYER=g187uq7s9g4npp5v8kx0x2dtzzw8c0ay0jjmj0eg   # = const deployer in r/crowdpad/crowdpad.gno
CROWDPAD_PLAYER2=g1jzpsk0dusuwyy2hfv4p6nln6yedg3x9c7af2sn    # the team's second key (crowdpad-player2)
crowdpad_paths() {
  case "${1:-}" in
    final) PPATH=gno.land/p/$CROWDPAD_NS/chip8/v0; RPATH=gno.land/r/$CROWDPAD_NS/crowdpad/v1 ;;
    dev[0-9]|dev[0-9][0-9]) PPATH=gno.land/p/$CROWDPAD_NS/$1/chip8/v0; RPATH=gno.land/r/$CROWDPAD_NS/$1/crowdpad/v1 ;;
    *) echo "channel must be devN (N = 0-99) or final, got '${1:-}'" >&2; return 2 ;;
  esac
  RURL=${RPATH#gno.land}
}
