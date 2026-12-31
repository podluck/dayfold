#!/bin/sh
# Keep checks active when switching to an older tag.
set -eu
cd "$(git rev-parse --show-toplevel)"
hooks="$(git rev-parse --absolute-git-dir)/dayfold-hooks"
current=$(git config --get core.hooksPath || true)
case "$current" in
    ""|"$hooks") ;;
    *) echo "An existing hook directory needs manual integration." >&2; exit 1 ;;
esac
for event in pre-commit pre-push; do
    if test -x "$(git rev-parse --git-dir)/hooks/$event"; then
        echo "Existing $event hook needs manual integration." >&2
        exit 1
    fi
    test -x ".githooks/$event"
done
test -z "$(git config --get alias.dayfold-commit || true)" ||
    test "$(git config --get alias.dayfold-commit)" = '!TZ=UTC git commit' ||
    { echo "Existing dayfold-commit alias needs manual integration." >&2; exit 1; }
python3 -B scripts/privacy.py history
mkdir -p "$hooks"
cp .githooks/pre-commit .githooks/pre-push scripts/privacy.py "$hooks/"
git config --local core.hooksPath "$hooks"
git config --local alias.dayfold-commit '!TZ=UTC git commit'
echo "Dayfold privacy hooks enabled. Use git dayfold-commit to record UTC timestamps."
