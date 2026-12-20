# Déploiement du chat Qwen3-0.6B

## Ce qui est prêt dans le code

- L'application Flutter ouvre maintenant un écran M’RICHE CHAT.
- L'écran envoie l'historique de la conversation au backend FastAPI.
- Le backend relaie les requêtes vers une API de modèle compatible avec le format OpenAI.
- Le service `inference/` télécharge le checkpoint officiel `Qwen/Qwen3-0.6B` depuis Hugging Face au premier démarrage, puis le charge avec Transformers sur CPU.
- Les poids sont conservés dans `MODEL_DIR`, qui doit pointer vers un disque persistant monté sur le serveur d'inférence.

## 1. Déployer le runtime d'inférence

Créer un service web distinct à partir du même dépôt GitHub avec :
- Root Directory : `inference`
- Dockerfile : `inference/Dockerfile`
- Port : `8001`
- Disque persistant monté sur `/models`
- `HF_MODEL_ID=Qwen/Qwen3-0.6B`
- `MODEL_DIR=/models/qwen3-0.6b`
- `MAX_NEW_TOKENS=512`

Le premier démarrage télécharge les poids et les fichiers tokenizer/configuration directement depuis Hugging Face. Le téléchargement nécessite une connexion Internet et plusieurs Go d'espace libre. Les démarrages suivants réutilisent le volume.

**Ressources :** ce runtime CPU charge le modèle en FP32 pour la compatibilité. Prévoir 8 Go de RAM ou davantage et un stockage persistant d'au moins 4 Go. Un service Render gratuit ou de faible mémoire n'est pas adapté. Vérifier le coût et les limites du plan avant de créer ce service. Le backend API existant peut rester séparé sur Render.

## 2. Relier le backend Render

Dans les variables d'environnement du service backend, définir :

```env
MODEL_GATEWAY_URL=https://ADRESSE-PRIVEE-OU-HTTPS-DU-RUNTIME
MODEL_GATEWAY_TIMEOUT_SECONDS=120
```

Remplacer la valeur d'exemple par l'adresse réelle du service d'inférence. Ne pas rendre le runtime accessible publiquement sans contrôle d'accès ; préférer le réseau privé entre services ou ajouter une authentification avant une exposition publique.

## 3. Relier l'application Flutter

Compiler l'application en passant l'URL réelle du backend Render :

```bash
flutter build apk --dart-define=API_BASE_URL=https://ADRESSE-REELLE-DU-BACKEND-RENDER
```

Ne pas mettre l'URL du runtime Qwen dans l'application mobile. Le téléphone doit uniquement contacter le backend FastAPI.

## 4. Vérifier

- Runtime : ouvrir `/health` et vérifier `model_loaded: true`.
- Backend : ouvrir `/health`.
- Backend : ouvrir `/api/v1/system/capabilities` et vérifier que `chat.available` est vrai après configuration.
- Envoyer un message depuis M’RICHE CHAT et vérifier qu'une réponse Qwen est affichée.

Une réponse 503 du backend signifie que `MODEL_GATEWAY_URL` n'est pas configuré. Une réponse 502/504 indique un problème de connexion ou de délai avec le runtime. Ne pas annoncer le chat opérationnel avant un vrai test de bout en bout.
