#!/bin/sh
# Draws the pictures of README.md again: the addons' own windows on fake frames, not the game.
#   sh tools/pictures/make.sh <path to a clone of gulli-toolkit>
# The toolkit has the fake frames and the icons; it needs lua5.1, node with Playwright, python3 with Pillow.
set -e
kit=$(cd "${1:?Usage: sh tools/pictures/make.sh <gulli-toolkit>}" && pwd)
here=$(cd "$(dirname "$0")/../.." && pwd)
out=$(mktemp -d)
export LOCALE=enUS

cd "$kit"
sh tools/preview/icons.sh
# The toolkit fetches only the icons its own addons name.
cache=tools/preview/.cache/icons
grep -rhoiE '(INV|Spell|Ability|Trade|Racial)_[A-Za-z0-9_]+' "$here"/Pocket* "$here/tests" --include='*.lua' | sort -u | while read -r name; do
  file="$cache/$(echo "$name" | tr 'A-Z' 'a-z').png"
  [ -s "$file" ] && continue
  for branch in classic forever; do
    curl -fsS -m 20 -o "$file" "https://raw.githubusercontent.com/Gethe/wow-ui-textures/$branch/ICONS/$name.PNG" 2>/dev/null && break
    rm -f "$file"
  done
done

for d in screen setup helper neats; do mkdir "$out/$d"; done
lua5.1 "$here/tests/gui/screen-shoot.lua" "$here" "$here" "$here" "$out/screen" >/dev/null
lua5.1 "$here/tests/gui/setup-shoot.lua" "$here" "$out/setup" >/dev/null
lua5.1 "$here/tests/helper/shoot.lua" "$out/helper" >/dev/null
lua5.1 "$here/tests/neats/shoot.lua" "$here" "$out/neats" >/dev/null
python3 "$here/tools/pictures/english.py" "$out"/*/*.html
# shellcheck disable=SC2046
SCALE=2 node tools/preview/shoot.js $(python3 "$here/tools/pictures/cut.py" --names | sed "s#^#$out/#")
python3 "$here/tools/pictures/cut.py" "$out" "$here/docs/images"
rm -rf "$out"
