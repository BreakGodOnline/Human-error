#!/usr/bin/env bash
# Prepare unsigned x86-64 packages for internal store QA.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist/{linux,windows}
touch dist/.gdignore
for preset in Linux Windows; do
  godot --headless --export-release "$preset" 2>&1 | tee "dist/$preset.log"
  if grep -q 'ERROR:' "dist/$preset.log"; then exit 1; fi
done
test -x dist/linux/HumanError.x86_64
test -s dist/windows/HumanError.exe
timeout 30 dist/linux/HumanError.x86_64 --headless --quit-after 30 2>&1 | tee dist/boot.log
if grep -q 'ERROR:' dist/boot.log; then exit 1; fi
for platform in linux windows; do
  cp assets/OFL.txt README.md RELEASE.md "dist/$platform/"
done
cd dist
tar -czf HumanError-linux.tar.gz -C linux HumanError.x86_64 OFL.txt README.md RELEASE.md
zip -j -q HumanError-windows.zip windows/HumanError.exe windows/OFL.txt windows/README.md windows/RELEASE.md
sha256sum HumanError-linux.tar.gz HumanError-windows.zip > SHA256SUMS
