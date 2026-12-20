# Qwen3-0.6B — emplacement du modèle

Ce dossier contient uniquement la configuration et la documentation du modèle.

## Important : ne pas téléverser les poids dans GitHub

Ne placez pas ici les fichiers volumineux du modèle (`*.gguf`, `*.safetensors`, `*.bin`, `*.pt`, etc.). Ils ne doivent pas être commités dans le dépôt Git : ils seront stockés sur le serveur qui exécutera l'inférence, dans un volume persistant monté par le runtime.

## Modèle prévu

- Dépôt officiel : https://huggingface.co/Qwen/Qwen3-0.6B
- Format envisagé pour un serveur léger : GGUF quantifié (par exemple Q4_K_M), à condition de choisir une conversion fiable et compatible avec llama.cpp.
- Runtime envisagé : llama.cpp pour GGUF. Les fichiers Safetensors Hugging Face nécessitent un runtime compatible différent, tel que Transformers/vLLM, et davantage de ressources.

## Prochaine étape

Avant le transfert, confirmer le format exact des fichiers téléchargés et le matériel du serveur cible (RAM, CPU/GPU, stockage). Le déploiement téléchargera ou montera les poids dans un répertoire externe, par exemple `/opt/mriche-ai/models/qwen3-0.6b`, puis le backend FastAPI appellera le runtime. Ce chemin est un chemin sur le serveur, pas une adresse web d'upload.

Ne jamais ajouter de secrets, jetons Hugging Face ou poids de modèle à Git.
