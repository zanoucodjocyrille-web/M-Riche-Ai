# Architecture initiale

## Vue d'ensemble

L'architecture sépare le client mobile, l'API publique, l'orchestration des tâches IA et les serveurs de modèles.

```text
Flutter mobile
     |
     v
FastAPI backend ---- PostgreSQL (données métier)
     |               Redis (cache / tâches)
     v
Model adapters
     |
     v
Self-hosted open-weight model runtimes
```

## Règles structurantes

1. Le client mobile ne communique jamais directement avec les serveurs de modèles.
2. Les identifiants, quotas, permissions et validations sont gérés côté backend.
3. Chaque modèle est enregistré avec sa source, sa version, sa licence et ses limites d'usage.
4. Les appels aux modèles doivent avoir des délais d'attente, une gestion d'erreurs et des limites de ressources.
5. Une fonction n'est annoncée comme disponible qu'après un test de bout en bout sur une infrastructure réelle.

## Modèles

Qwen et DeepSeek sont des pistes candidates, pas des dépendances déjà déployées. Toute intégration doit vérifier la licence exacte du checkpoint choisi et documenter les exigences matérielles.

## Données et confidentialité

Définir avant mise en production la politique de conservation, suppression, chiffrement, journalisation et consentement. Éviter de journaliser les prompts ou données personnelles par défaut.
