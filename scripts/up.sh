#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

command -v docker >/dev/null 2>&1 || {
  echo "[ERREUR] Docker est requis." >&2
  exit 1
}

if [[ ! -f build/web/index.html ]]; then
  echo "[..] build/web absent : construction du frontend Flutter web"
  if ! command -v flutter >/dev/null 2>&1; then
    echo "[ERREUR] Flutter non installé. Installez Flutter ou fournissez build/web." >&2
    exit 1
  fi
  flutter pub get
  flutter build web --release --dart-define=API_BASE_URL=/api
else
  echo "[OK] build/web présent"
fi

echo "[..] démarrage de la pile (build de l'image API)"
docker compose up -d --build

./scripts/wait-healthy.sh

echo ""
echo "[OK] AbsenceManager démarré :"
echo "     Frontend : http://localhost:3000"
echo "     API      : http://localhost:5000/api/health"
echo "     Health   : http://localhost:3000/health"
