#!/bin/zsh
set -eu

if (( $# != 1 )) || [[ $1 != [a-z0-9]*/[a-z0-9]* || $1 == */*/* || $1 == *[^a-z0-9._/-]* ]]; then
    printf 'Usage: %s username/repository\n' "${0:t}" >&2
    exit 2
fi

repository=$1
local_image=dockedbash:local
tag="dockedbash-$(date +%F)"
image="$repository:$tag"

source_id="$(docker image inspect --format '{{.Id}}' "$local_image")"
if existing_id="$(docker image inspect --format '{{.Id}}' "$image" 2>/dev/null)"; then
    if [[ "$existing_id" != "$source_id" ]]; then
        printf 'Local tag %s already points to a different image.\n' "$image" >&2
        exit 1
    fi
else
    docker image tag "$source_id" "$image"
    trap 'docker image rm --no-prune "$image" >/dev/null' EXIT
fi

docker login --username "${repository%%/*}"
docker push "$image"
docker manifest inspect "$image" >/dev/null

printf 'Published and verified %s\n' "$image"
open "https://hub.docker.com/repository/docker/$repository/tags"
