#!/usr/bin/env bash
set -euo pipefail

file=${1:?provide the local package}
repo=${2:?provide the repository name}
service=${3:?provide the service name}
arch=${4:?provide the archive architecture}
: "${OPENLIST_USERNAME:?missing OPENLIST_USERNAME}"
: "${OPENLIST_PASSWORD:?missing OPENLIST_PASSWORD}"

base=https://openlist.nxsir.cn
mount=/yidongpan
for segment in "$repo" "$service" "$arch" "$(basename "$file")"; do
  [[ "$segment" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]]
done
test -s "$file"
http=(curl --silent --show-error --fail-with-body --connect-timeout 20)
if ! token=$(jq -nc '{username:env.OPENLIST_USERNAME,password:env.OPENLIST_PASSWORD}' |
  "${http[@]}" --max-time 60 -H 'Content-Type: application/json' --data-binary @- "$base/api/auth/login" |
  jq -er 'select(.code == 200) | .data.token | strings | select(length > 0)'); then
  echo "OpenList login failed." >&2
  exit 1
fi
if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
  printf '::add-mask::%s\n' "$token"
fi

post_path() {
  jq -nc --arg path "$2" '{path:$path}' |
    "${http[@]}" --max-time 60 -H "Authorization: $token" \
      -H 'Content-Type: application/json' --data-binary @- "$base/api/fs/$1"
}

directory=$mount
for segment in 构建产物 "$repo" "$service" "$arch"; do
  directory="$directory/$segment"
  if ! post_path get "$directory" | jq -e '.code == 200 and .data.is_dir == true' > /dev/null; then
    if ! post_path mkdir "$directory" | jq -e '.code == 200' > /dev/null; then
      # Another run may have created the directory since the previous lookup.
      if ! post_path get "$directory" | jq -e '.code == 200 and .data.is_dir == true' > /dev/null; then
        printf 'OpenList directory is unavailable: %s\n' "$directory" >&2
        exit 1
      fi
    fi
  fi
done

remote="$directory/$(basename "$file")"
encoded=$(jq -nr --arg path "$remote" '$path | split("/") | map(@uri) | join("/")')
if ! "${http[@]}" --max-time 600 -X PUT \
  -H "Authorization: $token" -H "File-Path: $encoded" \
  -H 'Content-Type: application/octet-stream' -H 'As-Task: false' \
  --upload-file "$file" "$base/api/fs/put" |
  jq -e '.code == 200' > /dev/null; then
  printf 'OpenList upload failed: %s\n' "$remote" >&2
  exit 1
fi
printf 'Uploaded %s\n' "$remote"
