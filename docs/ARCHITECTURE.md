# Architecture de M'RICHE AI

## Vue logique cible

```text
Flutter Android / iOS
        |
        | HTTPS + access token
        v
FastAPI API gateway
  |       |         |
  |       |         +--> Quotas / plans / policy
  |       +------------> Async jobs / Redis queue
  +--------------------> PostgreSQL repositories
        |
        v
AI orchestration + provider interfaces
  |          |          |          |
  v          v          v          v
LLM runtime  Image      Video      Speech / Embeddings
(vLLM etc.)  runtime    runtime    runtime
  |          |          |          |
  +----------+----------+----------+
        Self-hosted model weights / object storage
```

## Principes

1. Le mobile ne contacte jamais directement les runtimes de modèles.
2. Le backend authentifie les utilisateurs, vérifie les droits et applique les quotas avant d'accepter une tâche.
3. Les tâches longues (image, vidéo, documents volumineux) sont asynchrones et ont un identifiant, un état et des transitions explicites.
4. Chaque runtime est derrière une interface de fournisseur indépendante du modèle concret.
5. Les poids sont stockés hors Git, dans un stockage contrôlé et versionné.
6. Chaque modèle est enregistré avec son identifiant exact, sa version, ses licences, ses limites, ses langues et ses métriques.
7. Les réponses et statuts sont fondés sur des résultats réellement retournés par le moteur.
8. Les journaux ne doivent pas contenir les prompts, documents ou secrets par défaut.

## État implémenté dans le dépôt

- API FastAPI de base, endpoint de liveness et endpoint de déclaration des capacités.
- Configuration typée par variables d'environnement.
- Squelette Flutter, thème clair/sombre et écran d'accueil.
- Docker Compose pour PostgreSQL et Redis en développement.
- CI GitHub Actions pour tests et analyse statique.

PostgreSQL, Redis, les files de tâches, l'authentification et les runtimes IA ne sont pas encore reliés à des fonctionnalités métier.

## Prochaines frontières de services

- `identity` : comptes, sessions, rôles, récupération de compte.
- `conversations` : conversations, messages, suppression et historique.
- `entitlements` : plans, quotas et consommation.
- `ai_gateway` : sélection des modèles, timeout, streaming et normalisation des erreurs.
- `media_jobs` : tâches image/vidéo/audio asynchrones.
- `knowledge` : ingestion documentaire, extraction, embeddings et RAG.
- `admin` : opérations sensibles protégées par RBAC et audit.

## Modèles et licences

Les candidats ne sont pas présélectionnés pour la production. La licence du code, des poids, des données et des voix doit être vérifiée pour le checkpoint exact. Voir [MODEL_POLICY.md](MODEL_POLICY.md).

## Déploiement

Séparer l'API métier des services GPU. Déployer les runtimes dans des pools indépendants avec métriques de mémoire GPU, concurrence, latence, erreurs, files d'attente et coûts. Les services vidéo doivent avoir des limites de durée et de ressources strictes.
