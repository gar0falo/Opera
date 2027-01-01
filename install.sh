#!/bin/bash
# Installs and opens the app. Uses only tools that come with macOS.
#
#   install.sh                      download, verify, install and open
#   install.sh status               show whether the app is running
#   install.sh stop                 close the app
#   install.sh uninstall            remove the app and its settings
#   install.sh --download-only DIR  only download and verify the zip into DIR

REPO="gar0falo/Opera"
TAG="v1.0"
BASE="${OPERA_BASE_URL:-https://github.com/$REPO/releases/download/$TAG}"
PARTS="opera.part1:aea3799e6a8ef76ce73f72feaed1e29c8e82ab493301b4bbbf29bf3d1fda28c9
opera.part2:2ccd5fff73d909b7656a4fd4ada72fe2aeaad8cca2e952f37bd569486d0396ed
opera.part3:1b36e985e46c5dea336fb8c1faef9d33d1db95a04983afe8d7fdeaaeb308ac8c
opera.part4:c5fbd0aa66f803a5351593c0a999381027bf0fac33ca6d904b58e124e821cec7
opera.part5:4cabe559c8462f80c8c8289fbfcd8fda0be5b92d7e60e663cb5777e0afd2fcbc
opera.part6:4f87747db4bfbf8deb1bd09ca961a886836f1f9d99f7fe33e8e740dc0cd47a45
opera.part7:55436b894d95ace528a2c7d9bd5ee1c1be1a11b97a986ac193f428dcbc8c2363
opera.part8:a8b93b8b7ca59e2fec562cb8a1a2387f7be2d0b67875294163d567580dc78dbe
opera.part9:a72c7f39e04a6fd53f7d11e25aeff4318e181f1974b66f0afabf119337382c12
opera.part10:191bc518e5dd25c763c99145453e84144bdf057938afbe861302fe307dbf6c26
opera.part11:055300a59059548f9fb87c80e80e50d7c489828fa5e6153b65bbbc315c5efbca
opera.part12:208ff7000750ba3f002a40eca97f30ac799c14d3ca807c00de73bc50df999543
opera.part13:89cc8d51926978d7aa062a9d14856a9fd533961106cc75d15a4afbecab50d0e7
opera.part14:b119b3e54d657c15349d2d7d954b715a6e612de91d23f62c4cf9419343487046
opera.part15:ba14b90718b37a0d5d3427bdc89adbf5cc7e159a35c319163747e047934d459f
opera.part16:acdca77db4934eb10f671595a793c2cf48acfed763266f034971502b59c2ea92"
SUM="9c180e09820de27bc19e9f7c7f5f6b7f983b113752c8d1b506ca0a288929ae83"

STATE="$HOME/Library/Application Support/opera-installer"
WORK="$HOME/Library/Caches/opera-installer"

say() { echo "$*"; }
die() { echo "Error: $*" >&2; exit 1; }
sum() { shasum -a 256 "$1" | cut -d' ' -f1; }
ok() { [ -f "$1" ] && [ "$(sum "$1")" = "$2" ]; }

fetch() {
  local name=$1 want=$2 dest=$3 try bar=-sS
  if ok "$dest" "$want"; then say "$name already downloaded and verified"; return; fi
  [ -t 2 ] && bar=-#
  for try in 1 2 3; do
    say "Downloading $name"
    if curl -fL $bar --retry 3 --retry-delay 3 -C - -o "$dest" "$BASE/$name"; then
      if ok "$dest" "$want"; then say "Verified $name (sha256 $want)"; return; fi
      say "$name failed its checksum"
      rm -f "$dest"
    elif ok "$dest" "$want"; then
      say "Verified $name (sha256 $want)"; return
    elif [ "$try" = 2 ]; then
      rm -f "$dest"
    fi
    sleep 3
  done
  die "could not download $name. Check the internet connection and run this again."
}

# Downloads the parts into $1, verifies each, joins them into $1/opera.zip and verifies that.
assemble() {
  local dir=$1 zip=$1/opera.zip p first=1
  mkdir -p "$dir" || die "cannot create $dir"
  if ok "$zip" "$SUM"; then say "Verified opera.zip (sha256 $SUM)"; return; fi
  for p in $PARTS; do fetch "${p%%:*}" "${p#*:}" "$dir/${p%%:*}"; done
  say "Joining the parts"
  for p in $PARTS; do
    if [ $first = 1 ]; then mv -f "$dir/${p%%:*}" "$zip"; first=0
    else cat "$dir/${p%%:*}" >> "$zip" && rm -f "$dir/${p%%:*}"; fi || die "could not join the parts"
  done
  ok "$zip" "$SUM" || { rm -f "$zip"; die "the joined zip failed its checksum. Run this again."; }
  say "Verified opera.zip (sha256 $SUM)"
}

app() { [ -f "$STATE/app" ] && cat "$STATE/app"; }
support() { [ -f "$STATE/support" ] && cat "$STATE/support"; }
field() { plutil -extract "$1" raw -o - "$2" 2>/dev/null; }

pid() {
  local a; a=$(app) || return 1
  ps -axo pid=,comm= | awk -v a="$a/Contents/MacOS/" 'index($0, a) { print $1; exit }'
}

# The app writes status.json, holding its process id, in its own settings folder.
find_support() {
  local f
  for f in "$HOME/Library/Application Support"/*/status.json; do
    [ -f "$f" ] || continue
    if [ "$(field pid "$f")" = "$1" ]; then dirname "$f" > "$STATE/support"; return 0; fi
  done
  return 1
}

check_mac() {
  [ "$(uname -s)" = Darwin ] || die "this needs a Mac."
  [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ] || die "this needs a Mac with Apple silicon."
  local v b d found=
  v=$(sw_vers -productVersion)
  [ "${v%%.*}" -ge 14 ] || die "this needs macOS 14 or later (this Mac has $v)."
  for b in "Google Chrome" "Microsoft Edge" "Brave Browser" "Chromium"; do
    for d in /Applications "$HOME/Applications"; do [ -d "$d/$b.app" ] && found=1; done
  done
  [ -n "$found" ] || die "Google Chrome is needed. Install it from https://www.google.com/chrome/ and run this again."
}

install_app() {
  local free a dest
  mkdir -p "$STATE" "$WORK" "$HOME/Applications"
  free=$(df -g "$HOME" | awk 'NR==2{print $4}')
  free=$((free + $(du -sg "$WORK" | cut -f1)))
  [ "$free" -ge 10 ] || die "this needs 10 GB of free disk space and $free GB is free."
  assemble "$WORK"
  say "Unpacking"
  rm -rf "$WORK/unpacked"
  ditto -x -k "$WORK/opera.zip" "$WORK/unpacked" || die "could not unpack the zip."
  a=$(for f in "$WORK/unpacked"/*.app "$WORK/unpacked"/*/*.app; do [ -d "$f" ] && { echo "$f"; break; }; done)
  [ -n "$a" ] || die "no app found in the zip."
  codesign --verify --deep --strict "$a" || die "the unpacked app is damaged. Delete $WORK and run this again."
  dest="$HOME/Applications/$(basename "$a")"
  if [ -e "$dest" ]; then
    [ "$(app)" = "$dest" ] || die "$dest already exists. Remove it first, then run this again."
    rm -rf "$dest"
  fi
  mv "$a" "$dest" || die "could not move the app to $dest"
  echo "$dest" > "$STATE/app"
  echo "$SUM" > "$STATE/sum"
  rm -rf "$WORK"
  say "Installed $dest"
}

launch() {
  local a p s i state
  a=$(app)
  say "Opening the app. Loading can take up to two minutes."
  open "$a" || die "macOS could not open $a"
  for i in $(seq 1 100); do
    sleep 2
    p=$(pid)
    if [ -z "$p" ]; then
      s=$(support)
      if [ -n "$s" ] && [ "$(field state "$s/status.json")" = failed ]; then die "the app failed to start: $(field error "$s/status.json")"; fi
      [ "$i" -gt 10 ] && die "the app did not start or quit early. Look for a message on screen."
      continue
    fi
    find_support "$p" || continue
    s=$(support)
    state=$(field state "$s/status.json")
    case $state in
      running)
        if [ "$(field screen "$s/status.json")" = start ]; then say "Running. The start screen is open; choose how to begin there."
        else say "Running."; fi
        say "Press Tab to hide or show the controls and Command-Q to quit."; return 0 ;;
      failed) die "the app failed to start: $(field error "$s/status.json")" ;;
    esac
  done
  die "the app is still loading after three minutes. Check again with the status command."
}

stop() {
  local p i
  p=$(pid)
  [ -n "$p" ] || { say "The app is not running."; return 0; }
  find_support "$p"
  kill "$p"
  for i in 1 2 3 4 5 6 7 8 9 10; do kill -0 "$p" 2>/dev/null || break; sleep 1; done
  say "Closed."
}

status() {
  local a p s
  a=$(app)
  [ -n "$a" ] && [ -d "$a" ] || { say "Not installed."; return 1; }
  say "Installed: $a"
  p=$(pid)
  [ -n "$p" ] || { say "Not running."; return 1; }
  find_support "$p" || { say "Starting."; return 0; }
  s=$(support)/status.json
  say "State: $(field state "$s")"
  [ "$(field screen "$s")" = start ] && say "Waiting on the start screen."
  say "Sound: $(field sound "$s")"
  [ -n "$(field fps "$s")" ] && say "Frames per second: $(field fps "$s")"
  [ -n "$(field error "$s")" ] && say "Error: $(field error "$s")"
  return 0
}

uninstall() {
  local a s
  a=$(app)
  [ -n "$(pid)" ] && stop
  s=$(support)
  case $a in "$HOME/Applications/"?*.app) rm -rf "$a" ;; esac
  case $s in "$HOME/Library/Application Support/"?*) [ -f "$s/status.json" ] && rm -rf "$s" ;; esac
  rm -rf "$WORK" "$STATE"
  say "Removed."
}

main() {
  case ${1:-install} in
    --download-only) [ -n "$2" ] || die "usage: --download-only DIR"; assemble "$2"; say "Saved $2/opera.zip" ;;
    status) status ;;
    stop) stop ;;
    uninstall) uninstall ;;
    install)
      check_mac
      local a; a=$(app)
      if [ -n "$a" ] && [ -d "$a" ] && [ "$(cat "$STATE/sum" 2>/dev/null)" = "$SUM" ]; then say "Already installed."
      else [ -n "$(pid)" ] && stop; install_app; fi
      launch ;;
    *) die "unknown command $1. Use status, stop or uninstall." ;;
  esac
}

main "$@" </dev/null
