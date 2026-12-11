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
- **Espèces** : au départ, l'utilisateur crée les noms librement, aucune donnée associée sur le champignon ; modèle de données à penser pour faciliter le rattachement au futur catalogue d'espèces

---

## 🎯 Premier lot — Trouvailles & spots

> Le socle pour commencer à utiliser l'app. C'est ce qu'on construit en premier.

### 💡 Enregistrer une trouvaille

Le parcours d'enregistrement d'un champignon qu'on vient de trouver, dans cet ordre :

1. **Photo** *(optionnelle)* — prise depuis l'app ou choisie dans la galerie
2. **Identification** — l'utilisateur tape librement le nom ; en commençant à taper, on lui propose les noms qu'il a déjà saisis ; si le nom est inconnu, on le crée. Aucune info sur le champignon à ce stade (pas de fiche, pas de comestibilité). Possibilité de marquer « Peut-être » quand on n'est pas sûr
3. **Lieu** — un pin est pré-rempli sur la carte : lieu de prise de vue de la photo (si photo de galerie avec GPS), sinon le lieu actuel (photo prise depuis l'app ou sans photo) ; le lieu reste modifiable en sélectionnant/déplaçant le pin sur la carte

### 💡 Carte des spots

- Une carte qui montre tous les spots de champignons autour de soi
- **Un spot est une forme géométrique** : un point, un cercle, ou une zone — et il peut cumuler plusieurs parties (ex. cercle + zone)
- **Fusion automatique** : à la sauvegarde d'une géométrie, si elle chevauche un spot existant (en partie ou en totalité) elle fusionne dedans (nouvelle partie du même spot) ; si elle chevauche plusieurs spots, ils fusionnent en un seul ; sinon un nouveau spot est créé
- **Simplification à chaque sauvegarde** : toute partie intégralement recouverte par une autre est supprimée (ex. un cercle recouvert par une zone disparaît)
- Affichage précis des spots sur la carte : à définir

### 💡 Galerie photos

- Toutes les photos sont liées aux trouvailles
- Consultation par spot ou par espèce

---

## 💡 Features à venir

> Pas d'ordre figé — à prendre au fur et à mesure.

### Apprendre les champignons

- **Fiches d'espèces** — catalogue livré avec l'app : photo, description, habitat, saison, comestibilité (comestible / toxique / mortel, mise en avant sans ambiguïté), recherche et filtres, disponible hors ligne
- **Identification par sélection** *(breaking change)* — l'identification ne se fait plus en tapant librement un nom : l'utilisateur sélectionne parmi les espèces du catalogue, il ne peut plus en créer ; les noms créés librement devront être reliés au catalogue, migration à prévoir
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
