# Shrooom — Spécification de design

La [planche HTML éditable](../design/index.html) illustre l’app Flutter. Pour le comportement exact, le code dans `app/lib/features/` fait foi, et les libellés français viennent de [`app/lib/l10n/app_fr.arb`](../app/lib/l10n/app_fr.arb). Ouvrir `design/index.html` dans un navigateur pour consulter les maquettes ; « Lancer la démo » permet de parcourir les flux principaux. Les dates, coordonnées, récoltes et filtres mis en scène sont des exemples.

## Navigation et écrans

Trois onglets : **Accueil · Champignons · Carte**. Dans **Champignons**, le segment **Espèces** ouvre le catalogue embarqué par défaut ; **Récoltes** ouvre le journal personnel. Il n’y a ni onglet « Guide », ni création libre d’espèce dans le parcours d’enregistrement.

| Écran | État représenté |
|---|---|
| 01 | Accueil — récoltes du jour, ajout de photo ou `+1`, bouton d’enregistrement |
| 02 | Espèces — catalogue hors ligne, recherche, filtres, statuts et étoiles |
| 03 | Récoltes — journal groupé par date, quantités et identifications incertaines |
| 04 | Mes récoltes de cette espèce — photos et lien carte, depuis la fiche ou l’accueil |
| 05 | Carte filtrée sur une espèce |
| 06 | Enregistrement 1/3 — photos optionnelles |
| 07 | Enregistrement 2/3 — aucune espèce sélectionnée, bouton Continuer désactivé |
| 08–10 | Enregistrement 3/3 — Repère, Cercle, Zone |
| 11 | Carte des spots — vue non filtrée |
| 12–13 | Espèces — favoris et recherche par alias combinés avec le filtre de comestibilité ; favoris vides |
| 14–15 | Fiche de référence — en-tête, carrousel et récoltes ; suite du même défilement avec saison, texte enrichi, références ouvertes et sources |
| 16 | Choisir une espèce — même catalogue, avec un accès distinct à la fiche |
| 17–18 | Détail puis modification d’une récolte, avec réattribution d’espèce |
| 19 | Enregistrement 2/3 — espèce sélectionnée et bouton Continuer actif |
| 20–21 | Recherche sans résultat ; fiche sans photo ni saison et à la comestibilité non renseignée |
| 22–23 | Catalogue en cours de chargement ; échec du chargement avec « Réessayer » |
| 24 | Espèces — filtre De saison et fin du rail de filtres |

## Catalogue et journal

- Le catalogue est utilisable sans connexion. La recherche accepte le nom français, le nom scientifique et les alias ; elle ne crée jamais d’espèce. Une ligne présente la miniature ou son substitut, le nom affiché, le nom scientifique s’il diffère, le statut de comestibilité et une étoile indépendante.
- Le rail défile horizontalement : Favoris, Toutes, Comestible, Toxique, Mortel, Discuté, Non renseigné, De saison. Un seul statut à la fois ; Favoris et De saison peuvent se combiner avec ce statut et la recherche. Le total du catalogue reste visible, avec un compteur distinct au-dessus des résultats filtrés. L’absence de favoris est distinguée d’une recherche sans correspondance.
- Dans le catalogue, toucher la ligne ouvre la fiche ; toucher l’étoile ne change pas d’écran. Dans le sélecteur, la ligne choisit l’espèce et revient au formulaire ; le bouton d’information ouvre la fiche sans choisir. Le sélecteur est partagé entre l’enregistrement et la modification d’une récolte.
- Le journal affiche uniquement les récoltes personnelles, regroupées par date. Chaque ligne ouvre le détail de la récolte. Toucher le nom dans ce détail ouvre la fiche de référence. La modification permet de sélectionner une autre espèce, d’ajuster la date et l’heure, la quantité et l’incertitude, puis d’enregistrer.
- « Mes récoltes de cette espèce » ne s’affiche sur une fiche que si des récoltes de cette espèce existent. Cette page personnelle regroupe les photos (ou les substituts) par jour ; le compteur indique la somme des quantités, pas le nombre de photos. Le lien « Voir toutes les récoltes » ouvre la carte filtrée quand des récoltes sont localisées.

## Fiche de référence

La fiche défile sans barre d’onglets : retour et étoile, nom et nom scientifique, bandeau de statut et précisions disponibles, puis avertissement. La fiche, son statut et ses photos ne servent pas à décider de consommer un champignon.

- Le carrousel contient de une à dix photos quand elles sont disponibles. Balayage horizontal ou chevrons ; le compteur et le crédit cliquable de chaque image suivent la photo affichée. Si aucune photo n’est disponible, un substitut est affiché.
- Une carte présente douze cases mensuelles, un résumé de saison et les observations GBIF quand la saison est connue, ainsi que l’écologie si elle est renseignée. La présence d’un mois reflète les observations, pas une garantie de présence sur le terrain.
- Les extraits de Wikipédia conservent notamment emphase, italiques, liens et listes. Les sections varient selon l’espèce et les données disponibles. « Références » est repliable ; un renvoi bibliographique peut ouvrir cette section. « Sources et crédits » reste distinct, avec l’article de Wikipédia, les sources de statut disponibles et la provenance des noms et observations. Ouvrir un lien externe n’est pas nécessaire pour afficher la fiche.

## Enregistrement et carte

1. **Photo** : appareil photo ou galerie système, plusieurs images possibles ; poursuivre sans photo est permis.
2. **Espèce** : sélection obligatoire dans le catalogue. L’identification peut être marquée « à vérifier ». La quantité, la date et l’heure sont éditables.
3. **Lieu** : repère, cercle ajustable ou zone d’au moins trois points. La zone permet de retirer le dernier point. Un lieu peut être prérempli depuis la photo ou la position actuelle. On peut enregistrer sans lieu ; la récolte reste alors dans le journal. Les modes du formulaire ne sont pas des outils de création directe depuis l’onglet Carte.

La carte affiche les récoltes et spots, permet de filtrer par espèce et de recentrer sur la position de l’utilisateur. Le fond cartographique dessiné dans la planche est une illustration statique ; le crédit OpenStreetMap représente celui des tuiles de l’app. La démo simule les actions principales sans accéder à l’appareil photo, à la localisation ou à une base de données.

## Système visuel et fichiers de la planche

- Cadre de référence 390 × 844, zones système simulées. Typographie Fraunces pour les titres et Nunito Sans pour l’interface. Fond `bg`, cartes `surface`, action principale `forest`, textes `ink` et `muted`. Les statuts gardent une distinction textuelle en plus de leurs couleurs. Les tokens Flutter sont définis dans `app/lib/core/theme/`.
- `design/index.html` contient les écrans HTML/CSS/SVG et le script de démo ; `design/assets/fonts/` et `design/assets/stock/` restent locaux. Les photos stock figurent des récoltes personnelles ; leurs crédits sont dans `design/assets/stock/credits.json`.
- Les exemples du catalogue de la planche du dépôt pointent vers des fichiers WebP déjà présents sous `../app/assets/catalogue/photos/`. L’espace de design **Shrooom - Interfaces** contient les mêmes fichiers copiés sous `assets/catalogue/photos/`, et son HTML utilise ce préfixe. Les crédits Wikimedia et les extraits attribués sont des instantanés des fiches dans `app/assets/catalogue/species/`, pas une lecture dynamique du catalogue. La démo utilise un échantillon et montre jusqu’à dix vues créditées du Cèpe de Bordeaux ; le plafond de dix concerne l’app.
- Après une régénération du catalogue, actualiser la planche du dépôt depuis `app/assets/catalogue/` (vignettes, statuts, galeries et crédits), puis copier dans l’espace de design les fichiers référencés par `../app/assets/catalogue/photos/` vers `assets/catalogue/photos/` et écrire le HTML en remplaçant ce préfixe. Vérifier que chaque fichier référencé existe et correspond au crédit affiché. Aucun accès au catalogue complet n’est requis par la démo.
