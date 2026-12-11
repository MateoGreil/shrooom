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
- **V1 100 % hors ligne** : toutes les données (trouvailles, spots, photos) stockées localement sur l'appareil, rien en ligne
- **Prévoir le futur backend** : l'architecture doit rendre facile le passage ultérieur à une version en ligne (backend + synchronisation) — anticipé dès la V1, mais sans rien implémenter
- **Carte** : tuiles chargées à la demande au moment de la consultation (réseau requis à ce moment-là) — le plus simple possible ; la donnée des spots, elle, reste locale
- **Reconnaissance IA** : pas en V1 — prévue en V4
- **Espèces en V1** : l'utilisateur crée les noms librement, aucune donnée associée sur le champignon ; modèle de données à penser pour faciliter le rattachement au catalogue d'espèces de la V2

---

## V1 — Socle de l'app

> Priorité V1 : **enregistrer ses trouvailles** et **visualiser ses spots sur la carte**. Fiches espèces, apprentissage et IA sont reportés (V2, V3, V4).

### 💡 Enregistrer une trouvaille

Le parcours d'enregistrement d'un champignon qu'on vient de trouver, dans cet ordre :

1. **Photo** *(optionnelle)* — prise depuis l'app ou choisie dans la galerie
2. **Identification** — l'utilisateur tape librement le nom ; en commençant à taper, on lui propose les noms qu'il a déjà saisis ; si le nom est inconnu, on le crée. Aucune info sur le champignon en V1 (pas de fiche, pas de comestibilité). Possibilité de marquer « Peut-être » quand on n'est pas sûr
3. **Lieu** — un pin est pré-rempli sur la carte : lieu de prise de vue de la photo (si photo de galerie avec GPS), sinon le lieu actuel (photo prise depuis l'app ou sans photo) ; le lieu reste modifiable en sélectionnant/déplaçant le pin sur la carte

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

## V2 — Fiches d'espèces

### 💡 Catalogue d'espèces

- Fiches détaillées par espèce livrées avec l'app : photo, description, habitat, saison
- Comestible / toxique / mortel : mise en avant claire et sans ambiguïté
- Recherche et filtres (nom, comestibilité, saison, habitat…)
- Fiches disponibles hors ligne

### 💡 Identification par sélection (breaking change V1 → V2)

- L'identification ne se fait plus en tapant librement un nom : l'utilisateur sélectionne parmi les espèces du catalogue, il ne peut plus en créer
- Les noms créés librement en V1 devront être reliés au catalogue — les trouvailles V1 restent exploitables, migration à prévoir

---

## V3 — Apprentissage

### 💡 Quiz d'entraînement

- À définir : quiz d'identification, révision des espèces du catalogue…

---

## V4 — Reconnaissance IA

### 💡 Reconnaissance IA

- À partir d'une photo, proposer des espèces candidates au moment d'identifier une trouvaille
- L'IA suggère, l'identification reste manuelle : on accepte la suggestion, on la corrige, ou on marque « Peut-être »

---

## 💡 Idées pour plus tard

_Rien pour l'instant — à remplir au fil des idées._
