#!/usr/bin/env bash
# Usage: build-pack.sh <version> <url of the folder the zip will be served from>
# Writes dist/Heroes4Pack-<version>.zip and dist/pack.json, which tells the plugin where the zip is and its SHA-1.
set -euo pipefail
version=$1
base_url=$2

python3 - <<'PY'
import json, pathlib, sys
broken = []
for path in [pathlib.Path('pack.mcmeta'), *pathlib.Path('assets').rglob('*.json'), *pathlib.Path('assets').rglob('*.mcmeta')]:
    try:
        json.loads(path.read_text(encoding='utf-8-sig'))
    except ValueError as error:
        broken.append(f'{path}: {error}')
if broken:
    sys.exit('Broken JSON:\n' + '\n'.join(broken))
PY

rm -rf dist && mkdir dist
zip="Heroes4Pack-$version.zip"
# Only what the game reads, at the root of the zip. _art stays out.
git archive --format=zip -o "dist/$zip" HEAD assets pack.mcmeta pack.png
sha1=$(sha1sum "dist/$zip" | cut -d' ' -f1)
size=$(stat -c %s "dist/$zip")
# Minecraft refuses server packs over 250 MiB.
[ "$size" -le $((250 * 1024 * 1024)) ] || { echo "The pack is $size bytes, over Minecraft's 250 MiB limit"; exit 1; }
printf '{"version": "%s", "url": "%s/%s", "sha1": "%s"}\n' "$version" "$base_url" "$zip" "$sha1" > dist/pack.json
cat dist/pack.json
