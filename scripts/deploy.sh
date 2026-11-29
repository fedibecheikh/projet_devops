#!/usr/bin/env bash
# Met en service une version DÉJÀ PUBLIÉE sur GHCR (aucune reconstruction).
set -euo pipefail

cd "$(dirname "$0")/.."

TAG="${1:-}"
if [[ -z "$TAG" ]]; then
  echo "Usage: scripts/deploy.sh vX.Y.Z" >&2
  exit 2
fi

if [[ ! -f .env.deploy ]]; then
  echo "[ERREUR] .env.deploy absent : cp .env.deploy.example .env.deploy" >&2
  exit 1
fi

if ! grep -q '^POSTGRES_PASSWORD=.' .env.deploy; then
  echo "[ERREUR] POSTGRES_PASSWORD vide dans .env.deploy" >&2
  exit 1
fi

# Priorité à l'argument : l'image tirée est exactement celle du tag demandé.
export IMAGE_TAG="$TAG"

# .env.deploy n'est pas le .env par défaut de Compose : on le passe explicitement.
COMPOSE=(docker compose --env-file .env.deploy -f compose.staging.yaml)

# Le frontend Flutter web est servi par Nginx depuis ./build/web (non versionné).
if [[ ! -f build/web/index.html ]]; then
  echo "[..] build/web absent : construction Flutter web"
  if ! command -v flutter >/dev/null 2>&1; then
    echo "[ERREUR] Flutter non installé. Installez Flutter ou fournissez build/web." >&2
    exit 1
  fi
  flutter pub get
  flutter build web --release --dart-define=API_BASE_URL=/api
fi

echo "[..] récupération de l'image GHCR absence-manager-api:$TAG"
"${COMPOSE[@]}" pull

echo "[..] mise en service"
"${COMPOSE[@]}" up -d --remove-orphans

./scripts/wait-healthy.sh

printf '%s\n' "$TAG" > .deployed-version
CID="$("${COMPOSE[@]}" ps -q api)"
VERSION="$(docker inspect --format '{{ index .Config.Labels "version" }}' "$CID")"
echo "[OK] version en service : $TAG (label de l'image : $VERSION)"

# staging deploy
