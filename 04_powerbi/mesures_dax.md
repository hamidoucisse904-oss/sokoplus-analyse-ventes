# Mesures DAX — Tableau de bord SokoPlus

> À coller dans Power BI Desktop : **Modélisation > Nouvelle table** (pour les tables) ou **Nouvelle mesure** (pour les mesures).
> ⚠️ Si Power BI refuse les virgules `,` : **Fichier > Options et paramètres > Options > Paramètres régionaux** (section Global) **> Séparateurs DAX : « Utiliser les séparateurs DAX standard »**, puis OK.

## 1. Tables calculées

### Table de dates
```DAX
Date =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2025, 1, 1 ), DATE ( 2026, 12, 31 ) ),
    "Année", YEAR ( [Date] ),
    "N° mois", MONTH ( [Date] ),
    "Mois", FORMAT ( [Date], "mmm" ),
    "Trimestre", "T" & QUARTER ( [Date] ),
    "Année-Mois", FORMAT ( [Date], "yyyy-mm" ),
    "Année-Trimestre", YEAR ( [Date] ) & "-T" & QUARTER ( [Date] )
)
```
Puis : sélectionner la table **Date** > **Outils de table > Marquer comme table de dates** > colonne `Date`.
Trier la colonne `Mois` par `N° mois` (sélectionner `Mois` > **Outils de colonne > Trier par colonne > N° mois**).

*Pourquoi ?* Une table de dates continue est obligatoire pour les fonctions d'intelligence temporelle (`SAMEPERIODLASTYEAR`).

### Table Pays
```DAX
Pays = DISTINCT ( Clients[pays] )
```
*Pourquoi ?* Les objectifs sont par pays et les ventes passent par les clients : la table Pays filtre les deux en même temps.

### Table des mesures
```DAX
_Mesures = ROW ( "x", BLANK () )
```
(Toutes les mesures ci-dessous se créent dans cette table. Une fois la première mesure créée, on peut masquer la colonne `x`.)

## 2. Mesures de base

```DAX
CA Net = SUM ( Ventes[ca_net] )
```
```DAX
CA Brut = SUM ( Ventes[ca_brut] )
```
```DAX
Remises = SUM ( Ventes[montant_remise] )
```
```DAX
Marge Brute = SUM ( Ventes[marge_brute] )
```
```DAX
Nb Commandes = DISTINCTCOUNT ( Ventes[commande_id] )
```
```DAX
Clients Actifs = DISTINCTCOUNT ( Ventes[client_id] )
```

## 3. Ratios (toujours DIVIDE : pas d'erreur si on divise par 0)

```DAX
Taux de Marge = DIVIDE ( [Marge Brute], [CA Net] )
```
```DAX
Taux de Remise = DIVIDE ( [Remises], [CA Brut] )
```
```DAX
Panier Moyen = DIVIDE ( [CA Net], [Nb Commandes] )
```
Format : `Taux de Marge` et `Taux de Remise` en **Pourcentage** (1 décimale), `Panier Moyen` et les montants en **Devise $** (0 décimale).

## 4. Comparaison avec l'année précédente

```DAX
CA N-1 = CALCULATE ( [CA Net], SAMEPERIODLASTYEAR ( 'Date'[Date] ) )
```
```DAX
Taux de Marge N-1 = CALCULATE ( [Taux de Marge], SAMEPERIODLASTYEAR ( 'Date'[Date] ) )
```
```DAX
Évol CA % = DIVIDE ( [CA Net] - [CA N-1], [CA N-1] )
```
```DAX
Écart Taux de Marge (pts) = ( [Taux de Marge] - [Taux de Marge N-1] ) * 100
```
*Explication :* `CALCULATE` recalcule une mesure dans un autre contexte ; `SAMEPERIODLASTYEAR` déplace le filtre de dates d'un an en arrière.

## 5. Objectifs

```DAX
Objectif CA = SUM ( Objectifs[objectif_ca] )
```
```DAX
Atteinte Objectif % = DIVIDE ( [CA Net], [Objectif CA] )
```

## 6. Clients

```DAX
Nb Clients à risque = CALCULATE ( COUNTROWS ( Segments ), Segments[segment] = "À risque" )
```
```DAX
CA Clients à risque = CALCULATE ( SUM ( Segments[montant] ), Segments[segment] = "À risque" )
```

## 7. Valeurs attendues (pour vérifier dans Power BI)

| Mesure | 2025 | 2026 |
|---|---|---|
| **CA Net** | 1 750 572 $ | **2 166 163 $** ✅ contrôle |
| Marge Brute | 364 643 $ | 423 594 $ |
| Taux de Marge | 20,8 % | 19,6 % |
| Remises | 70 887 $ | 116 377 $ |
| Taux de Remise | 3,9 % | 5,1 % |
| Nb Commandes | 6 099 | 7 082 |
| Clients Actifs | 748 | 847 |
| Panier Moyen | 287 $ | 306 $ |
| Évol CA % | — | +23,7 % |
| Écart Taux de Marge (pts) | — | −1,3 |
| Atteinte Objectif % | — | 99,3 % |
| Nb Clients à risque | 261 (toutes années) | |

**Taux de remise 2026, pays × canal :** Cameroun · terrain **12,6 %** et Sénégal · terrain **12,7 %** ; tous les autres couples entre 1,7 % et 4,8 %.
**Taux de marge par pays 2025 → 2026 :** Sénégal 20,8 → **17,2 %**, Cameroun 21,0 → **17,8 %** ; les 4 autres pays stables (≈ 20,5 à 20,9 %).
