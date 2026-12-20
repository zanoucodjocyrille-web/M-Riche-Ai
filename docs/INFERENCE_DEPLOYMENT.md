# Déploiement gratuit du moteur Qwen sur Hugging Face Spaces

## Architecture

- GitHub conserve le code de M'RICHE AI.
- Hugging Face Spaces héberge un petit service Docker qui télécharge le modèle public `Qwen/Qwen3-0.6B` depuis Hugging Face au démarrage.
- Render Free conserve uniquement le backend FastAPI et relaie les messages vers le Space.
- L'application Flutter contacte exclusivement le backend Render.

Aucun poids de modèle n'est commité dans GitHub ni embarqué dans l'application mobile.

## Faisabilité et limites du forfait gratuit

Un Space peut être créé avec le matériel CPU gratuit proposé dans l'interface Hugging Face. Les ressources exactes et la disponibilité peuvent évoluer : vérifier les limites affichées au moment de la création.

À prévoir :
- Le Space gratuit peut se mettre en veille après une période d'inactivité. La première requête après veille peut être lente ou expirer pendant le réveil.
- Le disque local du Space gratuit n'est pas un stockage persistant garanti. Le modèle peut être téléchargé à nouveau après redémarrage ou reconstruction.
- Qwen3-0.6B est un petit modèle, mais Transformers en FP32 nécessite plusieurs Go de mémoire et le CPU peut générer les réponses lentement. Il faut vérifier que le Space démarre réellement avec la RAM disponible.
- Ce montage est un essai à faible coût, pas une promesse de disponibilité 24 h/24 ni de débit de production. Le matériel gratuit peut être limité ou modifié par Hugging Face.
- Le dépôt du modèle est public, donc aucun jeton Hugging Face n'est requis pour le télécharger. Le jeton d'accès à notre API est distinct et doit rester secret.

## 1. Créer le Space

1. Ouvrir https://huggingface.co/new-space et se connecter.
2. Nom suggéré : `mriche-ai-qwen-runtime`.
3. Choisir **Docker** comme SDK.
4. Choisir le matériel CPU gratuit proposé, si disponible.
5. Créer le Space.

Le dossier source prêt à copier se trouve dans GitHub :
`spaces/qwen-runtime/`

Copier les quatre fichiers de ce dossier à la racine du dépôt du Space :
- `README.md`
- `Dockerfile`
- `requirements.txt`
- `app.py`

Le fichier `README.md` contient les métadonnées Docker du Space et fixe le port 7860.

## 2. Ajouter le secret au Space

Dans les paramètres du Space, ajouter un **Secret** :
- Nom : `MRICHE_SPACE_TOKEN`
- Valeur : générer une longue valeur aléatoire (au moins 32 caractères).

Ne pas mettre cette valeur dans GitHub, dans le code Flutter, dans un fichier README public ou dans une capture d'écran. L'API de génération refuse les requêtes sans ce Bearer token.

## 3. Attendre le premier démarrage

Le Space télécharge automatiquement le modèle public `Qwen/Qwen3-0.6B` depuis son dépôt officiel et le charge en mémoire. Sur le matériel gratuit, cette étape peut prendre plusieurs minutes ou échouer si les ressources sont insuffisantes.

Quand le Space indique **Running**, vérifier :
`https://NOM-UTILISATEUR-mriche-ai-qwen-runtime.hf.space/health`

La réponse doit contenir `"model_loaded": true`. L'adresse exacte est celle affichée dans la page du Space.

## 4. Configurer le backend Render Free

Dans les variables d'environnement du service FastAPI existant, ajouter :
- `MODEL_GATEWAY_URL` = URL HTTPS exacte du Space, sans `/v1/chat/completions`.
- `MODEL_GATEWAY_TOKEN` = exactement la même valeur secrète que `MRICHE_SPACE_TOKEN`.
- `MODEL_GATEWAY_TIMEOUT_SECONDS` = `360`.

Redéployer le backend Render après avoir enregistré les variables.

## 5. Construire et tester l'application mobile

Construire l'APK avec l'adresse réelle du backend Render :

```bash
flutter build apk --dart-define=API_BASE_URL=https://ADRESSE-REELLE-DU-BACKEND-RENDER
```

Tester une conversation après que le Space soit à l'état **Running**. Le premier appel après une veille peut nécessiter une nouvelle tentative.

## Sécurité et limites

- Ne jamais mettre `MRICHE_SPACE_TOKEN` dans l'application mobile.
- Ne pas partager publiquement le jeton.
- Le point `/health` ne révèle que l'état du modèle et ne permet pas de générer du texte.
- Le Space est un service externe d'hébergement/infrastructure, mais le modèle reste Qwen open-weight ; nous n'utilisons pas d'API commerciale d'un fournisseur d'IA.
- Avant d'annoncer M'RICHE CHAT opérationnel, faire un vrai test via Render et Flutter.
