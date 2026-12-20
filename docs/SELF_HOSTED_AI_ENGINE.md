# Évaluation du moteur IA auto-hébergé

**Statut : étude préliminaire.** Aucun modèle n'est approuvé pour la production, aucun poids n'est téléchargé et aucun runtime n'est activé. Le périmètre est limité aux modèles à poids ouverts exécutés sur une infrastructure contrôlée par M'RICHE AI. Aucune API d'inférence IA propriétaire tierce ne sera utilisée.

## 1. Architecture recommandée

Conserver Render pour l'API FastAPI, l'authentification, les quotas, les tâches et les métadonnées. Ne pas essayer d'exécuter un LLM sur le service web Render standard : notre déploiement actuel ne dispose pas de GPU dédié ni de la mémoire nécessaire.

Déployer le runtime IA séparément sur une machine GPU contrôlée par le projet (serveur possédé ou instance GPU louée avec accès machine/containers, pas un endpoint d'inférence managé). Le backend Render appelle ce runtime privé par HTTPS authentifié, mTLS ou tunnel/VPN. Le mobile ne connaît jamais l'adresse du runtime et ne l'appelle jamais directement.

Flutter → FastAPI sur Render → réseau privé/HTTPS authentifié → serveur GPU M'RICHE AI.

Le serveur GPU héberge le runtime, les poids versionnés hors Git, les métriques et les limites de concurrence. Une API HTTP compatible avec le protocole OpenAI peut être exposée par un runtime auto-hébergé sans appeler les serveurs OpenAI : le protocole n'est pas le fournisseur. Il faut vérifier la destination réseau et garder les endpoints GPU privés.

## 2. Besoins matériels estimatifs

Ces chiffres sont des ordres de grandeur de planification pour l'inférence, pas des minima garantis. La mémoire réelle dépend du checkpoint, du contexte, du batch, du cache KV, du moteur, de la quantification et de la concurrence. Prévoir une marge et mesurer sur la machine cible.

| Charge | Taille typique | VRAM indicative en 4-bit pour les poids | Configuration pratique |
|---|---:|---:|---|
| Chat compact 7–8B | 7–8 milliards | ~5–8 Go | GPU 12–16 Go ; 24 Go préférable |
| Chat 14B | ~14 milliards | ~9–12 Go | GPU 16–24 Go |
| Chat 30–32B | ~30–32 milliards | ~19–24 Go | GPU 32–48 Go |
| Chat 70B | ~70 milliards | ~40–48 Go | GPU 80 Go ou multi-GPU |
| Embeddings / reranking | petit à moyen | ~2–8 Go selon modèle et batch | GPU 8–12 Go ou CPU à faible débit |
| Génération d'images | selon checkpoint/résolution | souvent 12–24 Go ou plus | GPU 24 Go recommandé pour une première cible |
| Génération vidéo | modèles lourds, séquences longues | souvent plusieurs dizaines de Go | GPU 48–80 Go ou multi-GPU, à benchmarker |

La quantification 4-bit réduit la mémoire des poids, mais ne divise pas par quatre toute la mémoire d'exécution. Le cache KV augmente avec la longueur de contexte et le nombre de requêtes simultanées. L'offload CPU peut permettre un démarrage avec moins de VRAM, au prix d'une latence sensiblement supérieure.

### Profil recommandé pour le premier prototype

- 1 GPU NVIDIA de 24 Go VRAM (classe RTX 4090 ou équivalent), ou GPU récent d'au moins 16 Go pour un modèle 8B quantifié.
- CPU 8 cœurs ou plus.
- RAM système 64 Go recommandée (32 Go minimum pour un test compact).
- SSD NVMe 1 To pour runtime, caches, journaux techniques et plusieurs checkpoints quantifiés.
- Linux 64 bits et pilotes NVIDIA/CUDA compatibles avec les versions du runtime.
- Réseau stable et sécurisé entre Render et le serveur GPU.

Ce profil permet de commencer par un modèle de chat 7–8B quantifié, avec concurrence limitée. Il ne permet pas de promettre une génération vidéo confortable. Pour plusieurs utilisateurs, prévoir des GPU additionnels, une file d'attente et des limites par utilisateur.

### Progression matérielle

1. Prototype : une machine GPU 16–24 Go, un modèle 7–8B, 1 à 2 requêtes simultanées, contexte limité.
2. Bêta : 24–48 Go VRAM ou plusieurs GPU selon benchmarks, monitoring, file d'attente, quotas et tests de charge.
3. Production multimodale : pools séparés par type de charge (LLM, image, vidéo, audio) afin qu'une tâche vidéo ne bloque pas le chat.

Render standard peut rester l'API et le plan de contrôle. Le runtime GPU doit être un service distinct. Les coûts exacts dépendront de la région, du tarif GPU, du stockage, du trafic sortant et du taux d'utilisation ; aucun prix fixe n'est supposé ici.

## 3. Candidats et statut des licences

La licence du dépôt de code n'est pas automatiquement celle des poids. La fiche du checkpoint exact, les fichiers LICENSE/NOTICE, les conditions d'utilisation, les données/voix et les restrictions doivent être archivés avec le hash du modèle avant tout usage commercial.

| Usage | Candidat | Indication de licence | Décision actuelle |
|---|---|---|---|
| Chat général | Qwen3-8B | La fiche du checkpoint indique Apache-2.0 ; confirmer le fichier de licence du snapshot exact et les notices | Candidat prioritaire pour benchmark, validation juridique finale requise |
| Chat / raisonnement | DeepSeek-R1 et distillations | Le dépôt officiel DeepSeek-R1 publie une licence MIT ; les distillations Qwen ou Llama peuvent relever de la licence du modèle de base | Ne pas traiter toute la famille comme MIT ; vérifier le checkpoint |
| Speech-to-text | OpenAI Whisper | Code sous MIT dans le dépôt officiel ; conserver les notices et vérifier les conditions du checkpoint | Candidat pour prototype audio |
| Embeddings | BGE-M3 / FlagEmbedding | Dépôt FlagEmbedding sous MIT ; vérifier séparément la fiche et les poids du checkpoint BGE-M3 | Candidat pour recherche documentaire |
| Image | FLUX.1-schnell | Apache-2.0 annoncé pour cette variante ; ne pas confondre avec FLUX.1-dev qui a des conditions différentes | Schnell seulement, après vérification du snapshot exact |
| Vidéo | Wan 2.1 | Licence et conditions du checkpoint exact non validées dans cette étude | Non approuvé |
| TTS | Piper et voix associées | Licence du moteur et licence de chaque voix peuvent différer | Non approuvé avant audit voix par voix |

Liens de référence :
- [Qwen3-8B — fiche du checkpoint](https://huggingface.co/Qwen/Qwen3-8B)
- [DeepSeek-R1 — dépôt officiel et licence du projet](https://github.com/deepseek-ai/DeepSeek-R1)
- [Whisper — dépôt officiel et licence MIT](https://github.com/openai/whisper)
- [FlagEmbedding — dépôt officiel et licence](https://github.com/FlagOpen/FlagEmbedding)
- [FLUX.1-schnell — fiche du checkpoint](https://huggingface.co/black-forest-labs/FLUX.1-schnell)
- [Wan — dépôt officiel](https://github.com/Wan-Video/Wan2.1)

Cette matrice est une présélection technique, pas un avis juridique. Les licences et fiches peuvent évoluer. Au moment du téléchargement, enregistrer le commit/snapshot exact, la licence complète, la date de vérification et le hash SHA-256 des fichiers. En cas d'ambiguïté, bloquer l'usage commercial plutôt que supposer qu'il est autorisé.

### Modèles à ne pas retenir par défaut

- Checkpoint « research only », « non-commercial » ou avec restrictions incompatibles avec le produit.
- Variante distillée si la licence du modèle de base n'a pas été vérifiée.
- Poids tiers sans provenance, licence et checksum.
- Voix TTS ou jeu de données dont les droits de redistribution et d'usage commercial sont inconnus.

## 4. Runtime et pile logicielle

Pour le chat, vLLM est un candidat pour serveur GPU NVIDIA, débit et batching ; vérifier la compatibilité exacte du checkpoint et de CUDA. llama.cpp est une alternative légère avec quantification GGUF, utile pour un prototype ou une VRAM limitée. Transformers est utile pour l'évaluation et les benchmarks, sans être nécessairement le serveur final.

Ne pas installer plusieurs runtimes en production avant d'avoir choisi un chemin et mesuré latence, tokens/seconde, mémoire et stabilité.

Chaque runtime doit être derrière une interface interne indépendante du modèle concret, avec timeouts, limites de tokens et de prompt, annulation, streaming contrôlé, et file de tâches distincte pour les médias longs. Le registre de modèles doit stocker nom exact, version immuable, licence, hash, runtime, VRAM mesurée, langues testées et statut d'approbation. Suivre VRAM, utilisation GPU, temps d'attente, tokens/seconde, erreurs et concurrence.

## 5. Validation avant activation

1. Audit de licence du code, des poids, des données, des voix et des composants de distribution.
2. Vérification de provenance et hash SHA-256 des poids.
3. Benchmark français et anglais, puis langues africaines ciblées avec un jeu de tests évalué localement. Ne pas annoncer une langue sans mesure.
4. Tests de sécurité : prompt injection, divulgation de données, abus, contenu dangereux et limites de sortie.
5. Mesure de latence p50/p95, tokens/s, VRAM, débit, coût par requête et comportement sous charge.
6. Test de panne GPU, indisponibilité réseau, surcharge et reprise.
7. Validation de la conservation, de la suppression et de la non-journalisation des prompts sensibles.

## 6. Plan d'exécution

- Phase A — preuve de faisabilité : benchmark Qwen3-8B quantifié sur une machine GPU ; pas de données personnelles réelles.
- Phase B — service d'inférence : conteneur runtime privé, endpoint interne, authentification machine-à-machine et health check.
- Phase C — backend : adaptateur de modèle, timeouts, streaming, quotas et état réel des capacités.
- Phase D — bêta : tests de charge, évaluation linguistique, monitoring et procédure de rollback.
- Phase E — multimodal : ajouter séparément embeddings, STT/TTS, image puis vidéo après audits et budgets dédiés.

## 7. Décision proposée

Commencer uniquement par un LLM 7–8B quantifié, en privilégiant Qwen3-8B comme premier candidat à benchmarker, sous réserve de l'audit final de la licence du snapshot exact. Ne télécharger aucun poids dans GitHub. Ne pas activer le chat public tant que le serveur GPU, la sécurité, les quotas, la qualité linguistique et les tests de charge ne sont pas validés.

**État réel :** aucune inférence IA n'est déployée. Cette documentation prépare la décision ; elle ne constitue pas une intégration ni une preuve de fonctionnement.
