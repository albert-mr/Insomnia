#!/bin/bash
# Fork sync (albert-mr): put `always-on` on top of upstream main, test,
# push, and notify. Never installs: install.sh needs your password.
# Run daily by ~/Library/LaunchAgents/com.albert-mr.insomnia-sync.plist.
set -u
cd "$(dirname "$0")" || exit 1
LOG="$HOME/Library/Logs/Insomnia/fork-sync.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
echo "--- $(date)"
notify() { echo "$1"; /usr/bin/osascript -e "display notification \"$1\" with title \"Insomnia fork\""; }

git fetch -q upstream || { echo "fetch failed"; exit 0; }
[ -z "$(git status --porcelain)" ] || { notify "Local changes in ~/projects/insomnia, sync skipped"; exit 0; }
git checkout -q always-on || exit 1
git merge-base --is-ancestor upstream/main HEAD && { echo "up to date"; exit 0; }

old=$(git rev-parse HEAD)
if ! git rebase -q upstream/main; then
  git rebase --abort
  notify "Upstream conflicts with the on/off patch, needs a manual fix"
  exit 1
fi
# Build only: the test suite opens real menus and popovers on screen.
if ! swift build -c release >/dev/null 2>&1; then
  git reset -q --hard "$old"   # retry (and notify again) tomorrow
  notify "Upstream update does not build with the patch, not applied"
  exit 1
fi
git push -q -f origin always-on && git push -q origin upstream/main:main
notify "New Insomnia ready. Install: ~/projects/insomnia/scripts/install.sh"
