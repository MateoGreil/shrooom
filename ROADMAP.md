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
- **Question ouverte** : la reconnaissance IA en V1 hors ligne — modèle embarqué sur l'appareil, ou fonctionnalité reportée à la version en ligne ?
- **Question ouverte** : la carte en V1 hors ligne — tuiles embarquées / téléchargeables, ou carte dégradée sans réseau ?

---

## V1 — Socle de l'app

### 💡 Apprendre les champignons

- Fiches détaillées par espèce : photo, description, habitat, saison
- Comestible / toxique / mortel : mise en avant claire et sans ambiguïté
- Recherche et filtres (nom, comestibilité, saison, habitat…)
- Fiches disponibles hors ligne (livrées avec l'app)
- Idées d'extension plus tard : quiz d'entraînement

### 💡 Enregistrer une trouvaille

Le parcours d'enregistrement d'un champignon qu'on vient de trouver, dans cet ordre :

1. **Photo** *(optionnelle)* — prise depuis l'app ou choisie dans la galerie
2. **Reconnaissance IA** *(optionnelle)* — à partir de la photo, propose des espèces candidates
3. **Identification** — manuelle, soit en partant de la suggestion de l'IA, soit en cherchant nous-mêmes ; possibilité de marquer « Peut-être » quand on n'est pas sûr
4. **Lieu** — par défaut : le lieu de prise de vue de la photo (si photo de galerie avec GPS), sinon le lieu actuel (photo prise depuis l'app ou sans photo)

- Idées d'extension plus tard : champs complémentaires (quantité, notes, météo…)

### 💡 Carte des spots

- Une carte qui montre tous les spots de champignons autour de soi
- Affichage précis à définir (marqueurs, regroupement, par espèce…)
- Comment un spot est créé (manuellement, ou émerge des trouvailles regroupées par proximité) : à définir
- Idées d'extension plus tard : historique de visites par spot, indice de productivité, spots partagés

### 💡 Galerie photos

- Toutes les photos sont liées aux trouvailles
- Consultation par spot ou par espèce

---

## 💡 Idées pour plus tard

_Rien pour l'instant — à remplir au fil des idées._
