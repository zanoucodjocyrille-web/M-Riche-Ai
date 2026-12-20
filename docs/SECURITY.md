# Exigences de sécurité

- Ne jamais stocker de secrets ou de fichiers `.env` dans Git.
- Ne jamais committer les poids de modèles ou jeux de données sensibles.
- Valider et limiter la taille des entrées utilisateur et des fichiers téléversés.
- Ajouter authentification, autorisation et quotas avant toute exposition publique.
- Utiliser HTTPS en production et protéger les communications internes.
- Définir des règles de conservation et suppression des données.
- Journaliser les événements techniques sans enregistrer inutilement les contenus privés.
- Scanner les dépendances et vérifier les licences avant chaque mise en production.
- Ne jamais présenter un statut de santé API comme preuve que les modèles IA sont disponibles.
