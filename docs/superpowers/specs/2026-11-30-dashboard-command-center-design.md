# Dashboard « poste de commande » — design

## Intention
La page d'accueil (après connexion) est jugée trop simple. Elle doit devenir un tableau de bord premium, inspiré des dashboards Dribbble, dont le rôle premier est **d'agir** : poser une question à Nosia, puis reprendre un travail en cours. Le pilotage (sources, usage) est secondaire.

## Objectifs
- Écrire à Nosia dès l'arrivée, sans clic intermédiaire.
- Reprendre la dernière conversation et les notes récentes en un clic.
- Voir d'un coup d'œil la santé de l'espace (sources, usage sur 7 jours).
- Un rendu « premium » : composition soignée, chiffres en Raleway, mini-courbes qui se dessinent, survols travaillés.

## Non-objectifs
- Pas de nouveau tableau d'analytics : la page d'usage détaillée existe déjà.
- Pas de personnalisation (déplacer ou masquer des tuiles).
- Pas de nouvelles données ni de migration.

## Anti-objectifs (échec même si ça « marche »)
- Halo dégradé, néon, couleurs vives décoratives (interdits par Sauge Atelier).
- Plusieurs boutons primaires qui se battent : un seul vert d'action, le bouton d'envoi.
- Une page lente : pas de requête par ligne (N+1), requêtes bornées.

## Contraintes
- Design system Sauge Atelier (`docs/design-system.md`) : tokens uniquement, composants `ds-`, mouvement avec alternative « reduced motion », textes en en/fr, test de conformité vert.
- Tout est limité au compte actif ; les conversations restent privées à leur auteur.
- Logique dans les modèles, contrôleur fin.

## Approches considérées
- **A. Poste de commande** — composer en tête, « Reprendre » + colonne « Votre espace ». **Choisie** : l'action est en premier, le pilotage reste secondaire.
- B. Grille en tuiles (bento) — très visuelle, mais l'action principale se dilue parmi des tuiles égales.
- C. Focus — composer centré seul ; trop proche de la page jugée trop simple.

## Design
```
┌────────────────────────────────────────────────────┐
│ Bonjour <prénom> · <compte>                        │
│ ┌────────────────────────────────────────────────┐ │
│ │ Demandez à Nosia…                 [outils] [➤] │ │
│ └────────────────────────────────────────────────┘ │
│ [suggestion] [suggestion] [suggestion]  ⌘K         │
├──────────────────────────────┬─────────────────────┤
│ REPRENDRE                    │ VOTRE ESPACE        │
│ carte : dernière conversation│ Sources (total)     │
│ cartes : 3 notes récentes    │ barre indexées /    │
│ 2 conversations suivantes    │ en cours / échec    │
│                              │ Usage 7 j sparkline │
│                              │ raccourcis (source, │
│                              │ note, recherche)    │
└──────────────────────────────┴─────────────────────┘
```
- **Hero** : salutation selon l'heure + nom du compte ; le vrai composer de chat (`chats/_form`), qui crée une conversation dans le compte actif ; 3 suggestions qui remplissent le composer ; rappel ⌘K pour la recherche.
- **Reprendre** : la dernière conversation en grande carte (titre = première question, date relative), puis les conversations suivantes en lignes ; les notes récentes en cartes (icône, titre, extrait, dossier, date). États vides avec une action chacun.
- **Votre espace** : total des sources avec une barre segmentée indexées / en cours / en échec (lien vers la liste filtrée) ; usage des 7 derniers jours (total + sparkline, lien vers la page d'usage) ; raccourcis secondaires (ajouter une source, nouvelle note).
- **Mouvement** : entrée en cascade courte des cartes, sparkline qui se dessine, survol qui teinte la carte et pousse le chevron ; tout désactivé en reduced motion.
- **Mobile** : une colonne ; composer, puis Reprendre, puis Votre espace.

## Laissé au builder
- Le texte exact des suggestions (en/fr).
- L'objet modèle qui regroupe les données de la page (ex. `Account::Dashboard`), tant que le contrôleur reste fin.
- Les nouveaux motifs ajoutés au stylesheet, à `/design` et au doc design system dans le même changement.
