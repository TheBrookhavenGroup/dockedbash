#!/bin/zsh
set -eu

cd -- "${DEVPATH:?Set and export DEVPATH to your development directory}/tbg/dockedbash"
local_image=dockedbash:local
repository=marc330/marc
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

docker push "$image"
docker manifest inspect "$image" >/dev/null

printf 'Published and verified %s\n' "$image"
open "https://hub.docker.com/repository/docker/$repository/tags"
