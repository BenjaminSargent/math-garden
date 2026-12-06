#!/bin/zsh
# Bumps the version, rebuilds the web version and publishes it to GitHub Pages:
#   https://benjaminsargent.github.io/math-garden/
# The game checks version.json, so her iPad offers a one-tap update.
set -e
cd "${0:A:h}/.."
GODOT=/Applications/Godot.app/Contents/MacOS/Godot

# Version = 1.<number of commits>, counting the version commit made here.
N=$(( $(git rev-list --count HEAD) + 1 ))
VERSION="1.$N"
sed -i '' "s/^config\/version=.*/config\/version=\"$VERSION\"/" project.godot
git add project.godot
git -c user.name="BenjaminSargent" -c user.email="benjamin@sargentpc.com" commit -q -m "Publish v$VERSION"
if [ -n "$(git status --porcelain)" ]; then
	echo "Note: uncommitted changes are included in this build but not committed."
fi

rm -rf build/web && mkdir -p build/web
$GODOT --headless --path . --export-release "Web" build/web/index.html
# Give the game file a per-version name so no browser can serve an old cached copy.
PACK="index-v$VERSION.pck"
mv build/web/index.pck "build/web/$PACK"
python3 - "$PACK" <<'PY'
import sys
pack = sys.argv[1]
p = "build/web/index.html"
s = open(p).read()
assert '"executable":"index"' in s and '"index.pck":' in s
s = s.replace('"executable":"index"', '"executable":"index","mainPack":"%s"' % pack, 1)
s = s.replace('"index.pck":', '"%s":' % pack, 1)
open(p, "w").write(s)
PY
echo "{\"version\": \"$VERSION\"}" > build/web/version.json

STAGE=$(mktemp -d)
cp -R build/web/. "$STAGE/"
touch "$STAGE/.nojekyll"
(cd "$STAGE" && git init -q -b gh-pages && git add -A && \
	git -c user.name="BenjaminSargent" -c user.email="benjamin@sargentpc.com" commit -q -m "Publish v$VERSION" && \
	git -c http.postBuffer=524288000 push -q -f https://github.com/BenjaminSargent/math-garden.git gh-pages)
rm -rf "$STAGE"
git push -q
echo "Published v$VERSION. Live in about a minute; her iPad shows an update button within 5 minutes."
