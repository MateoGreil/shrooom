# 🍄 Roadmap Shrooom

App mobile de suivi des champignons : enregistrer ses trouvailles, ses spots, ses photos — et plus tard, apprendre à les reconnaître.

> Document vivant : les features y sont posées au fur et à mesure, **sans ordre figé** — les versions ne sont pas verrouillées (la reconnaissance IA pourrait arriver avant les fiches espèces, par exemple). La section « Premier lot » indique juste par quoi on commence.

## Légende

- 💡 Idée — pas encore commencée
- 🚧 En cours
- ✅ Fait
- ❌ Abandonnée

## 🏗️ Contraintes & décisions techniques

- **Android + iOS** : une seule base de code, app compatible avec les deux plateformes (framework cross-platform à choisir)
- **Départ 100 % hors ligne** : toutes les données (trouvailles, spots, photos) stockées localement sur l'appareil, rien en ligne
- **Montée en ligne progressive** : export de la sauvegarde → sync auto via Nextcloud → backend cloud ; chaque étape doit être facile à brancher — anticipation dès le départ, sans rien implémenter pour l'instant
- **Carte** : tuiles chargées à la demande au moment de la consultation (réseau requis à ce moment-là) — le plus simple possible ; la donnée des spots, elle, reste locale
- **Espèces** : catalogue embarqué en français, généré par un script côté projet puis vérifié avant publication. L'app ne synchronise pas les fiches elle-même.

---

## 🎯 Premier lot — Trouvailles & spots

> Le socle pour commencer à utiliser l'app. C'est ce qu'on construit en premier.

### 💡 Enregistrer une trouvaille

Le parcours d'enregistrement d'un champignon qu'on vient de trouver, dans cet ordre :

1. **Photo** *(optionnelle)* — prise depuis l'app ou choisie dans la galerie
2. **Identification** — l'utilisateur sélectionne une espèce du catalogue, sans pouvoir en créer. Possibilité de marquer l'identification comme incertaine.
3. **Lieu** — optionnel, avec **3 modes** : *Pin* (pré-rempli : lieu de la photo ou position actuelle, déplaçable, cercle de précision), *Zone ronde* (poignée pour ajuster le rayon), *Zone à points* (sommets reliés automatiquement) ; possibilité de passer l'étape (trouvaille sans lieu, absente de la carte)

### 💡 Carte des spots

- Une carte qui montre tous les spots de champignons autour de soi
- **Un spot est une forme géométrique** : un point, un cercle, ou une zone — et il peut cumuler plusieurs parties (ex. cercle + zone)
- **Fusion automatique** : à la sauvegarde d'une géométrie, si elle chevauche un spot existant (en partie ou en totalité) elle fusionne dedans (nouvelle partie du même spot) ; si elle chevauche plusieurs spots, ils fusionnent en un seul ; sinon un nouveau spot est créé
- **Simplification à chaque sauvegarde** : toute partie intégralement recouverte par une autre est supprimée (ex. un cercle recouvert par une zone disparaît)
- Affichage précis des spots sur la carte : à définir

### ✅ Journal — Mes champignons

- **Espèces** : catalogue hors ligne, avec recherche et filtres. Les espèces peuvent être mises en favoris et retrouvées avec le filtre **Favoris**, y compris lors de la saisie d’une récolte. Chaque fiche affiche les informations disponibles (photos, description, habitat, saison, comestibilité) et leurs sources. Les extraits Wikipédia gardent leur mise en forme éditoriale et leurs liens ; les pages liées s’ouvrent dans le navigateur.
- **Récoltes** : trouvailles personnelles par date, avec compteurs et mention « Peut-être ? » sur les identifications incertaines.
- Depuis une fiche, accès à ses récoltes de cette espèce et à la carte filtrée sur l'espèce.
- Le sélecteur se limite volontairement aux espèces du catalogue, sans création libre ni entrée générique. Le catalogue n’est pas exhaustif.
- **Passage au catalogue** *(changement incompatible)* : la mise à jour depuis l’ancien schéma supprime les espèces en texte libre, leurs récoltes et leurs photos. Les spots nommés restent en place.

### 💡 Accueil

- Trouvailles du jour avec **+1** et ajout photo rapide, bouton « Enregistrer un champignon »

---

## 💡 Features à venir

> Pas d'ordre figé — à prendre au fur et à mesure.

### Apprendre les champignons

- **Quiz d'entraînement** — quiz d'identification, révision des espèces du catalogue…

### Reconnaissance IA

- À partir d'une photo, proposer des espèces candidates au moment d'identifier une trouvaille
- L'IA suggère, l'identification reste manuelle : on accepte la suggestion, on la corrige, ou on marque « Peut-être »

### Sauvegarde & synchronisation (progression naturelle)

1. **Export de la sauvegarde locale** — exporter ses données (trouvailles, spots, photos) dans un fichier hors de l'app
2. **Sync auto via Nextcloud** — synchronisation automatique de la sauvegarde avec un cloud Nextcloud personnel
3. **Backend cloud** — un vrai backend en ligne : la sauvegarde n'est plus locale

### Extensions du premier lot

- Champs complémentaires sur une trouvaille (quantité, notes, météo…)
- Historique de visites par spot, indice de productivité, spots partagés

---

## 💡 Idées pour plus tard

_Rien pour l'instant — à remplir au fil des idées._
