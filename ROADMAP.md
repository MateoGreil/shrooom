# 🍄 Roadmap Shrooom

App mobile d'apprentissage et de suivi des champignons.

> Document vivant : j'y enregistre les features au fur et à mesure de mes idées.
> On décrit ici des fonctionnalités, pas d'interface.

## Légende

- 💡 Idée — pas encore commencée
- 🚧 En cours
- ✅ Fait
- ❌ Abandonnée

## 🏗️ Contraintes & décisions techniques

- **Android + iOS** : une seule base de code, app compatible avec les deux plateformes (framework cross-platform à choisir)
- **V1 100 % hors ligne** : toutes les données (fiches, trouvailles, spots, photos) stockées localement sur l'appareil, rien en ligne
- **Prévoir le futur backend** : l'architecture doit rendre facile le passage ultérieur à une version en ligne (backend + synchronisation) — anticipé dès la V1, mais sans rien implémenter
- **Carte** : tuiles chargées à la demande au moment de la consultation (réseau requis à ce moment-là) — le plus simple possible ; la donnée des spots, elle, reste locale
- **Reconnaissance IA** : pas en V1 — prévue en V3

---

## V1 — Socle de l'app

> Priorité V1 : **enregistrer ses trouvailles** et **visualiser ses spots sur la carte**. La partie apprentissage (fiches détaillées) est reportée en V2.

### 💡 Enregistrer une trouvaille

Le parcours d'enregistrement d'un champignon qu'on vient de trouver, dans cet ordre :

1. **Photo** *(optionnelle)* — prise depuis l'app ou choisie dans la galerie
2. **Identification** — manuelle, depuis un catalogue d'espèces minimal (noms, comestibilité — sans fiches détaillées, prévues en V2) ; possibilité de marquer « Peut-être » quand on n'est pas sûr
3. **Lieu** — un pin est pré-rempli sur la carte : lieu de prise de vue de la photo (si photo de galerie avec GPS), sinon le lieu actuel (photo prise depuis l'app ou sans photo) ; le lieu reste modifiable en sélectionnant/déplaçant le pin sur la carte

- Idées d'extension plus tard : champs complémentaires (quantité, notes, météo…) ; l'identification pourra s'appuyer sur la reconnaissance IA prévue en V3

### 💡 Carte des spots

- Une carte qui montre tous les spots de champignons autour de soi
- Affichage précis à définir (marqueurs, regroupement, par espèce…)
- Comment un spot est créé (manuellement, ou émerge des trouvailles regroupées par proximité) : à définir
- Idées d'extension plus tard : historique de visites par spot, indice de productivité, spots partagés

### 💡 Galerie photos

- Toutes les photos sont liées aux trouvailles
- Consultation par spot ou par espèce

---

## V2 — Apprendre les champignons

### 💡 Fiches d'espèces

- Fiches détaillées par espèce : photo, description, habitat, saison
- Comestible / toxique / mortel : mise en avant claire et sans ambiguïté
- Recherche et filtres (nom, comestibilité, saison, habitat…)
- Fiches disponibles hors ligne (livrées avec l'app)
- Idées d'extension plus tard : quiz d'entraînement

---

## V3 — Reconnaissance IA

### 💡 Reconnaissance IA

- À partir d'une photo, proposer des espèces candidates au moment d'identifier une trouvaille
- L'IA suggère, l'identification reste manuelle : on accepte la suggestion, on la corrige, ou on marque « Peut-être »

---

## 💡 Idées pour plus tard

_Rien pour l'instant — à remplir au fil des idées._
