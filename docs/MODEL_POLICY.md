# Politique de sélection des modèles

Aucun modèle ne devient un moteur de production sur la seule base de sa popularité ou de son nom de famille.

## Dossier obligatoire par modèle

- Nom exact du dépôt et identifiant du checkpoint.
- Éditeur et URL de la source officielle.
- Version ou commit immuable.
- Licence du code et licence des poids, séparément.
- Autorisation commerciale, restrictions d'usage et obligations d'attribution.
- Langues évaluées, notamment français et langues africaines ciblées.
- Taille des poids, précision/quantification et mémoire GPU mesurée.
- Runtime et version compatibles.
- Résultats de tests de qualité, sécurité et latence.
- Procédure de mise à jour et de retour arrière.

## Évaluation détaillée

Voir [l'étude du moteur IA auto-hébergé](SELF_HOSTED_AI_ENGINE.md) pour les besoins matériels, les runtimes et la matrice de licences préliminaire.

## Candidats à évaluer (non activés)

| Domaine | Candidats | Point de contrôle |
|---|---|---|
| Chat | Qwen, DeepSeek, Llama | Licence exacte du checkpoint, qualité FR, mémoire et débit |
| Image | FLUX, Stable Diffusion | Licence des poids, restrictions commerciales, VRAM |
| Vidéo | Wan | Licence/version exacte, VRAM, durée et coût GPU |
| Speech-to-text | Whisper et alternatives | Licence, langues réellement évaluées, latence |
| Text-to-speech | Piper et alternatives maintenues | Licence des voix, couverture linguistique |
| Embeddings | BGE, Qwen Embeddings | Licence, qualité du retrieval FR et dimension |

Les noms ci-dessus sont des pistes d'étude et ne constituent pas une validation juridique ni une déclaration de compatibilité commerciale. La licence doit être relue sur la fiche officielle de chaque version précise avant téléchargement ou exploitation.

## Règles d'exploitation

- Les poids sont stockés dans un registre ou stockage de modèles externe au dépôt Git.
- Les services d'inférence sont isolés du backend métier.
- Aucun endpoint ne renvoie de réponse générée si aucun moteur réel n'est disponible.
- Les métriques GPU, files d'attente et limites de concurrence sont obligatoires avant ouverture publique.
