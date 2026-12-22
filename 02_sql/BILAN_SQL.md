# Bilan de l'étape SQL — SokoPlus Distribution

> Projet final du certificat « Data Analyst Boosté par l'IA » (DataLendo). Entreprise et données fictives.
> Moteur : PostgreSQL 19 · base `sokoplus` · scripts `02_sql/01` à `08`, exécutés d'affilée sans erreur.

## 1. Le modèle : raw → clean → analytics

| Couche | Contenu | Rôle |
|---|---|---|
| `raw` | `clients`, `commandes`, `lignes_commande`, `produits_excel`, `objectifs_excel` | Les fichiers tels que reçus, **tout en TEXT** : le chargement ne plante jamais sur un `"12,50"`. |
| `clean` | `dim_client`, `dim_produit`, `commandes`, **`fact_ventes`**, `objectifs` | Données nettoyées, typées, avec clés primaires et étrangères : le **modèle en étoile**. |
| `analytics` | `v_ventes`, `v_clients`, `v_produits`, `v_objectifs` (+ `segments_clients` rempli par Python) | Les seules vues lues par Python et Power BI. **Sans l'e-mail des clients.** |

```
          dim_client (900)        dim_produit (48)
                 \                    /
                  fact_ventes (32 641 lignes)
        1 ligne = 1 produit vendu dans une commande livrée
                         |
              objectifs (72 = 6 pays × 12 mois)
```

## 2. Problèmes de qualité mesurés et nettoyage

| Problème (script 03) | Ampleur | Règle appliquée (script 04) |
|---|---|---|
| Clients en double | 14 `client_id` (copies exactes) | `DISTINCT ON (client_id)` |
| Villes mal écrites | 25 écritures pour 6 villes (casse, espaces, `Kin`, `Brazza`, `Lome`, `Yaounde`) | `CASE LOWER(TRIM(ville))` |
| Champs vides | 21 `type_client`, 162 e-mails | `'Non renseigné'` / `NULL` |
| Dates en 2 formats | 13 385 `AAAA-MM-JJ` + 841 `JJ/MM/AAAA` | `TO_DATE` selon le format |
| Statuts | 8 écritures pour 3 statuts | `LOWER(statut) LIKE 'livr%'`… |
| Canaux | 6 écritures pour 3 canaux (`Terrain` = `Commercial terrain`) | `CASE LOWER(TRIM(canal))` |
| Commandes orphelines | 9 commandes (C9000 à C9008), 21 lignes | Jointure interne avec `dim_client` |
| Lignes en double | 150 (copies exactes) | `DISTINCT ON (ligne_id)` |
| Quantités invalides | 180 ≤ 0 et 6 à 9 999 | Garder 1 à 999 |
| Prix avec virgule | 1 006 | `REPLACE(',', '.')` puis `NUMERIC` |
| Remises vides | 1 422 | Vide = 0 |

**Ce que le nettoyage a retiré (script 05) :**

| Étape | Nombre | Écart |
|---|---|---|
| Clients bruts → uniques | 914 → **900** | −14 doublons |
| Commandes brutes → rattachées | 14 226 → 14 217 | −9 orphelines |
| Commandes livrées | 13 201 | −744 annulées, −272 retournées |
| Lignes brutes → uniques | 35 517 → 35 367 | −150 doublons |
| Lignes retenues | **32 641** | −21 orphelines, −2 533 annulées ou retournées, −172 quantités invalides |

## 3. Chiffres de contrôle

| Contrôle | Attendu | Obtenu |
|---|---|---|
| Clients uniques | 900 | 900 ✅ |
| Lignes dans `fact_ventes` | 32 641 | 32 641 ✅ |
| CA net 2025 | 1 750 572 $ | 1 750 572 $ ✅ |
| CA net 2026 | 2 166 163 $ | 2 166 163 $ ✅ |
| Villes / canaux | 6 / 3 | 6 / 3 ✅ |
| Période | 01/01/2025 → 31/12/2026 | idem, 0 date vide ✅ |
| CA brut − remises = CA net | à l'arrondi près | 0 ligne avec plus d'1 centime d'écart ✅ |

## 4. Réponses aux questions de la Direction

| Q | Question | Réponse |
|---|---|---|
| Q1 | Évolution 2025 → 2026 | CA net **+23,7 %** (1,75 M$ → 2,17 M$), marge +16,2 %, taux de marge **20,8 % → 19,6 % (−1,3 pt)**, panier 287 $ → 306 $ (+6,6 %), clients actifs 748 → 847 (+13,2 %). |
| Q2 | Baisse générale ou concentrée ? | **Concentrée** : Sénégal −3,6 pts, Cameroun −3,2 pts. Les 4 autres pays restent entre −0,5 et +0,5 pt. |
| Q3 | Remises > 8 % | 4 combinaisons, toutes **Commercial terrain, Sénégal et Cameroun, 2026** (9,9 % à 14,5 %), contre 3,9 % en moyenne en 2025. |
| Q4 | Marge par catégorie et trimestre | **Alimentaire** : environ 14 % jusqu'au T2 2026, puis **5,5 %** aux T3 et T4 2026. Les autres catégories sont stables. |
| Q5 | Tendance mensuelle | Pic en décembre chaque année. 2e semestre 2026 très fort (248 k$ en décembre). Cumul 2026 au-dessus de 2025 chaque mois. |
| Q6 | Top 3 produits par marge 2026 | En tête : Ventilateur (31 k$), Mixeur (27 k$), Réchaud (27 k$). Farine, riz et huile tombent à 8 à 10 % de taux de marge. |
| Q7 | Pareto | **202 clients sur 847 (23,8 %)** font 80 % du CA 2026. |
| Q8 | Clients à risque | **124 clients** actifs en 2025 sans commande depuis le 01/07/2026, soit 214 k$ de CA 2025 (12,2 %). Les 7 premiers sont des grossistes (113 k$). |
| Q9 | Objectifs 2026 | Atteints : **Sénégal 111,6 %**, **Togo 105,8 %**. Non atteints : Cameroun 97,6 %, RDC 95,7 %, Congo 94,0 %, Gabon 93,2 %. Total 99,3 %. |

### Les deux pistes de baisse de marge

| | Piste 1 — Remises | Piste 2 — Coûts |
|---|---|---|
| **Où** | Canal Commercial terrain, au Sénégal et au Cameroun | Catégorie Alimentaire, dans les 6 pays |
| **Depuis quand** | Avril 2026 (2e trimestre), aggravé au 2e semestre | Juillet 2026 (T3) |
| **Mécanisme** | Taux de remise de 9,9 % à 14,5 %, contre 3,9 % habituellement | Coût d'achat passé de 82 % à 89 % du prix de vente, prix non relevés |
| **Ampleur (ordre de grandeur)** | **≈ 33 k$** de marge perdue en 2026 | **≈ 30 k$** de marge perdue au 2e semestre 2026 |

Les deux causes réunies (≈ 62 k$) dépassent l'écart global (≈ 27,6 k$), car les autres catégories ont un peu amélioré leur marge. Le chiffrage détaillé est fait à l'étape Python.

**Pistes pour 2027 :** plafonner les remises terrain, revoir les prix de l'Alimentaire, fixer des objectifs de marge et pas seulement de CA, relancer en priorité les clients à risque.

## 5. Questions possibles du formateur

1. **Pourquoi charger tout en TEXT dans `raw` ?**
   Parce qu'un export ERP contient des erreurs de format (`"12,50"`, dates `JJ/MM/AAAA`). Typé trop tôt, le chargement échouerait. On charge tout, on mesure, puis on convertit dans `clean`.

2. **Comment savez-vous que les dates sont en JJ/MM et pas en MM/JJ ?**
   497 dates ont un premier nombre supérieur à 12, et aucune n'a un deuxième nombre supérieur à 12. Le premier nombre est donc forcément le jour.

3. **Pourquoi `DISTINCT ON` et pas `DISTINCT` ?**
   `DISTINCT ON (client_id)` garantit une seule ligne par identifiant, même si deux lignes différaient. J'ai aussi vérifié que les doublons étaient des copies exactes : aucune information n'est perdue.

4. **Pourquoi CA brut − remises ne donne pas exactement le CA net ?**
   Chaque colonne est arrondie séparément à 2 décimales. 803 lignes ont un écart d'1 centime, soit 8 $ sur 3,9 M$. Aucune ligne ne dépasse 1 centime d'écart.

5. **Pourquoi Power BI lit-il des vues `analytics` plutôt que les tables `clean` ?**
   Les vues forment un contrat stable : on peut changer le nettoyage sans casser le rapport. Elles permettent aussi de ne pas exposer de données personnelles comme l'e-mail.
