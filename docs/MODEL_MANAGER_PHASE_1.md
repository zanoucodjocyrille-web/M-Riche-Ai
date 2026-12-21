# M'RICHE AI Model Manager — Phase 1

## Périmètre
Socle du gestionnaire universel : catalogue initial multi-familles, profils de configuration, stockage SQLite des métadonnées, inventaire des fournisseurs de runtime et écran Flutter. Aucun poids n'est téléchargé et aucun modèle n'est déclaré installé ou actif.

## API
- GET /api/v1/model-manager/overview
- GET /api/v1/model-manager/models?q=&family=
- GET /api/v1/model-manager/models/{model_id}
- GET /api/v1/model-manager/providers
- GET /api/v1/model-manager/profiles
- POST /api/v1/model-manager/profiles
- PUT /api/v1/model-manager/profiles/{profile_id}
- DELETE /api/v1/model-manager/profiles/{profile_id}

Les écritures exigent Authorization: Bearer <MODEL_MANAGER_ADMIN_TOKEN>. Sans secret côté serveur, l'API reste en lecture seule.

## Variables serveur
- MODEL_MANAGER_DB_PATH (défaut ./data/model_manager.sqlite3)
- MODEL_MANAGER_ADMIN_TOKEN (secret, jamais committé)
- MODEL_MANAGER_LOCAL_RUNTIME_URL
- MODEL_MANAGER_HF_SPACE_URL
- MODEL_MANAGER_REMOTE_RUNTIME_URL

Une URL configurée ne signifie pas que le runtime est disponible : aucun test réseau ou d'inférence n'est effectué en phase 1.

## Limites
SQLite stocke uniquement les métadonnées et profils, jamais les poids. Le disque d'un hébergeur gratuit peut être éphémère ; une base PostgreSQL ou un stockage persistant sera nécessaire pour une conservation durable en production. Le catalogue est une liste de départ maintenue dans le code. Révisions, licences, conditions d'accès, tailles et compatibilités exactes doivent être vérifiées sur chaque dépôt avant toute installation.

## Étapes suivantes
Phase 2 : analyse de compatibilité. Phase 3 : téléchargement et installation. Phase 4 : chargement, tests et activation.
