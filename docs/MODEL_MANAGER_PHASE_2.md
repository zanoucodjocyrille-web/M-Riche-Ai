# M'RICHE AI Model Manager — Phase 2

## Fonctions livrées dans cette phase

- Téléchargement de modèles du catalogue depuis Hugging Face Hub avec `huggingface_hub`.
- Contrôle du dépôt et de la révision via la liste blanche du catalogue.
- Vérification de l'espace disque libre et estimation de la taille lorsque les métadonnées Hub la fournissent.
- Stockage des poids dans `MODEL_MANAGER_STORAGE_DIR`, hors du dépôt Git et hors de l'application mobile.
- Création d'un environnement Python virtuel par modèle/révision.
- Installation des dépendances Transformers dans cet environnement isolé.
- Suivi des états `queued`, `checking`, `downloading`, `dependencies`, `installed` et `failed`.
- Suppression contrôlée des fichiers du modèle et de son environnement.

## API

Toutes les opérations qui modifient le serveur exigent `Authorization: Bearer <MODEL_MANAGER_ADMIN_TOKEN>`.

- POST `/api/v1/model-manager/installations` — corps JSON `{"model_id":"Qwen/Qwen3-0.6B","revision":"main"}`; démarre une tâche et retourne son identifiant.
- GET `/api/v1/model-manager/installations` — liste des installations.
- GET `/api/v1/model-manager/installations/{installation_id}` — état et progression.
- DELETE `/api/v1/model-manager/installations/{installation_id}` — supprime une installation terminée/échouée.

## Configuration serveur

- `MODEL_MANAGER_STORAGE_DIR` : disque persistant destiné aux poids et environnements.
- `MODEL_MANAGER_MIN_FREE_BYTES` : espace à conserver libre (défaut 2 Go).
- `MODEL_MANAGER_DEPENDENCY_TIMEOUT_SECONDS` : délai maximal pip (défaut 30 minutes).
- `MODEL_MANAGER_DB_PATH` : base SQLite de métadonnées.
- `MODEL_MANAGER_ADMIN_TOKEN` : secret d'administration.
- `HF_TOKEN` : facultatif, secret Hugging Face pour les dépôts privés ou soumis à acceptation.

## Sécurité et limites

L'API n'accepte que les modèles présents dans le catalogue et n'exécute pas de commande arbitraire fournie par le client. Les dépendances sont installées dans un environnement virtuel séparé, avec une liste de paquets maintenue côté serveur. Ne jamais exposer le jeton Hugging Face dans Flutter ni dans Git.

Le téléchargement et pip nécessitent une machine serveur avec réseau, espace disque persistant, mémoire et temps d'exécution suffisants. Un hébergement gratuit/éphémère peut interrompre l'opération ou perdre les fichiers ; cette phase ne crée pas de capacité gratuite illimitée. L'état `installed` confirme le téléchargement et les dépendances, pas encore la capacité à charger/générer : les tests de runtime sont la phase suivante.

L'installateur initial cible le runtime Transformers. Il ne télécharge pas les formats GGUF/llama.cpp et n'installe pas PyTorch/CUDA automatiquement, car leur choix dépend du matériel et de la plateforme cible.
