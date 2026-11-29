#!/usr/bin/env bash
set -euo pipefail
: "${GITHUB_SHA:?Commit ausente}"
[[ "$GITHUB_SHA" =~ ^[0-9a-f]{40}$ ]]
meta=http://169.254.169.254/latest
token=$(curl --noproxy '*' --max-time 4 -fsS -X PUT -H 'X-aws-ec2-metadata-token-ttl-seconds: 60' "$meta/api/token")
instance=$(curl --noproxy '*' --max-time 4 -fsS -H "X-aws-ec2-metadata-token: $token" "$meta/meta-data/instance-id")
[[ "$instance" == i-0fd6fcc24a762cd52 ]] || { echo "A instância diverge do destino do LAB11"; exit 1; }
cd entrega
sha256sum -c imagem.sha256
expected=$(cat html.sha256)
[[ "$expected" =~ ^[0-9a-f]{64}$ ]]
image="dermapura-web:$GITHUB_SHA"
site=dermapura-site
backup=dermapura-site-anterior
probe="dermapura-teste-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT"
docker load -i imagem.tar.gz
revision=$(docker image inspect -f '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$image")
[[ "$revision" == "$GITHUB_SHA" ]]
check_page() {
  local port=$1 digest
  for attempt in {1..10}; do
    if digest=$(curl --noproxy '*' -fsS --max-time 3 "http://127.0.0.1:$port/" | sha256sum); then
      [[ "${digest%% *}" == "$expected" ]] && return 0
    fi
    sleep 1
  done
  return 1
}
# Um backup presente indica uma troca interrompida. Preservá-lo para recuperação.
if docker container inspect "$backup" >/dev/null 2>&1; then
  echo "Há uma troca anterior pendente. Confira os dois contêineres antes de continuar."
  exit 1
fi
docker inspect "$site" >/dev/null
previous_image=$(docker inspect -f '{{.Image}}' "$site")
docker run -d --name "$probe" -p 127.0.0.1::80 "$image"
trap 'docker rm -f "$probe" >/dev/null 2>&1 || true' EXIT
binding=$(docker port "$probe" 80/tcp)
check_page "${binding##*:}"
docker rm -f "$probe" >/dev/null
trap - EXIT
restore() {
  local status=$?
  trap - EXIT
  if docker inspect "$backup" >/dev/null 2>&1; then
    docker rm -f "$site" >/dev/null 2>&1 || true
    docker rename "$backup" "$site"
    docker start "$site" >/dev/null
    echo "Contêiner anterior restaurado."
  fi
  exit "$status"
}
trap restore EXIT
docker rename "$site" "$backup"
docker stop "$backup" >/dev/null
docker run -d --name "$site" --restart unless-stopped -p 80:80 "$image"
check_page 80
docker tag "$image" dermapura-web:latest
trap - EXIT
docker rm "$backup" >/dev/null
# Remover apenas a tag de commit anterior criada por este fluxo.
previous_commit=$(docker image inspect -f '{{with .Config.Labels}}{{index . "org.opencontainers.image.revision"}}{{end}}' "$previous_image" 2>/dev/null || true)
if [[ "$previous_commit" =~ ^[0-9a-f]{40}$ && "$previous_commit" != "$GITHUB_SHA" ]]; then
  docker image rm "dermapura-web:$previous_commit" >/dev/null || true
fi
echo "Publicação verificada na porta 80. Instância $instance. Commit $GITHUB_SHA. HTML SHA-256 $expected."
