# Fiche DevOps — AbsenceManager

**Étudiant :** <À compléter>  
**Dépôt :** <https://github.com/fedibecheikh/projet_devops>

## 1. Architecture

```
Navigateur ──► frontend Nginx (:3000) ──/api──► api Node/Express (:5000) ──► PostgreSQL 16
                                                                                 volume dbdata
```

- Trois services Compose : `frontend`, `api`, `db`. La base n'est pas publiée sur l'hôte ; elle est joignable uniquement par le nom de service `db`.
- L'API ne démarre qu'après le healthcheck PostgreSQL (`depends_on: condition: service_healthy`) ; le frontend après celui de l'API.
- Images : API `ghcr.io/fedibecheikh/absence-manager-api:vX.Y.Z`, base `postgres:16-alpine`, frontend `nginx:alpine`.
- Le frontend sert le build Flutter web (`build/web`) via Nginx et proxifie `/api` vers l'API.

## 2. Chaîne CI/CD

| Étape | Outil | Preuve |
|---|---|---|
| Contrôles locaux | `scripts/check-project.sh` (code 0/1) | exécuté aussi dans la CI |
| Tests backend | `node:test` sur `/api/health` et route inconnue (404) | job `test` |
| Tests Flutter | `flutter test` | job `test` |
| Matrice | Node 20 et Node 22 | 2 jobs verts |
| Image | `docker build` (non-root, HEALTHCHECK) | job `docker-build` |
| Publication | tag `vX.Y.Z` → GHCR | job `publish` |
| Mise en service | `compose.staging.yaml` + `wait-healthy.sh` | `scripts/deploy.sh` |
| Protection | checks obligatoires sur `main` | PR rouge bloquée |

## 3. Version mise en service

- **Version : `vX.Y.Z`** — image `ghcr.io/fedibecheikh/absence-manager-api:vX.Y.Z` (jamais reconstruite au déploiement).
- Mise en service : `./scripts/deploy.sh vX.Y.Z` → `docker compose --env-file .env.deploy -f compose.staging.yaml pull && up -d` → santé OK.
- Vérifications attendues :
  - `[OK] API saine : http://localhost:5000/api/health`
  - `[OK] Frontend sain : http://localhost:3000`
  - `[OK] version en service : vX.Y.Z (label de l'image : X.Y.Z)`

## 4. Retour arrière

1. Version précédente publiée : `vX.Y.(Z-1)`.
2. `./scripts/rollback.sh vX.Y.(Z-1)` (équivalent : `IMAGE_TAG=vX.Y.(Z-1) docker compose --env-file .env.deploy -f compose.staging.yaml up -d`).
3. `scripts/wait-healthy.sh` vérifie `/api/health` et le frontend → OK.
4. Le label de l'image redevient `X.Y.(Z-1)`, puis `./scripts/deploy.sh vX.Y.Z` restaure la version courante.

Aucune reconstruction : on change uniquement le tag de l'image tirée de GHCR. Le volume de données est conservé.

## 5. Preuves

| Objet | URL |
|---|---|
| Pipeline vert (matrice + build) | <À compléter> |
| Pipeline du tag `vX.Y.Z` (publication) | <À compléter> |
| Pipeline rouge (PR bloquée) | <À compléter> |
| Protection de `main` | Settings → Branches (checks `test (20)`, `test (22)`, `docker-build`) |
| Images publiées | <À compléter : URL du package GHCR> |

## 6. Bonus réalisés

- **Matrice de versions** : job `test` exécuté sur Node 20 et Node 22.
- **Protection de la branche `main`** : PR obligatoire + checks obligatoires (à configurer dans GitHub Settings → Branches).
- **Déploiement automatique sur tag** : job `deploy-staging` (désactivé par défaut via `DEPLOY_ENABLED`, runner self-hosted, secret `STAGING_POSTGRES_PASSWORD`).

<!-- tests/docs -->
