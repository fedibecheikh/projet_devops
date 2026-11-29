# AbsenceManager

Application Flutter de gestion des absences (admin / enseignant / étudiant) avec backend Supabase, et chaîne DevOps complète pour le projet de fin de module.

## Démarrage en une commande

```bash
./scripts/up.sh
```

Le script construit le frontend Flutter web (`build/web`), lance `docker compose up -d --build`, puis attend que l'API et le frontend répondent.

- Frontend : <http://localhost:3000>
- Santé API : <http://localhost:5000/api/health>
- Santé frontend : <http://localhost:3000/health>

> Prérequis : Docker, Docker Compose, Flutter SDK (pour construire `build/web` si absent).

Démarrage manuel équivalent :

```bash
flutter pub get
flutter build web --release --dart-define=API_BASE_URL=/api
docker compose up -d --build
```

## Architecture DevOps

```
Navigateur
   │  http://localhost:3000
   ▼
frontend (Nginx)  ──/api──►  api (Node/Express, :5000)  ──►  db (PostgreSQL 16)
                                                               volume dbdata
```

- Le frontend sert le build Flutter web et proxifie `/api` vers `http://api:5000`.
- La base n'est **pas exposée** sur l'hôte ; elle est joignable uniquement par le nom de service `db`.
- L'API attend que la base soit `healthy` avant de démarrer (`depends_on` + healthcheck).

## Tests et contrôles

```bash
npm test --prefix backend        # tests API (node:test, sans base de données)
flutter test                     # tests Flutter
./scripts/check-project.sh       # contrôles de la chaîne — code 0 = succès
```

## Conteneurisation

- `backend/Dockerfile` : image Node 20 Alpine, `npm ci --omit=dev`, exécution **non-root** (`USER node`), `HEALTHCHECK` sur `/api/health`, tag/label de version.
- `backend/.dockerignore` : exclut `node_modules`, `.env`, `.git`, tests, etc.
- `compose.yaml` : services `api` + `db` + `frontend`, réseau interne, port DB non publié, volume `dbdata`, démarrage conditionné à la santé.
- `compose.staging.yaml` : environnement de test utilisant **uniquement** l'image GHCR publiée (aucun `build:`).

## Variables d'environnement

Les valeurs par défaut suffisent en local ; les secrets se mettent dans `.env.deploy` (non versionné) pour le staging.

| Variable | Rôle | Défaut |
|---|---|---|
| `PORT` | Port de l'API | `5000` |
| `NODE_ENV` | Environnement | `production` |
| `DATABASE_URL` | Connexion Postgres (compose) | `postgres://postgres:postgres@db:5432/absence_manager` |
| `POSTGRES_USER` | Utilisateur Postgres | `postgres` |
| `POSTGRES_PASSWORD` | Mot de passe Postgres | `postgres` / requis en staging |
| `POSTGRES_DB` | Nom de la base | `absence_manager` |
| `CLIENT_URL` | Origine CORS | `http://localhost:3000` |
| `IMAGE_TAG` | Tag image GHCR (staging) | requis |
| `GHCR_OWNER` | Propriétaire GHCR (staging) | `OWNER` |

## Intégration continue

Workflow : [`.github/workflows/ci.yml`](.github/workflows/ci.yml)

| Job | Déclencheur | Rôle |
|---|---|---|
| `test` | PR, push `main`, tag | Matrice Node **20 et 22** : `npm ci`, syntaxe, `npm test`, `flutter test`, build web, `check-project.sh`, artefact `rapport-tests-nodeXX` |
| `docker-build` | après `test` (`needs`) | Construit l'image API (sans la pousser) |
| `publish` | tag `vX.Y.Z` | Pousse `ghcr.io/fedibecheikh/absence-manager-api:vX.Y.Z` |
| `deploy-staging` | tag (si `DEPLOY_ENABLED=true`) | Tire l'image publiée, met en service et vérifie la santé |

## Livraison (image publiée, jamais reconstruite)

```bash
git tag v1.0.0
git push origin v1.0.0
```

Le job `publish` construit et publie `ghcr.io/fedibecheikh/absence-manager-api:v1.0.0`.  
L'environnement de test ne contient **aucun `build:`** : il tire cette image telle quelle.

## Mise en service (environnement de test)

```bash
cp .env.deploy.example .env.deploy   # une seule fois, puis adapter les secrets
./scripts/deploy.sh v1.0.0
```

Le script : vérifie `.env.deploy`, construit `build/web` si absent, tire l'image GHCR, démarre `compose.staging.yaml`, attend la santé, affiche la version en service.

## Retour arrière

```bash
./scripts/rollback.sh v0.9.0     # remet en service la version précédente
./scripts/deploy.sh v1.0.0       # re-déploie la version courante
```

Les images sont immuables et taguées : revenir en arrière = remettre l'ancien tag, sans rebuild. Le volume de données est conservé.

## Organisation Git recommandée

- Branche `main` protégée : PR obligatoire + checks `test (20)`, `test (22)`, `docker-build`.
- Une branche par fonctionnalité / étape, merge request par étape.
- Messages de commit : `type: action` (`feat:`, `fix:`, `ci:`, `docs:`, `chore:`, `test:`).
- Tags de livraison : `vX.Y.Z`.

## Application (fonctionnel)

AbsenceManager est une application Flutter de gestion des absences basée sur Supabase :
- **Admin** : semestres, classes, matières, enseignants, étudiants, affectations, emploi du temps, rapports.
- **Enseignant** : séances, appel présent/absent, retards, justificatifs, statistiques.
- **Étudiant** : séances, emploi du temps, annonce retard, justificatifs, notifications.

Configuration Supabase détaillée : voir [`supabase/schema.sql`](supabase/schema.sql) et [`lib/core/supabase_config.dart`](lib/core/supabase_config.dart).

## Livrables DevOps

- Dépôt Git avec README de démarrage en une commande.
- Adresses d'une exécution de pipeline réussie et d'une exécution en échec (à compléter après exécution CI).
- Fiche d'une page : [`rapports/fiche-devops.md`](rapports/fiche-devops.md).
