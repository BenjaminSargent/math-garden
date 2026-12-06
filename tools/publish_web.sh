#!/bin/zsh
# Rebuilds the web version and publishes it to GitHub Pages:
#   https://benjaminsargent.github.io/math-garden/
set -e
cd "${0:A:h}/.."
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
rm -rf build/web && mkdir -p build/web
$GODOT --headless --path . --export-release "Web" build/web/index.html
STAGE=$(mktemp -d)
cp -R build/web/. "$STAGE/"
touch "$STAGE/.nojekyll"
cd "$STAGE"
git init -q -b gh-pages
git add -A
git commit -q -m "Publish web build"
git -c http.postBuffer=524288000 push -f https://github.com/BenjaminSargent/math-garden.git gh-pages
rm -rf "$STAGE"
echo "Published. The iPad picks it up in a minute or two (reload the page)."
