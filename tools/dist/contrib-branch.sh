#!/bin/sh
# Puts a release's plugin on the koreader-contrib branch, the one
# koreader/contrib's submodule follows (docs/releasing.md): the plugin's
# files at the root, with a README of their own (contrib-README.md).
#   contrib-branch.sh <paperknight-plugin-<version>.tar.gz> <version> [remote]
# One commit per version on top of the previous one, never forced: contrib
# points to a commit, which must stay there. The same files again: nothing
# pushed. Uses the repository's git directory (GIT_DIR in tests) and leaves
# its working tree and index alone.
set -eu
ARCHIVE="${1:?the plugin archive}"
VERSION="${2:?its version}"
REMOTE="${3:-origin}"
BRANCH=koreader-contrib
README="$(dirname "$0")/contrib-README.md"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
tar xzf "$ARCHIVE" -C "$WORK"
TREE="$WORK/plugins/paperknight.koplugin"
[ -f "$TREE/main.lua" ] && [ -f "$TREE/LICENSE" ] || { echo "$ARCHIVE: not a plugin archive" >&2; exit 1; }
cp "$README" "$TREE/README.md"

# the branch's last commit; none yet is fine, a remote that fails is not
parent=
code=0
git ls-remote --exit-code --heads "$REMOTE" "refs/heads/$BRANCH" > "$WORK/remote" || code=$?
case "$code" in
    0)
        parent="$(cut -f1 "$WORK/remote")"
        git fetch -q --no-tags "$REMOTE" "$parent" ;;
    2) ;;
    *) echo "cannot read $BRANCH on $REMOTE" >&2; exit 1 ;;
esac

GIT_INDEX_FILE="$WORK/index"
export GIT_INDEX_FILE
git --work-tree="$TREE" add -A -f "$TREE"
tree="$(git write-tree)"
if [ -n "$parent" ] && [ "$(git rev-parse "$parent^{tree}")" = "$tree" ]; then
    echo "$BRANCH: already at $VERSION"
    exit 0
fi
commit="$(git commit-tree "$tree" ${parent:+-p "$parent"} -m "Paperknight $VERSION")"
git push -q "$REMOTE" "$commit:refs/heads/$BRANCH"
echo "$BRANCH: $VERSION ($commit)"
