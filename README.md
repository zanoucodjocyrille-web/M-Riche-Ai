# M'RICHE AI
### L'intelligence sans frontières.

M'RICHE AI est une plateforme d'intelligence artificielle multimodale conçue pour être accessible, évolutive et adaptée aux réalités africaines. Le projet vise une application mobile Android/iOS et une API backend, reposant prioritairement sur des modèles à poids ouverts hébergés et opérés sous notre contrôle.

## Principes du projet

- **Pas d'API IA propriétaire tierce** : les fonctions IA doivent être servies par des modèles ouverts auto-hébergés ou déployés sur une infrastructure que nous contrôlons.
- **Transparence** : aucune réponse, génération ou fonctionnalité simulée présentée comme réelle.
- **Licences vérifiées** : vérifier la licence, les conditions d'utilisation et les restrictions de chaque modèle avant intégration.
- **Sécurité dès la conception** : secrets hors Git, validation des entrées, authentification et limitation de débit avant exposition publique.
- **Accessibilité** : priorité aux appareils Android modestes, avec une interface française et une architecture prête pour l'anglais et les langues africaines.
- **Évolutivité** : séparation entre application mobile, API, orchestration et serveurs de modèles.

## Architecture cible

- `apps/mobile/` : application Flutter Android/iOS.
- `backend/` : API Python FastAPI, orchestration et services métier.
- `infra/` : configurations de développement et déploiement.
- `docs/` : architecture, sécurité, modèles et décisions techniques.

Les familles de modèles candidates incluent notamment Qwen et DeepSeek, ainsi que des modèles ouverts spécialisés pour l'image, l'audio, la vidéo et les embeddings. Leur sélection finale dépendra des licences, des performances mesurées, des besoins matériels et des tests.

## Démarrage du backend

Prérequis : Python 3.11 ou supérieur.

```bash
cd backend
python -m venv .venv
# Linux/macOS
source .venv/bin/activate
# Windows PowerShell
# .venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --reload
```

API locale : http://127.0.0.1:8000  
Documentation interactive : http://127.0.0.1:8000/docs  
Contrôle de santé : http://127.0.0.1:8000/health

## Configuration

Copier `.env.example` vers `.env` et adapter les valeurs. Ne jamais committer de secrets, clés privées, jetons ou poids de modèles.

## État actuel

Ce dépôt contient le socle initial du projet. Les fournisseurs de modèles, l'authentification, les fonctions multimodales et l'application mobile ne doivent être considérés comme opérationnels qu'après leur implémentation, leurs tests et leur déploiement réels.

## Feuille de route

1. Socle backend, configuration et tests.
2. Contrats API et gestion des utilisateurs/sessions.
3. Couche d'adaptation pour modèles ouverts auto-hébergés.
4. Interface mobile Flutter.
5. Fonctions texte, image, audio et vidéo selon disponibilité des modèles.
6. Observabilité, sécurité, optimisation et déploiement.

## Contribution

Toute contribution doit inclure des tests pertinents, une documentation à jour et une vérification des licences des dépendances et modèles ajoutés.
