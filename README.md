# M'RICHE AI
### L'intelligence sans frontières.

M'RICHE AI est une plateforme d'intelligence artificielle multimodale pensée pour le grand public, avec une priorité d'accessibilité pour les utilisateurs africains. Le produit cible Android et iOS avec Flutter et un backend Python/FastAPI.

## Principes non négociables

- **Moteurs IA ouverts et auto-hébergés** : aucune API d'IA commerciale propriétaire tierce comme moteur du produit.
- **Contrôle des modèles** : les modèles sont exécutés sur une infrastructure que le projet contrôle. Les poids ne sont jamais stockés dans Git.
- **Licences vérifiées** : les licences du code, des poids et des éventuelles voix/données sont examinées séparément avant usage commercial.
- **Pas de simulation trompeuse** : une capacité indisponible est signalée comme telle.
- **Sécurité et confidentialité** : secrets hors Git, validation des entrées, contrôle d'accès et minimisation des journaux.
- **Conception adaptée** : priorité au français, à l'anglais, aux appareils Android modestes et aux connexions instables.

## État réel du dépôt

| Composant | État |
|---|---|
| API FastAPI et endpoint de santé | Déployés sur Render ; état à vérifier après chaque changement |
| Endpoint de déclaration des capacités | Présent ; signale les moteurs IA indisponibles |
| Application Flutter | Écran d'accueil et contrôle de connexion Render intégrés |
| Thème clair/sombre | Présent |
| PostgreSQL et Redis | Services Docker de développement ; non connectés au métier |
| Authentification et abonnements | À développer |
| Moteur conversationnel auto-hébergé | Non déployé |
| Génération image/vidéo et voix | Non déployée |
| Admin et paiements | À développer |

L'existence d'un écran ou d'une route ne signifie pas que le service métier correspondant est terminé.

## Architecture du dépôt

- `apps/mobile/` : application Flutter Android/iOS.
- `backend/` : API FastAPI et services métier.
- `docker-compose.yml` : dépendances locales PostgreSQL et Redis.
- `.github/workflows/ci.yml` : vérifications automatiques backend et Flutter.
- `docs/` : architecture, sécurité, politique de sélection des modèles et guides.

## Démarrage local

### Backend

Prérequis : Python 3.11+.

```bash
cd backend
python -m venv .venv
source .venv/bin/activate
# Windows PowerShell : .venv\Scripts\Activate.ps1
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --reload
```

- API : http://127.0.0.1:8000
- Swagger en développement : http://127.0.0.1:8000/docs
- Santé du processus : http://127.0.0.1:8000/health
- Capacités réelles déclarées : http://127.0.0.1:8000/api/v1/system/capabilities

Tests et qualité :

```bash
pytest -q
ruff check app tests
```

### Application Flutter

Prérequis : Flutter stable et Dart 3.6+.

```bash
cd apps/mobile
flutter pub get
flutter analyze
flutter test
flutter run
```

L'application interroge le backend Render défini dans `apps/mobile/lib/core/network/backend_api.dart`. Pour changer l'URL (ou utiliser un backend local), lancez :

```bash
flutter run --dart-define=API_BASE_URL=https://votre-service.onrender.com
```

Pour Android avec un backend local sur l'ordinateur, utilisez une adresse réseau accessible depuis le téléphone ; `127.0.0.1` désigne le téléphone lui-même.

### Dépendances locales

```bash
docker compose up -d postgres redis
```

Les services de base de données et de cache ne sont pas encore utilisés par l'API métier.

## Modèles IA

Qwen, DeepSeek, Llama, Wan, FLUX, Stable Diffusion, Whisper, Piper et BGE sont des candidats à évaluer, pas des moteurs actuellement actifs. Voir [la politique de sélection](docs/MODEL_POLICY.md). Aucun checkpoint ne doit être activé avant vérification de sa licence exacte, de ses restrictions, de ses besoins matériels et de ses performances.

## Documentation

- [Guide de développement](docs/DEVELOPMENT.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Sécurité](docs/SECURITY.md)
- [Politique de sélection des modèles](docs/MODEL_POLICY.md)

## Feuille de route

1. Stabiliser le socle mobile/backend et les vérifications CI.
2. Ajouter PostgreSQL, migrations, comptes, sessions et autorisations.
3. Construire l'abstraction d'inférence et connecter un premier modèle conversationnel ouvert auto-hébergé.
4. Livrer chat, historique et quotas.
5. Ajouter RAG/documents, recherche et outils éducatifs.
6. Ajouter image, vidéo et voix après validation des modèles et de l'infrastructure GPU.
7. Ajouter Business, administration, abonnements, observabilité et déploiement production.

## Contribution

Toute contribution doit inclure des tests pertinents, une documentation à jour, une analyse des dépendances et une vérification des licences des modèles et données ajoutés.
