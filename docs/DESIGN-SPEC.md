> Extrait contractuel de la planche `design/index.html` (11 écrans, V1). Régénéré depuis OpenDesign si la planche évolue.

# Shrooom — Spécification de design (implémentation Flutter, V1)

> Sources : planche `design/index.html` (« Shrooom — Premier jet design », sous-titre « V1 — champignons & carte · 11 écrans »), son extraction texte `/tmp/design-screens.txt`, le script de démo embarqué dans la planche, et un screenshot Open Design (antérieur à la version HTML actuelle, voir §4).
> Rien de ce qui suit n'est inventé : quand une information manque dans les sources, c'est signalé comme **[non spécifié]**.

**Correction importante sur le périmètre** : la planche compte **11 écrans** (numérotés 01 à 11), pas 12. Il n'existe **ni écran « galerie » dédié, ni carte flottante de spot affichée, ni bouton +1 sur la carte**. La « galerie » n'apparaît que comme bouton « Choisir dans la galerie » (sélecteur photo système) à l'étape 1. Une classe CSS `.spot-card` (carte flottante de spot) existe dans la feuille de style mais **n'est utilisée dans aucun écran** (voir §4).

Principe produit (déjà validé en amont) : app **100 % locale** ; une espèce est un **nom libre saisi par l'utilisateur** ; aucune donnée champignon embarquée, aucune fiche catalogue. La « Page espèce » (écran 04) ne montre que les trouvailles de l'utilisateur.

---

## 1. Design system global

### 1.1 Palette (tokens CSS → usage)

| Token | Hex | Usage observé |
|---|---|---|
| `bg` | `#F6F1E4` | Fond d'écran (aussi `--phone-screen-bg`) |
| `surface` | `#FDFAF1` | Cartes, barre d'onglets, pied de flux, boutons secondaires, champ de recherche, bulles de label carte, contour blanc des pins |
| `surface-2` | `#EFE7D2` | Fond du contrôle segmenté, fond des pastilles de quantité `×N`, interrupteur désactivé |
| `ink` | `#252E20` | Texte principal, titres |
| `muted` | `#5E6850` | Sous-titres, eyebrow, onglets inactifs, segments inactifs, « Annuler », méta-textes, icônes secondaires |
| `forest` | `#2C5134` | Couleur d'action : bouton primaire, onglet actif, étapes actives du stepper, interrupteur actif, bouton +1, lien retour, pin de localisation, zones de spot, position utilisateur |
| `forest-deep` | `#22402A` | Nom de marque, texte bouton secondaire, texte de la puce filtre, survol du +1 |
| `forest-tint` | `#E3EAD5` | **[non observé dans les écrans]** |
| `forest-line` | `#C6D2B4` | Bordure de la puce filtre, contour des bulles de label sur carte, bordure au survol des cartes |
| `terra` | `#B4552E` | Pins de trouvailles isolées sur la carte, cercle de précision (étape 3 « Pin »), icône du logo dans la ligne de marque |
| `terra-ink` | `#9E4A24` | Texte/icône de la suggestion « Créer « … » », bouton « Passer cette étape », icône de lieu, texte de la pastille « Peut-être ? » |
| `terra-tint` | `#F6E4D4` | Fond de la pastille « Peut-être ? », fond du carré d'icône de lieu (`loc-ic`) |
| `earth` | `#6D5136` | **[non observé dans les écrans]** |
| `line` | `#E4DCC6` | Bordures fines (cartes, champs, filet supérieur tabbar/pied de flux) |
| `line-strong` | `#D2C7A8` | Segments inactifs du stepper, bordure bouton secondaire, contours pointillés (ajout photo, suggestion « Créer »), bordure boutons −/+, chevron de spot-card |

Couleurs ponctuelles hors tokens :
- Texte du bouton primaire : `#FDFBF2`. Survol primaire : `#31613B`.
- Logo : chapeau `#D97E45`, taches `#F6E7C9`, pied `#E2C08D`.
- Zone « Girolles » sur la carte : `#C08A2D` (remplissage 14 %, contour 85 %), texte de son label `#8F6420`. → La carte utilise **une couleur par espèce** ; seules Cèpes (forest) et Girolles (ocre) sont montrées.
- Fond cartographique (illustration) : fond `#EFE8D2`, forêts `#C8D4B0` avec motif de points d'arbres `#B7C89C`, courbes de niveau `#C7BC97`, rivière `#A6C4C9` + reflet `#CFE2E4`, route `#E0D6B8` + pointillé `#B49B6E`, sentiers pointillés `#A78C60`, textes/échelle `#6E6650`.
- Ombre du knob d'interrupteur : `0 2px 5px rgba(20,25,16,.3)`. Ombre du bouton primaire : `0 8px 18px rgba(44,81,52,.28)`. Segment actif : `0 1px 4px rgba(38,46,30,.14)`. Ombre au sol du pin : ellipse `rgba(37,46,32,.16)`.

### 1.2 Typographie

- `--font-display` : **Fraunces** (fallback Iowan Old Style, Georgia, serif), graisse **640** (fonte variable).
- `--font-ui` : **Nunito Sans** (fallback -apple-system, Segoe UI, sans-serif).

| Élément (classe) | Police | Taille | Graisse | Couleur | Notes |
|---|---|---|---|---|---|
| Marque « Shrooom » (`brand-row`) | Fraunces | 18 | 640 | forest-deep | icône logo 22 px, couleur terra |
| Eyebrow date (`eyebrow`) | Nunito | 13,5 | 800 | muted | MAJUSCULES, interlettrage .08em |
| « Bonjour » (`hello`) | Fraunces | 32 | 640 | ink | interligne 1,1 |
| Titre d'écran (`screen-title`) | Fraunces | 30 | 640 | ink | interligne 1,08 |
| Titre fiche espèce (`fiche-title`) | Fraunces | 27 | 640 | ink | interligne 1,1 |
| Titre de flux (`flow-title`) | Fraunces | 26 | 640 | ink | interligne 1,12 |
| Sous-titre écran (`screen-sub`) | Nunito | 15 | 400 | muted | |
| Sous-titre de flux (`flow-sub`) | Nunito | 15,5 | 400 | muted | interligne 1,5 |
| Titre de section (`gsec-title` 1er span) | Nunito | 16,5 | 800 | ink | aligné baseline avec le compteur |
| Compteur de section (`gsec-date`) | Nunito | 14 | 400 | muted | ex. « 2 champignons » |
| Nom d'espèce (`spec-name`) | Nunito | 17,5 | 800 | ink | |
| Méta de carte (`find-meta`) | Nunito | 14 | 600 | muted | ex. « Déjà enregistré » |
| Pastille `×N` (`count-chip`) | Nunito | 13,5 | 800 | ink sur surface-2 | pilule |
| Pastille « Peut-être ? » (`q-chip`) | Nunito | 12 | 800 | terra-ink sur terra-tint | MAJUSCULES, .04em, pilule |
| Bouton primaire | Nunito | 18 (big : 18,5) | 800 | #FDFBF2 | |
| Bouton secondaire | Nunito | 17 | 800 | forest-deep | |
| Lien « Annuler » (`link-btn`) | Nunito | 16,5 | 700 | muted | |
| Retour (`back-btn`) | Nunito | 15 | 700 | forest | chevron 19 px |
| « Passer cette étape » (`skip-btn`) | Nunito | 16,5 | 800 | terra-ink | |
| Note de flux (`flow-note`) | Nunito | 14 | 400 | muted | interligne 1,5, icône 15 px |
| Libellés stepper | Nunito | 13 | 800 | muted / forest (actif) | .03em |
| Segment (`seg`) | Nunito | 15 | 800 | muted / ink (actif) | |
| Onglet (`tab`) | Nunito | 12 | 700 | muted / forest (actif) | icône 23 px |
| Champ recherche | Nunito | 16,5 | — | muted | |
| Carte lieu : nom / coordonnées | Nunito | 16,5 / 14 | 800 / 600 | ink / muted | |
| Carte « Je ne suis pas sûr » titre / aide | Nunito | 16,5 / 14 | 800 / 400 | ink / muted | aide interligne 1,45 |
| Suggestion « Créer » | Nunito | 16 | 700 | terra-ink | |
| Valeur quantité (`qty-val`) | Nunito | 22 | 800 | ink | |
| Puce filtre carte | Nunito | 15 | 800 | forest-deep | |
| Spot-card (non utilisée) titre / sous-titre | Nunito | 17 / 14,5 | 800 / — | ink / muted | |
| Labels sur carte (« Cèpes », « Girolles ») | Nunito | 13,5 | 800 | forest / #8F6420 | |
| Échelle « 200 m » / « N » | Nunito | 15 | 700 / 800 | #6E6650 | |

### 1.3 Rayons, ombres, espacements

- Rayons tokens : `r-sm` 10, `r-md` 14, `r-lg` 18, `r-xl` 22.
- Rayons effectivement utilisés : cartes (`find-card`, `sugg-card`, `maybe-card`, `spot-card`) **16** ; boutons `.btn` **16** ; `icon-btn`, `plusone-btn`, champ recherche, `loc-card` **14** (r-md) ; `icon-btn--sm`, `loc-ic`, `segmented`, tuiles photo, onglets **12** ; segment interne **10** ; miniatures grille 10 ; `map-card` **20** ; pastilles, interrupteur, boutons ronds **999** (pilule/cercle).
- Ombres : `shadow` = `0 8px 24px rgba(38,46,30,.10)` (champ recherche flottant, map-card, puce filtre) ; `shadow-lift` = `0 12px 30px rgba(38,46,30,.16)` (boutons flottants, bouton supprimer photo, bouton carte sur miniature, survol des cartes, spot-card).
- Espacements notables : écran d'accueil padding `6 20 22`, gap vertical 16 ; liste `find-list` padding `2 16 24`, gap 10 ; carte `find-card` padding 10, gap 12 ; `sugg-card` padding `12 14` ; `maybe-card` padding `13 14` ; `loc-card` padding `11 14` ; liste de suggestions gap 9 ; pile de boutons gap 10 ; bande photos gap 8 ; grille miniatures 2 colonnes gap 4, ratio 1:1 ; stepper : 3 segments de 5 px de haut, gap 6 ; pied de flux padding `12 20 (14 + safe bottom)` avec filet supérieur `line` et fond surface.
- Transitions : 0,18 s ease-out (bordure, ombre, translateY(-1px) au survol des cartes) ; désactivées si `prefers-reduced-motion`.

### 1.4 Composants partagés

| Composant | Description |
|---|---|
| `FindCard` | Ligne cliquable : miniature photo à gauche, nom d'espèce (flex), éléments optionnels à droite (pastille `×N`, pastille « Peut-être ? » accolée au nom, boutons). Fond surface, bordure line 1 px, rayon 16. Variante `today-card` (accueil) non cliquable globalement (gap 10) mais tap hors boutons → page espèce (démo). |
| `CountChip` | Pilule `×N`, fond surface-2. |
| `UncertainChip` (`q-chip`) | Pilule « Peut-être ? » terra-tint / terra-ink, majuscules. |
| `PlusOneButton` | Carré 46×46, rayon 14, fond forest, texte « +1 » 16/800 blanc. |
| `IconButton` | 46×46 rayon 14, surface + bordure line, icône 20 ; variante `--float` (ombre lift, sans bordure) ; variante `--sm` 40×40 rayon 12. |
| `PrimaryButton` / `SecondaryButton` | Voir typo ; variante `--big` pleine largeur, padding 17×20. Icône 20 px à gauche du libellé, gap 9. |
| `SegmentedControl` | Fond surface-2, rayon 12, padding 3 ; segment actif fond surface + ombre légère, texte ink. |
| `StepProgress` | 3 barres (forest si atteinte, line-strong sinon) + 3 libellés « Photo / Espèce / Lieu » centrés (forest pour l'étape courante). Les étapes passées ont la barre pleine mais le libellé muted. |
| `FlowFooter` | Pied collant surface + filet line, bouton primaire big. |
| `SearchField` | Surface, bordure line, rayon 14, padding 12×14, loupe 18 px, texte muted ; variante `--card` (ombre, sans bordure) sur la carte ; variante avec valeur saisie + croix d'effacement. |
| `SuggestionCard` | Rayon 16 ; état `--on` bordure forest 1,5 px + icônes forest + coche à droite ; variante `--create` bordure pointillée line-strong, texte terra-ink, icône « + ». |
| `ToggleCard` (`maybe-card`) | Carte titre + aide à gauche, interrupteur 50×30 à droite (actif forest, knob 24 px à droite ; inactif surface-2 + bordure line-strong, knob à gauche). |
| `QuantityStepper` | Boutons ronds 44×44 « − » / « + » (bordure line-strong 1,5 px, 22/800), valeur 22/800 au centre, gap 14. |
| `PhotoTile` / `PhotoAddTile` | 104×104, rayon 12, `object-fit: cover` ; bouton rond 40×40 « × » en haut à droite (surface, ombre lift) ; tuile d'ajout pointillée 2 px line-strong avec « + » 26 px. |
| `LocationCard` (`loc-card`) | Carré d'icône 38×38 terra-tint avec pin terra-ink, nom du lieu + coordonnées, bouton `icon-btn--sm` viseur « Recentrer sur ma position ». |
| `MapCard` | Carte embarquée rayon 20, bordure line, ombre. |
| `MapFab` | Rond 48×48 surface, icône forest 21 px, ombre lift, ancré à droite (16 px). |
| `FilterChip` | Pilule surface, bordure forest-line, ombre ; icône 17 px forest + libellé + bouton croix « Retirer le filtre ». |
| `ThumbMapButton` | Rond 44×44 surface en haut à droite d'une miniature (inset 8), pin forest 20 px. |
| `BackButton` | Chevron gauche + libellé de l'écran parent, forest. |
| `TabBar` | Voir 1.6. |

### 1.5 Inventaire des icônes (traits 24×24, stroke `currentColor`, largeur 2, extrémités arrondies)

| Forme | Où |
|---|---|
| Logo champignon (chapeau bombé à 3 taches + pied) | Ligne de marque accueil, en-tête planche |
| Maison (toit + porte) | Onglet Accueil |
| Champignon simple (chapeau + pied) | Onglet Champignons |
| Carte pliée (3 panneaux) | Onglet Carte, note « Sans lieu… » |
| Appareil photo (boîtier + objectif rond) | Bouton photo de la carte du jour, « Enregistrer un champignon », « Prendre une photo » |
| Image (cadre + soleil + montagne) | « Choisir dans la galerie » |
| Plus (« + ») | Tuile d'ajout photo, suggestion « Créer » |
| Croix (« × ») | Retirer une photo, effacer la recherche, retirer le filtre |
| Loupe | Champs de recherche |
| Horloge | Suggestion issue de l'historique (« Déjà enregistré ») |
| Coche | Suggestion sélectionnée, bouton « Enregistrer le champignon » |
| Pin de localisation (goutte + point) | Carte « Voir toutes les trouvailles », miniature → carte, carré de lieu |
| Chevron gauche | Bouton retour |
| Chevron droit | Fin de la carte « Voir toutes les trouvailles » |
| Viseur / mire (4 traits cardinaux) | « Recentrer sur ma position » (carte lieu et FAB) |
| Triangle lecture | Bouton « Lancer la démo » (planche uniquement, hors app) |
| **[forme non extraite]** | « Filtrer les spots », « Marquer une zone de cueillette », icône de la puce filtre |
| Barres de signal, Wi-Fi, batterie | Status bar simulée (OS, hors app) |

### 1.6 Barre d'onglets

- 3 onglets : **Accueil · Champignons · Carte**, icônes maison / champignon / carte pliée, 23 px, libellé 12/700 dessous (gap 3), hauteur min 46.
- Actif : `forest` ; inactif : `muted` ; survol : forest.
- Fond surface, filet supérieur 1 px `line`, padding `5 6 (6 + safe bottom)`.
- Variante **flottante** sur l'écran carte (`tabbar--float`) : positionnée en absolu en bas, par-dessus la carte, padding bas `7 + safe bottom`.
- Masquée pendant le flux d'enregistrement (écrans 06–10) : remplacée par le `FlowFooter`.

### 1.7 Cadre téléphone

- Écran de référence 390 × 844, safe area haut **50**, bas **29**.
- Status bar : « 9:41 » à gauche, découpe caméra centrale (point), signal + Wi-Fi + batterie à droite, texte `#17181a` opacité .8. Indicateur de geste en bas.
- Écrans carte (05, 11) en **plein écran** (`phone-content--flush`) : la carte passe sous la status bar ; le bandeau supérieur est à `safe top + 10`, marges 16.
- En Flutter : `SafeArea` partout sauf écrans carte (carte bord à bord, overlays positionnés avec `MediaQuery.padding`).

---

## 2. Les 11 écrans (ordre de la planche)

### 2.0 Récapitulatif

| N° | id fonctionnel | Titre planche (sous-titre) | En-tête affiché | Rôle |
|---|---|---|---|---|
| 01 | `home` | Accueil (Trouvailles du jour · actions rapides) | « Bonjour » | Trouvailles du jour, +1 rapide, CTA d'enregistrement |
| 02 | `finds_list_by_species` | Mes champignons (Onglet Par espèces) | « Mes champignons » | Journal groupé par espèce |
| 03 | `finds_list_by_date` | Mes champignons (Onglet Par date) | « Mes champignons » | Journal groupé par jour |
| 04 | `species_detail` (= find_detail) | Page espèce (Cèpe de Bordeaux · vos trouvailles) | « Cèpe de Bordeaux » | Photos des trouvailles d'une espèce, par date |
| 05 | `map_filtered` | Toutes les trouvailles (L'écran Carte, filtré sur Cèpe de Bordeaux) | — (carte) | Carte filtrée sur une espèce |
| 06 | `record_step1_photo` | Trouvaille — 1/3 (Photos optionnelles · plusieurs possibles) | « Ajoutez des photos » | Étape photos |
| 07 | `record_step2_species` | Trouvaille — 2/3 (Saisie libre · autocomplétion) | « Quelle espèce avez-vous trouvée ? » | Étape espèce + incertitude + quantité |
| 08 | `record_step3_location_pin` | Trouvaille — 3/3 (Lieu optionnel · pin par défaut) | « Où l'avez-vous trouvée ? » | Lieu en mode Pin |
| 09 | `record_step3_location_circle` | Trouvaille — 3/3 (Lieu optionnel · zone ronde) | « Où l'avez-vous trouvée ? » | Lieu en mode Zone ronde |
| 10 | `record_step3_location_polygon` | Trouvaille — 3/3 (Lieu optionnel · zone à points) | « Où l'avez-vous trouvée ? » | Lieu en mode Zone à points |
| 11 | `map` | Carte des spots (Zones · fusion automatique) | — (carte) | Carte de tous les spots |

### 2.1 — 01 `home` (Accueil)

Layout (haut → bas, padding 6/20/22, gap 16, scrollable) :
1. **Ligne de marque** : logo champignon (22 px) + « Shrooom » (Fraunces 18, forest-deep), gap 9.
2. **Bloc salutation** (gap 2) : eyebrow « Mardi 14 octobre » (majuscules) ; titre « Bonjour ».
3. **Section du jour** : titre « Aujourd'hui » + compteur « 2 champignons ».
   - `today-card` : photo `cepe-foret.jpg` · « Cèpe de Bordeaux » + pastille « ×2 » · `icon-btn` appareil photo (aria : « Ajouter une photo à cette trouvaille ») · `plusone-btn` « +1 » (aria : « Un champignon de plus »).
4. Espace flexible.
5. **CTA** : bouton primaire big, icône appareil photo, « Enregistrer un champignon ».
6. Espace flexible (le CTA est centré verticalement dans l'espace restant).
7. TabBar — Accueil actif.

États / interactions (d'après la démo) :
- **+1** : incrémente la pastille (`×2` → `×3`) et met à jour le compteur de section (« 3 champignons »). Pas de navigation.
- Tap sur la carte hors boutons → 04.
- CTA → 06.
- Bouton appareil photo : **[comportement non câblé dans la démo]** (intention : ajouter une photo à la trouvaille existante).

### 2.2 — 02 `finds_list_by_species` (Mes champignons · Par espèces)

Layout :
1. **En-tête** (`screen-head`) : « Mes champignons » ; sous-titre « 5 espèces » ; segmenté **[Par espèces]** actif / « Par date ».
2. **Liste** scrollable de `FindCard` (miniature + nom, rien à droite) :
   1. `cepe-foret.jpg` — Cèpe de Bordeaux
   2. `girolle.jpg` — Girolle
   3. `amanite-phalloide.jpg` — Amanite phalloïde
   4. `cepe-bordeaux.jpg` — Cèpe de Bordeaux
   5. `amanite-tue-mouches.jpg` — Amanite tue-mouches
   6. `bolet-satan.jpg` — Bolet satan
3. TabBar — Champignons actif.

Navigation : tap carte → 04 ; segment « Par date » → 03.
Voir §4 : 6 lignes pour « 5 espèces », Cèpe de Bordeaux en double, ordre non alphabétique.

### 2.3 — 03 `finds_list_by_date` (Mes champignons · Par date)

Layout :
1. En-tête identique à 02 (« Mes champignons », « 5 espèces »), segment **[Par date]** actif.
2. Sections par jour (titre date + compteur), chacune avec ses `FindCard` portant une pastille `×N` :
   - **14 octobre** · 2 champignons → `cepe-foret.jpg` Cèpe de Bordeaux ×2
   - **12 octobre** · 3 champignons → `girolle.jpg` Girolle + pastille « Peut-être ? » ×2 ; `amanite-phalloide.jpg` Amanite phalloïde ×1
   - **5 octobre** · 1 champignon → `cepe-bordeaux.jpg` Cèpe de Bordeaux ×1
   - **21 septembre** · 2 champignons → `amanite-tue-mouches.jpg` Amanite tue-mouches ×1 ; `bolet-satan.jpg` Bolet satan ×1
   - (Un conteneur `gsec-specs` vide existe sous chaque titre — **[usage non spécifié]**.)
3. TabBar — Champignons actif.

Règles visibles : compteur de section = somme des quantités du jour ; singulier « 1 champignon » ; dates sans année ni jour de semaine ; « Peut-être ? » = trouvaille marquée incertaine (« à vérifier »).
Navigation : tap carte → 04 ; segment « Par espèces » → 02.

### 2.4 — 04 `species_detail` (Page espèce)

Layout (scrollable, pas d'en-tête `screen-head`) :
1. **Nav** : `BackButton` chevron gauche « Mes champignons ».
2. Titre « Cèpe de Bordeaux » (Fraunces 27).
3. `FindCard` d'action : carré pin (`loc-ic`) · « Voir toutes les trouvailles » · chevron droit.
4. Sections par date (gap 14), chacune grille 2 colonnes de miniatures carrées, avec bouton rond pin en haut à droite (aria « Voir cette trouvaille sur la carte ») :
   - **14 octobre** · 2 champignons → `cepe-foret.jpg`, `cepe-feuilles.jpg`
   - **5 octobre** · 1 champignon → `cepe-bordeaux.jpg`
5. TabBar — Champignons actif.

Observations : la grille montre des **photos** (2 photos le 14 oct. = la trouvaille ×2 a 2 photos) ; le compteur reste en nombre de champignons. Aucune donnée encyclopédique.
Navigation : retour → écran précédent (pile) ; « Voir toutes les trouvailles » → 05 ; bouton pin d'une miniature → 05 (dans la démo, même écran ; l'intention est de centrer sur cette trouvaille — voir §4).

### 2.5 — 05 `map_filtered` (Toutes les trouvailles)

Plein écran, carte illustrée 390×844 sous la status bar.
Overlays :
1. **Haut** (pile gap 8, à safe top + 10, marges 16) :
   - Ligne : `SearchField --card` loupe + « Rechercher un lieu, une espèce… » ; `IconButton --float` « Filtrer les spots ».
   - `FilterChip` : icône + « Cèpe de Bordeaux » + croix (« Retirer le filtre »), alignée à gauche.
2. **FABs à droite** : « Marquer une zone de cueillette » (bas 336) ; « Recentrer sur ma position » (bas 280).
3. TabBar flottante — Carte actif.

Contenu carte (aria : « Carte filtrée sur le cèpe de Bordeaux : la zone de cèpes et ses champignons ; la zone de girolles est masquée par le filtre ») :
- Zone fusionnée **Cèpes** (forme organique, remplissage forest 14 %, contour forest 2 px) + label bulle « Cèpes ».
- Les 3 zones sources de la fusion en pointillés forest 40 % : 2 ellipses + 1 triangle (3 sommets marqués d'un point).
- 2 **pins terra** isolés (haut de carte).
- **Position utilisateur** : point forest 7 px contour surface + halo 14 px.
- Décor : forêts, courbes de niveau, rivière + petit lac, route, sentiers, échelle « 200 m », flèche nord « N ».
- Pas de zone Girolles (masquée par le filtre).

Navigation : croix du filtre → 11. Autres contrôles **[non câblés]**.

### 2.6 — 06 `record_step1_photo` (Trouvaille 1/3)

Layout :
1. Nav : lien « Annuler » (muted) à gauche.
2. `StepProgress` : barre 1 active ; libellé « Photo » actif.
3. Titre « Ajoutez des photos ».
4. Sous-titre « Optionnelles — prenez-en autant que vous voulez : un par champignon, ou plusieurs angles. »
5. Bande photos (wrap, gap 8) : tuile `cepe-foret.jpg` (× retirer) ; tuile `cepe-feuilles.jpg` (× retirer) ; tuile d'ajout « + » (aria « Ajouter une photo »).
6. Pile de choix : primaire « Prendre une photo » (icône appareil photo) ; secondaire « Choisir dans la galerie » (icône image).
7. `FlowFooter` : « Continuer ».

Interactions (démo) : « Prendre une photo », « Choisir dans la galerie » et « + » ajoutent une tuile (maximum **6** photos dans la démo) ; « × » retire la tuile ; « Continuer » → 07 (actif même sans photo, l'étape est optionnelle) ; « Annuler » → retour.

### 2.7 — 07 `record_step2_species` (Trouvaille 2/3)

Layout :
1. « Annuler ».
2. `StepProgress` : barres 1-2 actives ; « Espèce » actif.
3. Ligne titre : « Quelle espèce avez-vous trouvée ? » (flex) + vignette de la 1ʳᵉ photo (`cepe-foret.jpg`) à droite.
4. Sous-titre « Tapez librement le nom — vos saisies passées vous sont proposées. »
5. `SearchField` avec valeur « cèpe de borde » + croix d'effacement.
6. Suggestions :
   - `SuggestionCard --on` : horloge · « Cèpe de Bordeaux » / « Déjà enregistré » · coche.
   - `SuggestionCard --create` : « + » · « Créer « cèpe de borde » ».
7. `ToggleCard` : « Je ne suis pas sûr » / « Le champignon sera marqué « à vérifier » dans votre journal. » — interrupteur **activé**.
8. `ToggleCard`-like : « Combien de champignons ? » + `QuantityStepper` « − 2 + ».
9. `FlowFooter` : « Continuer ».

Interactions (démo) : −/+ (minimum 1) ; interrupteur bascule on/off ; « Continuer » → 08 ; « Annuler » → retour.
Règles : suggestions = historique des noms saisis (correspondance partielle, insensible à la casse/accents à décider) ; la proposition « Créer » reprend la saisie brute entre guillemets français.

### 2.8 — 08 `record_step3_location_pin` (Trouvaille 3/3 · Pin)

Layout :
1. « Annuler ».
2. `StepProgress` : 3 barres actives ; « Lieu » actif.
3. Titre « Où l'avez-vous trouvée ? ».
4. Sous-titre « Optionnelle — le pin est pré-rempli : lieu de la photo, ou votre position actuelle. Déplacez-le pour ajuster, ou passez cette étape pour enregistrer sans lieu. »
5. Segmenté (sans marge haute) : **[Pin]** / Zone ronde / Zone à points.
6. `MapCard` (illustration 390×360) : pin forest (contour surface, ombre au sol) entouré d'un **cercle de précision terra pointillé** (aria : « …le pin du champignon, entouré d'un cercle de précision »).
7. `LocationCard` : « Forêt domaniale de Fontainebleau » / « 48,405° N · 2,701° E » + bouton viseur « Recentrer sur ma position ».
8. « Passer cette étape » (terra-ink).
9. Note (icône carte pliée) : « Sans lieu, le champignon sera enregistré dans votre journal, mais n'apparaîtra pas sur la carte. »
10. `FlowFooter` : coche + « Enregistrer le champignon ».

Navigation : segments → 09 / 10 ; « Enregistrer le champignon » et « Passer cette étape » → 02 (dans la démo) ; « Annuler » → retour.
Format coordonnées : décimales à 3 chiffres, virgule décimale française, « N »/« E », séparateur « · ».

### 2.9 — 09 `record_step3_location_circle` (Zone ronde)

Identique à 08, sauf :
- Sous-titre : « Un cercle autour du point, de la taille que vous voulez — glissez la poignée pour ajuster le rayon. »
- Segment **[Zone ronde]** actif.
- Carte : **cercle plein forest** (remplissage 14 %, contour 2 px) autour du pin, ligne de rayon pointillée du centre vers la droite, **poignée** ronde (surface, contour forest 2,4) sur le bord droit. Pas de cercle de précision terra.

### 2.10 — 10 `record_step3_location_polygon` (Zone à points)

Identique à 08, sauf :
- Sous-titre : « Placez des points sur la carte — ils sont reliés automatiquement pour délimiter la zone. »
- Segment **[Zone à points]** actif.
- Carte : **polygone à 4 sommets** (remplissage forest 14 %, contour 2 px), 4 poignées rondes (surface, contour forest). **Aucun pin** central, pas de cercle de précision.

### 2.11 — 11 `map` (Carte des spots)

Plein écran, même fond que 05. Overlays :
1. Haut (ligne unique, gap 10) : `SearchField --card` « Rechercher un lieu, une espèce… » + `IconButton --float` « Filtrer les spots ». **Pas de puce filtre.**
2. FABs : « Marquer une zone de cueillette » ; « Recentrer sur ma position ».
3. TabBar flottante — Carte actif.

Contenu (aria : « Carte plein air : zone de cèpes fusionnée à partir de trois zones, zone ronde de girolles, deux champignons isolés et votre position ») :
- Zone **Cèpes** fusionnée (forest) + ses 3 zones sources pointillées + label « Cèpes ».
- Zone ronde **Girolles** (ocre `#C08A2D`) + label « Girolles » (texte `#8F6420`).
- 2 pins terra isolés.
- Position utilisateur (point forest + halo).
- Échelle « 200 m », nord, décor topographique.

Navigation : onglets. Autres contrôles **[non câblés]**.

---

## 3. Flux fonctionnels inférés

### 3.1 Enregistrement d'une trouvaille (06 → 07 → 08/09/10)

1. Entrée : CTA « Enregistrer un champignon » (01). Aucun autre point d'entrée n'est montré (le FAB « Marquer une zone de cueillette » de la carte pourrait en être un — **[non spécifié]**).
2. **Photo (optionnelle)** : 0..n photos (caméra ou galerie système), retrait individuel. La 1ʳᵉ photo sert de vignette à l'étape 2 et probablement de miniature de liste.
3. **Espèce** : saisie libre avec autocomplétion sur l'historique ; choix d'une suggestion existante ou création du libellé saisi ; drapeau « Je ne suis pas sûr » (→ pastille « Peut-être ? » dans le journal) ; quantité ≥ 1.
4. **Lieu (optionnel)** : trois modes de géométrie mutuellement exclusifs via segmenté :
   - *Pin* : point pré-rempli (EXIF de la photo, sinon position GPS actuelle), déplaçable ; cercle de précision affiché.
   - *Zone ronde* : centre + rayon ajustable par poignée.
   - *Zone à points* : polygone de n points reliés automatiquement.
   - La carte de lieu affiche un nom de lieu (« Forêt domaniale de Fontainebleau ») et les coordonnées ; bouton de recentrage.
   - « Passer cette étape » = enregistrer sans lieu (la trouvaille va au journal, pas sur la carte).
5. Validation : « Enregistrer le champignon » → la démo ouvre 02 (« Mes champignons »).
6. « Annuler » à chaque étape : retour à l'écran précédent dans la démo (pas de confirmation montrée).
7. Le stepper n'est pas cliquable dans la démo.

Modèle de données minimal implicite : `Trouvaille { date, nomEspèce (texte libre), incertain: bool, quantité: int ≥ 1, photos: [chemin local], lieu?: Pin(lat,lng,précision?) | Cercle(centre, rayon) | Polygone([points]), nomLieu? }`.

### 3.2 +1 rapide (accueil)

- La section « Aujourd'hui » liste les trouvailles du jour ; « +1 » incrémente la quantité de la trouvaille sans passer par le flux. Le bouton appareil photo ajoute une photo à cette trouvaille. L'accueil ne montre qu'une carte : comportement avec plusieurs trouvailles du jour ou aucune **[non spécifié]**.

### 3.3 Journal : liste et détail

- 02/03 partagent l'en-tête ; le segmenté bascule entre regroupement par espèce et par date.
- Tap sur une ligne → page espèce (04) ; dans la démo, toutes les lignes mènent à la page Cèpe de Bordeaux.
- 04 : photos de l'espèce groupées par date de trouvaille ; « Voir toutes les trouvailles » ouvre la carte filtrée sur l'espèce (05) ; le pin d'une miniature ouvre la carte sur cette trouvaille.

### 3.4 Carte et spots

- Les spots sont **dérivés des trouvailles géolocalisées** (pin, cercle, polygone).
- **Fusion automatique** : les zones d'une même espèce qui se chevauchent/avoisinent sont fusionnées en une enveloppe (Cèpes = 2 ellipses + 1 triangle → 1 forme), les sources restant visibles en pointillés. L'étiquette porte un **nom pluriel court** (« Cèpes », « Girolles ») distinct du nom saisi (« Cèpe de Bordeaux », « Girolle ») — règle de dérivation **[non spécifiée]**.
- Une couleur par espèce/spot (forest, ocre).
- Les pins terra représentent des trouvailles **isolées** (non fusionnées en zone).
- Filtre par espèce : puce retirable en haut ; masque les autres espèces (05 vs 11). Le bouton « Filtrer les spots » ouvre vraisemblablement une sélection de filtre **[UI non dessinée]**.
- Recherche « lieu ou espèce » **[comportement non dessiné]**.
- **Cartes flottantes, +1 sur carte, galerie avec chips : absents de la planche.** Seule la classe `.spot-card` (miniature 54×54 rayon 10, titre 17/800, sous-titre 14,5 muted, chevron line-strong, positionnée en bas à 16 px au-dessus de la tabbar) laisse entrevoir une carte de spot au tap d'une zone/pin.

### 3.5 Navigation globale (démo)

- Onglets : Accueil → 01, Champignons → 02, Carte → 11.
- Pile de retour : chaque navigation « mémorisée » empile l'écran courant ; retour/Annuler dépile (défaut 01).
- Recommandation Flutter : `go_router` avec `StatefulShellRoute` (3 branches), flux d'enregistrement en route plein écran au-dessus du shell (sans tabbar), état du brouillon partagé entre les 3 étapes.

---

## 4. Ambiguïtés et décisions à prendre

### 4.1 Nombre d'écrans
La planche contient **11 écrans** (« 11 écrans » dans l'en-tête). Il n'y a pas d'écran `gallery` ni de 12ᵉ écran. À confirmer avec le demandeur si un écran galerie est attendu en V1 (non dessiné).

### 4.2 Les 2 « Mes champignons » (02 vs 03)
| Aspect | 02 Par espèces | 03 Par date |
|---|---|---|
| Segment actif | Par espèces | Par date |
| Regroupement | Aucun titre de section, liste plate | Sections datées avec compteur |
| Pastille ×N | Absente | Présente sur chaque ligne |
| « Peut-être ? » | Absente (même pour Girolle) | Sur Girolle (12 octobre) |
| Lignes | 6 | 6 (réparties sur 4 dates) |
| Sous-titre | « 5 espèces » | « 5 espèces » (identique) |

Points à trancher :
- 02 annonce **5 espèces** mais liste **6 lignes** avec « Cèpe de Bordeaux » deux fois (photos différentes) : dans la maquette, 02 est en réalité la liste des trouvailles dans l'ordre de 03, sans regroupement. Décision : une ligne **par espèce** (agrégée, avec quelle photo, quel tri, quel total ?) ou une ligne par trouvaille ?
- Faut-il afficher le total ou la pastille incertaine en mode Par espèces ?
- Sous-titre « N espèces » identique dans les deux modes : le garder fixe ?
- Sens du tri (antéchronologique en 03 ; [non spécifié] en 02).

### 4.3 Les 3 « Où l'avez-vous trouvée ? » (08 / 09 / 10)
| Aspect | 08 Pin | 09 Zone ronde | 10 Zone à points |
|---|---|---|---|
| Segment actif | Pin | Zone ronde | Zone à points |
| Sous-titre | « Optionnelle — le pin est pré-rempli… » | « Un cercle autour du point… glissez la poignée… » | « Placez des points sur la carte… » |
| Pin central | Oui | Oui | Non |
| Géométrie | Cercle de précision terra pointillé (r 46) | Disque forest plein (r 58) + rayon pointillé + 1 poignée | Polygone forest 4 sommets + 4 poignées |
| Carte lieu / Passer / note / CTA | identiques | identiques | identiques |

Points à trancher :
- Le caractère « Optionnelle » n'est mentionné que dans le sous-titre du mode Pin.
- Le cercle de précision en mode Pin : rayon = précision GPS/EXIF ? fixe ? éditable ?
- Mode polygone : nombre minimal de points, ordre de reliure (« reliés automatiquement » : enveloppe convexe ou ordre de pose ?), suppression d'un point, état initial (carte vide ?).
- Bascule de mode : conserver le centre ? convertir pin ↔ cercle ?
- Nom du lieu (« Forêt domaniale de Fontainebleau ») : nécessite un géocodage inverse, incompatible avec le « 100 % local » sauf source hors ligne → décider (afficher seulement les coordonnées, saisie manuelle, ou géocodage optionnel).
- Fond de carte : la maquette est une illustration SVG topographique ; choix réel (tuiles OSM via `flutter_map`, tuiles hors ligne, style personnalisé reproduisant la palette) à décider, avec la contrainte locale.

### 4.4 Carte (05, 11)
- Règle de fusion des zones (distance, chevauchement, par espèce uniquement ?) et de nommage pluriel des labels.
- Attribution des couleurs par espèce (palette au-delà de forest/ocre non définie).
- Pins terra : trouvailles sans zone (mode Pin) ? Elles ne portent pas d'étiquette d'espèce.
- Le cercle de précision terra de 08 et les pins terra de 11 utilisent la même couleur pour des sens différents.
- Comportement des FABs (« Marquer une zone de cueillette » : création de zone sans trouvaille ? raccourci vers le flux ?), du bouton filtre et de la recherche : non dessinés.
- Carte flottante de spot (`.spot-card`) : CSS présente, jamais rendue → à concevoir ou à exclure de la V1.
- 05 est atteint depuis 04 ; sur 11, retirer la puce filtre ramène à la carte globale. Le bouton pin d'une miniature (04) doit-il centrer sur la trouvaille précise plutôt que filtrer l'espèce ?

### 4.5 Accueil
- Une seule trouvaille du jour dessinée : liste de plusieurs cartes ? état vide (aucune trouvaille aujourd'hui) ?
- Eyebrow « Mardi 14 octobre » : date courante formatée en français (`intl`, `EEEE d MMMM`, majuscules via style).
- « +1 » : modifie-t-il la dernière trouvaille du jour de cette espèce ou crée-t-il un enregistrement ? (démo : simple incrément de quantité.)
- Le tap sur la carte du jour ouvre la page espèce (démo).

### 4.6 Étape espèce
- Le screenshot Open Design (version antérieure, numérotée « 05 Trouvaille — 2/3 ») diffère du HTML actuel : il montre une pastille « PEUT-ÊTRE ? » sur la suggestion sélectionnée et **n'a pas** le stepper « Combien de champignons ? ». **La version HTML (07) fait foi.**
- Normalisation des noms (casse : la saisie « cèpe de borde » vs « Cèpe de Bordeaux » ; accents ; doublons quasi identiques) : la maquette crée littéralement « cèpe de borde » → décider d'une capitalisation automatique ou non.
- Le choix « Créer » est-il exclusif avec une suggestion cochée (une seule sélection visible : la suggestion) ?
- État par défaut de l'interrupteur « Je ne suis pas sûr » : activé dans la maquette (démo), probablement désactivé en réel.
- Quantité par défaut : 2 dans la maquette, 1 vraisemblablement en réel (minimum 1).
- « Continuer » avec un champ vide : bloqué ? espèce obligatoire ? **[non spécifié]**.

### 4.7 Étape photo
- Limite de 6 photos : artefact de la démo ou règle produit ?
- Ordre / photo principale (la 1ʳᵉ sert de vignette).
- Stockage local des fichiers, permissions caméra / galerie / localisation (EXIF), compression : à définir.

### 4.8 Contenu démo vs réel
Tout le contenu est démonstratif et doit venir de la base locale :
- Date « Mardi 14 octobre », heure « 9:41 ».
- Espèces : Cèpe de Bordeaux, Girolle, Amanite phalloïde, Amanite tue-mouches, Bolet satan (noms saisis par un utilisateur fictif, **pas** un catalogue embarqué).
- Dates 14 oct., 12 oct., 5 oct., 21 sept. et quantités associées.
- Photos `assets/stock/*.jpg` : cepe-foret, cepe-feuilles, cepe-bordeaux, girolle, amanite-phalloide, amanite-tue-mouches, bolet-satan ; pool d'ajout démo : cepe-mousse2, girolles-mousse, lepiote. **Ne pas embarquer** dans l'app (au plus en données de démo/debug).
- Lieu « Forêt domaniale de Fontainebleau », « 48,405° N · 2,701° E ».
- Carte topographique illustrée (non réelle), labels « Cèpes » / « Girolles ».

### 4.9 Divers
- États vides, erreurs (permission refusée, GPS indisponible), édition/suppression d'une trouvaille : **aucun écran**.
- Après enregistrement, la démo ouvre 02 ; un retour à l'accueil ou un toast de confirmation pourrait être préféré — à décider.
- Accessibilité : la maquette fournit des libellés aria (à reprendre en `Semantics`), cibles tactiles ≥ 44 px respectées (boutons 44–48).
- Thème sombre : non dessiné.

## 5. Écarts assumés par rapport à la planche

Décisions prises en implémentation, validées par le mainteneur. Ils ne sont pas des bugs à corriger ; modifier cette liste avant de changer le comportement correspondant.

- **Barre d'onglets** : l'onglet actif est une pilule vert forêt pleine (icône et libellé crème) ; la planche colore seulement le texte et l'icône. Sur la carte, la barre est ancrée sous la carte (`bottomNavigationBar`) et non flottante, pour laisser l'attribution OpenStreetMap visible.
- **Accueil** : le bouton « Enregistrer un champignon » est ancré au-dessus de la barre d'onglets, avec un fondu crème, au lieu d'être centré dans l'espace restant. La marque affiche un badge vert forêt reprenant l'icône de l'app.
- **Journal** : onglets « Espèces / Récoltes » au lieu de « Par espèces / Par date ». Les lignes du mode Espèces portent une pastille ×N. Toutes les espèces enregistrées sont listées, même sans récolte.
- **Libellés des spots** : le nom du spot prime ; sinon le nom de l'espèce dominante, sans pluriel automatique. La couleur d'un spot dérive d'un hash stable de l'identifiant de l'espèce, pas de son rang alphabétique.
- **Étape 2 (Espèce)** : une carte « Date et heure » permet de choisir le moment de la récolte ; par défaut c'est la date EXIF de la photo, sinon maintenant.
- **Étape 3 (Lieu)** : la carte affiche les spots existants en gris ; l'enregistrement est bloqué tant qu'une zone à points compte moins de trois points ; le rayon du cercle est affiché ; les modes s'appellent « Repère / Cercle / Zone ».
- **Écrans ajoutés hors planche** : page récolte (édition, date, suppression), page spot (récoltes du spot, spots proches, renommage, suppression qui détache les récoltes), feuilles d'édition, sélecteur de source photo (caméra ou galerie).
- **Carte** : le champ de recherche cherche une espèce enregistrée et filtre la carte (pas de géocodage, l'app est hors ligne). Le bouton « Marquer une zone de cueillette » est absent : l'enregistrement passe par l'accueil. Pas d'échelle ni d'indicateur nord.
- **Navigation** : un retour partagé (« ‹ ») sur les pages espèce, récolte et spot ; taper un onglet depuis une page empilée revient à la racine ; le retour Android depuis Journal ou Carte revient à l'accueil.
- **Localisation** : demandée seulement à l'ouverture de l'onglet Carte ou de l'étape Lieu, jamais au lancement ; sans position, « Recentrer » affiche un message au lieu de sauter sur un lieu de démonstration.
