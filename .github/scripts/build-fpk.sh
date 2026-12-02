#!/usr/bin/env bash
set -euo pipefail

version=${1:?provide the package version}
arch=${2:?provide amd64 or arm64}
repository=${3:?provide the image repository}
revision=${4:?provide the image revision}
output=$(realpath -m "${5:?provide the output directory}")
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)

case "$arch" in
  amd64) platform=x86 ;;
  arm64) platform=arm ;;
  *) echo "Unsupported architecture: $arch" >&2; exit 2 ;;
esac
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ "$repository" =~ ^[a-z0-9./_-]+$ ]]
[[ "$revision" =~ ^[a-z0-9._-]+$ ]]

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -a "$root/packaging/fnos/." "$stage/"
sed -i -e "s/@PACKAGE_VERSION@/$version/g" -e "s/@PACKAGE_PLATFORM@/$platform/g" "$stage/manifest"
sed -i -e "s|@IMAGE_REPOSITORY@|$repository|g" -e "s/@IMAGE_REVISION@/$revision/g" "$stage/app/docker/docker-compose.yaml"

mkdir -p "$stage/app/ui/images"
for size in 64 256; do
  convert "$root/web/app/public/favicon.png" -resize "${size}x${size}" "PNG32:$stage/app/ui/images/icon_$size.png"
done
cp "$stage/app/ui/images/icon_64.png" "$stage/ICON.PNG"
cp "$stage/app/ui/images/icon_256.png" "$stage/ICON_256.PNG"

mkdir -p "$output"
(
  cd "$stage"
  fnpack build --nosign
)
archive="$stage/panda-wiki.fpk"
test -s "$archive"
tar -tf "$archive" > "$stage/contents"
for entry in manifest app.tgz cmd/main config/privilege; do
  grep -Fxq "$entry" "$stage/contents"
done
mv "$archive" "$output/panda-wiki-${version}-${arch}.fpk"
