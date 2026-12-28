# Shrooom — Design specification

The [editable HTML board](../design/index.html) illustrates the Flutter app. For exact behavior, the code in `app/lib/features/` is authoritative, and the French labels come from [`app/lib/l10n/app_fr.arb`](../app/lib/l10n/app_fr.arb). Open `design/index.html` in a browser to view the mockups; « Lancer la démo » walks through the main flows. The dates, coordinates, harvests and filters staged there are examples.

## Navigation and screens

Three tabs: **Home (« Accueil ») · Mushrooms (« Champignons ») · Map (« Carte »)**. In **Mushrooms**, the **Species (« Espèces »)** segment opens the bundled catalogue by default; **Harvests (« Récoltes »)** opens the personal journal. There is no "Guide" tab and no free species creation in the recording flow. The Home settings action pushes **Data (« Données »)**, a utility screen outside the tab navigation with backup export and import cards.

| Screen | State depicted |
|---|---|
| 01 | Home — harvests of the day, photo upload or `+1`, record button |
| 02 | Species — offline catalogue, search, filters, statuses and stars |
| 03 | Harvests — journal grouped by date, quantities and uncertain identifications |
| 04 | « Mes récoltes » — photos, sheet and map links for one species, opened from the home screen |
| 05 | Map filtered on a species |
| 06 | Record 1/3 — optional photos |
| 07 | Record 2/3 — no species selected, Continue button disabled |
| 08–10 | Record 3/3 — « Repère », « Cercle », « Zone » |
| 11 | Spot map — unfiltered view |
| 12–13 | Species — favorites and alias search combined with the edibility filter; empty favorites |
| 14–15 | Reference sheet — header, carousel and harvests; rest of the same scroll with season, rich text, open references and sources |
| 16 | « Choisir une espèce » — same catalogue, with a distinct access to the sheet |
| 17–18 | Harvest detail with its position, spot and sheet links, then editing with species reassignment |
| 19 | Record 2/3 — species selected and Continue button enabled |
| 20–21 | Search with no result; sheet without photo or season and with edibility unset |
| 22–23 | Catalogue loading; load failure with « Réessayer » |
| 24 | Species — « De saison » filter and end of the filter rail |
| 25–26 | Spot — map preview, zone, harvests by date and nearby spots; then « Modifier le spot », name and deletion |
| 27 | « Zone du spot » — pin, circle or area editor, opened from the spot |
| 28 | « Position de la récolte » — pin-only editor, opened from the harvest |

## Detail pages

Every pushed detail page opens with the same top bar: back chevron, the page kind centred, then the page action. The kinds are « Fiche espèce » (catalogue sheet, star), « Mes récoltes » (personal harvests of one species), « Récolte » (one harvest, « Modifier ») and « Spot » (« Modifier »). The big title below stays the species or spot name, so the top bar is what tells these pages apart. The species picker uses the same bar with « Choisir une espèce ».

Links between pages are explicit cards with an icon, a kind and the target name, never a tappable title:

- **Récolte** — « Position de la récolte » (coordinates or « Aucune localisation »), « Spot » when the harvest belongs to one, « Fiche de l’espèce ». The position editor only places a pin (« Repère »): the harvest joins the spot of its species whose area contains the pin, or a new point spot. From a harvest opened on its spot page, the « Spot » card goes back instead of stacking the same spot again.
- **Spot** — a static map preview of the spot; tapping it (« Voir sur la carte ») opens the Map tab filtered on the spot's species and centred on it; the other map filters are cleared so that the spot is always visible. « Modifier la zone » opens the pin, circle or area editor (« Zone du spot ») and saves right away, after a confirmation when the spot has several parts, since the new shape replaces them all; the « Modifier » sheet only renames or deletes the spot. « Fiche de l’espèce », then the harvests listed by date, then « Spots proches ».
- **Mes récoltes** — « Fiche de l’espèce » (hidden when the page was opened from that sheet), « Voir ces récoltes sur la carte », then the photos by day. The pin on a photo centres the map on that harvest.

## Backup and restore

**Data** explains that export contains harvests, spots, favorites and photos. Export uses the system save dialog and produces a versioned ZIP. Import asks for confirmation, then uses the system open dialog. Exact duplicates are skipped, existing data is never overwritten, conflicting versions are preserved as deterministic copies, and missing photo files can be restored by reimporting. Progress and success or failure feedback stay on this screen.

## Catalogue and journal

- The catalogue works offline. Search accepts the French name, the scientific name and aliases; it never creates a species. A row shows the thumbnail or its stand-in, the displayed name, the scientific name when it differs, the edibility status and an independent star.
- The rail scrolls horizontally: « Favoris », « Toutes », « Comestible », « Toxique », « Mortel », « Discuté », « Non renseigné », « De saison ». One status at a time; « Favoris » and « De saison » can be combined with that status and the search. The catalogue total stays visible, with a separate counter above the filtered results. Having no favorites is distinguished from a search with no match. Arriving on the « Mes champignons » page checks « Favoris » by default when the user has at least one favorite; the rest of the rail keeps its state, and the picker keeps its own filter state.
- In the catalogue, tapping a row opens the sheet; tapping the star does not change screens. In the picker, the row selects the species and returns to the form; the information button opens the sheet without selecting. The picker is shared between recording and editing a harvest.
- The journal shows only personal harvests, grouped by date. Each row opens the harvest detail, whose « Fiche de l’espèce » card opens the reference sheet. Editing lets you select another species, adjust the date and time, the quantity and the uncertainty, then save.
- « Mes récoltes de cette espèce » only appears on a sheet if harvests of that species exist. This personal page groups the photos (or stand-ins) by day; the counter shows the sum of the quantities, not the number of photos. The « Voir ces récoltes sur la carte » link opens the filtered map when harvests have a location.

## Reference sheet

The sheet scrolls without a tab bar: the « Fiche espèce » top bar with back and star, name and scientific name, status banner and available details, then a warning. The sheet, its status and its photos are not meant to decide whether to eat a mushroom.

- The carousel holds one to ten photos when available. Horizontal swipe or chevrons; the counter and the clickable credit of each image follow the displayed photo. If no photo is available, a stand-in is displayed.
- A card shows twelve monthly boxes, a season summary and the GBIF observations when the season is known, as well as the ecology when it is filled in. A month being present reflects the observations, not a guarantee of presence in the field.
- The Wikipedia excerpts keep emphasis, italics, links and lists, among others. Sections vary by species and available data. « Références » is collapsible; a bibliographic reference may open this section. « Sources et crédits » stays separate, with the Wikipedia article, the available status sources and the provenance of the names and observations. Opening an external link is not required to display the sheet.

## Recording and map

1. **Photo**: system camera or gallery, several images possible; continuing without a photo is allowed.
2. **Species**: mandatory selection from the catalogue. The identification can be marked « Identification à vérifier ». The quantity, date and time are editable.
3. **Location**: pin, adjustable circle or an area of at least three points. The area lets you remove the last point. A location can be pre-filled from the photo or the current position. When several photos include EXIF positions, **Repère** shows one removable point per located photo, **Cercle** computes the minimum circle containing all points, and **Zone** uses their convex hull so interior points are ignored. Removing a point does not remove its photo. When the Android system Photo Picker is used, Shrooom requests location metadata and ignores redacted or invalid GPS tags. Saving without a location is possible; the harvest then stays in the journal. The form's modes are not tools for direct creation from the Map tab.

The map shows harvests and spots, lets you recenter on the user's position, and filters spots the way the species page filters the catalogue. Each spot belongs to one species and can hold several harvests of that species; spots of different species may overlap without merging. Names never overlap each other or a pin: a name without room stays hidden until zooming in frees some. Pins that would touch are replaced by a badge with their count; tapping it zooms in on the group, or opens the « À cet endroit » list when the maximum zoom cannot separate them. Tapping where several areas overlap opens the same list. An area too small to be seen at the current zoom is shown as a pin. « Filtrer les spots » opens a sheet with the same rail — « Favoris », one status at a time among « Toutes », « Comestible », « Toxique », « Mortel », « Discuté », « Non renseigné », plus « De saison » — next to the single-species filter. The spot's species must satisfy every active filter for the spot to stay visible; active filters appear as removable chips above the map. The basemap drawn in the board is a static illustration; the OpenStreetMap credit stands for the one in the app's tiles. The demo simulates the main actions without accessing the camera, location or a database.

## Visual system and board files

- Reference frame 390 × 844, system areas simulated. Fraunces typography for titles and Nunito Sans for the interface. Background `bg`, cards `surface`, primary action `forest`, texts `ink` and `muted`. Statuses keep a textual distinction in addition to their colors. The Flutter tokens are defined in `app/lib/core/theme/`.
- `design/index.html` contains the HTML/CSS/SVG screens and the demo script; `design/assets/fonts/` and `design/assets/stock/` stay local. The stock photos stand for personal harvests; their credits are in `design/assets/stock/credits.json`.
- The catalogue samples in the repo's board point to WebP files already present under `../app/assets/catalogue/photos/`. The **Shrooom - Interfaces** design workspace contains the same files copied under `assets/catalogue/photos/`, and its HTML uses that prefix. The Wikimedia credits and attributed excerpts are snapshots of the sheets in `app/assets/catalogue/species/`, not a dynamic read of the catalogue. The demo uses a sample and shows up to ten credited views of the Cèpe de Bordeaux; the ten cap applies to the app.
- After regenerating the catalogue, refresh the repo's board from `app/assets/catalogue/` (thumbnails, statuses, galleries and credits), then copy into the design workspace the files referenced by `../app/assets/catalogue/photos/` to `assets/catalogue/photos/` and write the HTML with that prefix replaced. Check that every referenced file exists and matches the displayed credit. The demo requires no access to the full catalogue.
