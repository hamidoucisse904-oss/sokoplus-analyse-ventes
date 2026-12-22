# Guide pas à pas — Tableau de bord Power BI SokoPlus (≈ 1 h)

Les mesures DAX à coller sont dans **`mesures_dax.md`** (même dossier). Données : `kit_4_powerbi\data\`.

---

## Étape 0 — Réglage indispensable AVANT d'importer (1 min)

Les CSV utilisent le **point** comme séparateur décimal (`19.54`). Un Power BI en français lirait `19.54` comme 1954 !

1. **Fichier > Options et paramètres > Options**.
2. Section **FICHIER ACTIF > Paramètres régionaux** → *Paramètres régionaux pour l'importation* : **Anglais (États-Unis)**.
3. Section **GLOBAL > Paramètres régionaux** → *Séparateurs DAX* : **Utiliser les séparateurs DAX standard**.
4. **OK**.

## Étape 1 — Importer les 5 fichiers (5 min)

Pour **chaque** fichier de `kit_4_powerbi\data\` : **Accueil > Obtenir les données > Texte/CSV** → choisir le fichier → vérifier que *Origine du fichier* = **65001 : Unicode (UTF-8)** et *Délimiteur* = **Virgule** → **Charger**.

Puis renommer les tables (volet **Données** à droite, double-clic) :

| Fichier | Nom de la table |
|---|---|
| ventes.csv | `Ventes` |
| clients.csv | `Clients` |
| produits.csv | `Produits` |
| objectifs.csv | `Objectifs` |
| segments_clients.csv | `Segments` |

**Vérification :** dans la vue **Table** (icône tableau à gauche), `Ventes[ca_net]` doit afficher des valeurs comme `2,64` ou `120,41` (pas `264`). `Ventes[date_commande]` et `Objectifs[mois]` doivent être de type **Date**.

## Étape 2 — Tables calculées (5 min)

**Modélisation > Nouvelle table** → coller `Date`, puis `Pays`, puis `_Mesures` (voir `mesures_dax.md`, partie 1).
Marquer **Date** comme table de dates, trier `Mois` par `N° mois`.

## Étape 3 — Relations (5 min)

Vue **Modèle** (3ᵉ icône à gauche). Faire glisser chaque colonne sur l'autre :

| De (côté 1) | Vers (côté plusieurs) |
|---|---|
| `Date[Date]` | `Ventes[date_commande]` |
| `Date[Date]` | `Objectifs[mois]` |
| `Clients[client_id]` | `Ventes[client_id]` |
| `Produits[produit_id]` | `Ventes[produit_id]` |
| `Pays[pays]` | `Clients[pays]` |
| `Pays[pays]` | `Objectifs[pays]` |
| `Clients[client_id]` | `Segments[client_id]` (**1 à 1**, filtrage croisé **Les deux**) |

Supprimer toute relation créée automatiquement qui n'est pas dans cette liste (clic droit > Supprimer).

## Étape 4 — Mesures (10 min)

Clic droit sur la table **_Mesures** > **Nouvelle mesure** → coller chaque mesure des parties 2 à 6 de `mesures_dax.md`.
Mettre les formats : taux en **%**, montants en **$**.

### ✅ Contrôle obligatoire
Insérer une **carte** avec `CA Net` et un **segment** `Date[Année]` → choisir **2026** : la carte doit afficher **2 166 163**.
Si ce n'est pas le cas, ne pas continuer : revoir l'étape 0 (séparateur décimal).

## Étape 5 — Thème et logo (2 min)

- **Affichage > Thèmes > Parcourir les thèmes** → `kit_4_powerbi\theme_sokoplus.json`.
- Sur chaque page : **Insérer > Image** → `assets\logo_sokoplus.png`, en haut à gauche.

---

## Étape 6 — Page 1 « Vue d'ensemble » : *Est-ce qu'on va bien ?* (10 min)

Renommer la page (double-clic sur l'onglet en bas) : **Vue d'ensemble**.

| # | Visuel | Champs | Titre conseillé |
|---|---|---|---|
| 1 | 3 **segments** | `Date[Année]` · `Pays[pays]` · `Ventes[canal]` | — |
| 2 | 4 **cartes** (ou cartes « nouvelles ») | `CA Net` · `Taux de Marge` · `Évol CA %` · `Écart Taux de Marge (pts)` | — |
| 3 | **Graphique en courbes et histogramme groupé** | Axe X : `Date[Année-Mois]` · Axe Y colonnes : `CA Net` · Axe Y ligne : `Taux de Marge` | « Le CA monte, la marge décroche à partir de juillet 2026 » |
| 4 | **Graphique à barres groupées** | Axe Y : `Pays[pays]` · Axe X : `Atteinte Objectif %` | « Objectifs 2026 : seuls le Sénégal et le Togo les atteignent » |

Pour le visuel 4 : sélectionner **2026** dans le segment Année. Option : ligne constante à 100 % (**Analyse** > Ligne constante).

## Étape 7 — Page 2 « Diagnostic de la marge » : *Où perd-on de l'argent ?* (10 min)

Nouvelle page (**+** en bas) : **Diagnostic de la marge**.

| # | Visuel | Champs | Titre conseillé |
|---|---|---|---|
| 1 | **Matrice** | Lignes : `Pays[pays]` · Colonnes : `Ventes[canal]` · Valeurs : `Taux de Remise` | « Terrain au Sénégal et au Cameroun : remises × 3 en 2026 » |
| 2 | **Graphique en courbes** | Axe X : `Date[Année-Trimestre]` · Y : `Taux de Marge` · Légende : `Produits[categorie]` | « L'Alimentaire s'effondre à partir du T3 2026 » |
| 3 | **Histogramme groupé** | Axe X : `Pays[pays]` · Y : `Taux de Marge` et `Taux de Marge N-1` | « Sénégal et Cameroun perdent plus de 3 points de marge » |
| 4 | Segment | `Date[Année]` | — |

**Mise en forme conditionnelle de la matrice :** dans le volet **Valeurs**, flèche à côté de `Taux de Remise` > **Mise en forme conditionnelle > Couleur d'arrière-plan** > Dégradé (blanc → orange/rouge) > OK.
Résultat attendu en 2026 : Cameroun · terrain **12,6 %** et Sénégal · terrain **12,7 %** en rouge, le reste entre 2 et 5 %.

## Étape 8 — Page 3 « Clients » : *Qui faut-il protéger ?* (10 min)

Nouvelle page : **Clients**.

| # | Visuel | Champs | Titre conseillé |
|---|---|---|---|
| 1 | **Treemap** | Catégorie : `Segments[segment]` · Valeurs : `Segments[montant]` (Somme) | « 166 Champions = 59 % du CA » |
| 2 | **Carte** | `Nb Clients à risque` | « Clients à risque » |
| 3 | **Carte** | `CA Clients à risque` | « CA des clients à risque » |
| 4 | **Tableau** | `Clients[nom_client]` · `Clients[type_client]` · `Clients[ville]` · `Segments[segment]` · `Segments[recence_j]` · `Segments[montant]` | « Clients à risque à rappeler en priorité » |

Pour le tableau 4 : volet **Filtres** > *Filtres sur ce visuel* > `segment` = **À risque** ; trier par `montant` décroissant (clic sur l'en-tête).
Attendu : **261** clients à risque.

---

## Étape 9 — Enregistrer et exporter (5 min)

1. **Fichier > Enregistrer sous** → `kit_4_powerbi\livrables\SokoPlus_Dashboard.pbix`.
2. Captures pour GitHub : sur chaque page, touche **Windows + Maj + S** → sélectionner la page → coller dans Paint → enregistrer en PNG dans `kit_4_powerbi\images\` :
   `dashboard_1_vue_ensemble.png`, `dashboard_2_diagnostic_marge.png`, `dashboard_3_clients.png`.
3. (Option) **Fichier > Exporter > Exporter au format PDF** → `livrables\SokoPlus_Dashboard.pdf`.

## Ce que montre chaque page (à dire aux corrections)

- **Page 1 :** le CA progresse de +23,7 %, mais le taux de marge perd 1,3 point. 2 pays sur 6 atteignent leurs objectifs (99,3 % au total).
- **Page 2 :** la perte vient de deux endroits précis : les remises du canal terrain au Sénégal et au Cameroun (≈ 34 k$) et le surcoût de l'Alimentaire depuis juillet 2026 (≈ 27 k$).
- **Page 3 :** 166 Champions font 59 % du CA ; 261 clients « À risque » (11 % du CA) sont à relancer en priorité, surtout des grossistes.
