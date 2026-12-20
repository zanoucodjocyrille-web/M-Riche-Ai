# Guide de développement

## Backend

Depuis la racine du dépôt :

```bash
cd backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --reload
```

Sous Windows PowerShell, activez l'environnement avec `.venv\\Scripts\\Activate.ps1`.

Vérification : `GET http://127.0.0.1:8000/health`. Les capacités sont exposées par `GET /api/v1/system/capabilities`. Cet endpoint indique explicitement que les moteurs IA ne sont pas disponibles tant qu'ils ne sont pas déployés.

Tests et qualité :

```bash
pytest -q
ruff check app tests
```

## Application Flutter

Prérequis : Flutter stable et Dart compatibles avec le SDK indiqué dans `apps/mobile/pubspec.yaml`.

```bash
cd apps/mobile
flutter pub get
flutter analyze
flutter test
flutter run
```

L'écran d'accueil actuel est une base d'interface. Les cartes des modules ne déclenchent pas encore de traitements IA.

## Infrastructure locale

Le fichier `docker-compose.yml` démarre PostgreSQL et Redis pour le développement. Les services ne sont pas encore connectés à des repositories métier dans l'API.

## Sécurité

Ne pas exposer les ports de développement sur Internet. Utiliser des secrets locaux non versionnés et ne jamais ajouter de poids de modèles au dépôt.
