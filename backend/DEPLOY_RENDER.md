# Préparer le backend M'RICHE AI sur Render

Ce guide prépare le service pour conserver les poids des modèles hors du conteneur. Il ne déploie rien automatiquement et ne modifie pas le service Render.

## 1. Prérequis impératif : disque persistant

Dans Render, ouvrir le service backend puis **Disks** et créer/attacher un disque persistant monté exactement sur :

`/var/data`

Prévoir au moins 20 Go pour commencer avec un petit modèle et son environnement Python CPU ; augmenter la capacité si plusieurs modèles sont installés. La taille réelle nécessaire dépend du modèle, de PyTorch et des dépendances.

**Important :** les instances gratuites Render ne fournissent pas de disque persistant attachable. Un service gratuit ou utilisant seulement le disque éphémère perdra les modèles et la base SQLite au redémarrage/redéploiement. Il faut un type d'instance et une offre qui autorisent les disques persistants, ou un autre hébergeur avec volume durable.

## 2. Configuration du service

Pour un test isolé, configurer le service Render pour déployer la branche :

`feat/universal-model-manager-phase-2`

Ne pas remplacer la branche de production avant validation et fusion des PR.

Configuration Docker :
- Root Directory : `backend`
- Dockerfile Path : `backend/Dockerfile` si la racine du dépôt reste la racine ; sinon `Dockerfile` si Render utilise `backend` comme Root Directory.
- Health Check Path : `/health`

Le Dockerfile prépare `/var/data` et configure les chemins par défaut. Le disque doit être monté avant le démarrage. Après montage, vérifier que l'utilisateur du conteneur peut écrire dans `/var/data`.

## 3. Variables d'environnement et secrets

Définir dans Render :

- `APP_ENV=production`
- `HOST=0.0.0.0`
- `PORT=8000`
- `MODEL_MANAGER_STORAGE_DIR=/var/data/models`
- `MODEL_MANAGER_DB_PATH=/var/data/model_manager.sqlite3`
- `MODEL_MANAGER_MIN_FREE_BYTES=5000000000`
- `MODEL_MANAGER_DEPENDENCY_TIMEOUT_SECONDS=3600`
- `MODEL_MANAGER_ADMIN_TOKEN` : générer une longue valeur aléatoire et la conserver comme secret.
- `HF_TOKEN` : facultatif, secret Hugging Face uniquement si le modèle exige une authentification ou une licence acceptée.

Ne jamais mettre les jetons dans GitHub, dans le code Flutter, dans une capture d'écran ou dans un fichier public. Ne pas transmettre le jeton administrateur à d'autres personnes.

## 4. Contrôle après déploiement

1. Ouvrir `https://TON-SERVICE.onrender.com/health` : réponse attendue `{"status":"ok","service":"m-riche-ai-api"}`.
2. Ouvrir `/api/v1/model-manager/overview` : le moteur de gestion doit indiquer la phase 2.
3. Vérifier les variables de stockage et les permissions du disque dans les logs.
4. Lancer d'abord uniquement `Qwen/Qwen3-0.6B`, après vérification de l'espace disponible.
5. Vérifier que les fichiers restent présents après un redémarrage du service.

Les routes de démarrage/suppression d'installation exigent `Authorization: Bearer <MODEL_MANAGER_ADMIN_TOKEN>`.

## 5. Limites du moteur actuel

L'installateur crée un environnement isolé, télécharge les poids depuis Hugging Face et installe PyTorch CPU ainsi que Transformers. Cela peut consommer plusieurs gigaoctets et prendre du temps. Aucun GPU/CUDA n'est installé automatiquement. La validation réelle de génération et la sélection d'un runtime actif appartiennent à la phase suivante.

Le statut `installed` confirme le téléchargement et l'installation des paquets, pas encore un test d'inférence réussi.
