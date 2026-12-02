# Nosia — captures marketing

Captures de l’application sur des données de démonstration fictives (« Atelier Lumen »),
jamais sur une vraie base. Bureau : 1440 × 900 en Retina (2880 × 1800 px). Mobile : 390 × 844 en @3x (1170 × 2532 px).

- `fr/` : interface en français, `en/` : interface en anglais.
- Les fichiers `-sombre` sont en thème sombre.
- `01–14` : bureau, `20–25` : mobile.

| Fichier | Écran |
| --- | --- |
| 01-connexion | Écran de connexion |
| 02-accueil | Accueil : poser une question, reprendre son travail |
| 03-conversation | Réponse de Nosia avec ses sources citées |
| 04-extrait-cite | Le passage cité, replacé dans son document |
| 05-sources | Bibliothèque de sources (documents, textes, sites, Q&R) |
| 06-notes | Éditeur de notes |
| 07-nouvelle-conversation | Nouvelle conversation |
| 08-recherche | Recherche globale |
| 09-historique-cmd-k | Historique des conversations (⌘K) |
| 10-source-detail | Détail d’une source |
| 11-liste-des-notes | Liste des notes |
| 12-reglages | Réglages |
| 13-catalogue-mcp | Catalogue de connecteurs MCP |
| 14-consommation | Consommation et impact environnemental |
| 20–25 | Mobile : accueil, conversation, sources, notes, extrait cité, navigation |

## Régénérer

```bash
MARKETING_SCREENSHOTS=1 MARKETING_LOCALE=fr bin/rails test test/system/marketing_screenshots_test.rb
MARKETING_SCREENSHOTS=1 MARKETING_LOCALE=en bin/rails test test/system/marketing_screenshots_test.rb
```

Le contenu de démonstration est défini dans `test/system/marketing_screenshots_test.rb` (`seed_demo`).
