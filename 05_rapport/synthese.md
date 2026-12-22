# Synthèse pour le Comité de direction — Bilan 2026 et priorités 2027

**SokoPlus Distribution** · Pour : Mme Ndeye Ba, Directrice commerciale · Par : Hamidou Cissé, Data Analyst · Décembre 2026
*Entreprise et données fictives, créées pour la formation.*

## En une phrase
**Nous avons vendu beaucoup plus en 2026 (+23,7 %), mais nous gagnons moins sur chaque dollar vendu : deux fuites précises, des remises excessives et des hausses de coûts non répercutées, nous ont coûté environ 61 000 $ de marge.**

## Les chiffres clés

| | 2025 | 2026 | Évolution |
|---|---|---|---|
| CA net | 1 750 572 $ | 2 166 163 $ | **+23,7 %** |
| Marge brute | 364 643 $ | 423 594 $ | +16,2 % |
| Taux de marge | 20,8 % | 19,6 % | **−1,3 point** |
| Commandes · clients actifs | 6 099 · 748 | 7 082 · 847 | +16 % · +13 % |
| Objectifs de CA 2026 | — | 99,3 % | atteints dans **2 pays sur 6** |

## Pourquoi la marge baisse : deux causes, chiffrées

| | Cause n°1 — Remises excessives | Cause n°2 — Coûts non répercutés |
|---|---|---|
| **Où** | Canal Commercial terrain, **Sénégal et Cameroun** | Catégorie **Alimentaire**, dans les 6 pays |
| **Depuis quand** | Avril 2026 | Juillet 2026 |
| **Ce qui se passe** | Remise moyenne ≈ 12,7 % au lieu de ≈ 5 % | Le coût d'achat monte, les prix de vente ne suivent pas : la marge Alimentaire tombe de 14 % à 5,5 % |
| **Marge perdue (ordre de grandeur)** | **≈ 34 000 $** en 2026 | **≈ 27 000 $** au 2ᵉ semestre 2026 |

Les autres pays, canaux et catégories sont stables. Le Sénégal est à la fois le meilleur pays sur les objectifs (112 %) et celui qui perd le plus de marge : **un objectif fixé uniquement en chiffre d'affaires encourage les remises.**

## Les clients à protéger
- **166 « Champions »** (19 % des clients) réalisent **59 % du CA**, et 202 clients font 80 % du CA 2026.
- **261 clients « à risque »** ne commandent plus régulièrement : ils pèsent 438 000 $ de CA sur deux ans. Les 10 plus importants (138 000 $) sont surtout des **grossistes** de Kinshasa, Yaoundé et Dakar.

## Recommandations 2027

| # | Action | Responsable | Gain estimé | Suivi mensuel (tableau de bord) |
|---|---|---|---|---|
| 1 | **Plafonner les remises terrain à 6 %**, avec validation du chef de pays au-delà, en priorité au Sénégal et au Cameroun | Directrice commerciale, chefs pays | ≈ 30 à 35 k$ par an | Matrice « taux de remise pays × canal » |
| 2 | **Répercuter la hausse des coûts alimentaires** : révision des prix chaque trimestre et renégociation avec les fournisseurs | Achats et Direction commerciale | jusqu'à ≈ 55 k$ en année pleine si la hausse persiste | Taux de marge par catégorie et trimestre |
| 3 | **Rappeler les clients à risque** : appel des 10 grossistes prioritaires en janvier, offre de fidélité ciblée | Équipe commerciale terrain | protéger ≈ 140 k$ de CA | Nombre et CA des clients à risque |
| 4 | **Fixer des objectifs 2027 en CA et en marge** (taux de marge minimum de 20 % par pays) | Direction générale | aligne les vendeurs sur la rentabilité | Atteinte des objectifs CA et marge |

## Méthode et limites
- **Données :** exports de l'ERP (clients, commandes, lignes), catalogue et objectifs Excel. Seules les commandes livrées sont analysées. 14 clients en double, 150 lignes en double, 9 commandes orphelines et 172 quantités invalides ont été retirés. Les chiffres sont identiques dans Excel, SQL, Python et Power BI (contrôle : CA net 2026 = 2 166 163 $).
- **Outils :** Excel / Power Query (nettoyage), PostgreSQL (modèle et analyses), Python (chiffrage, segmentation RFM), Power BI (tableau de bord mensuel).
- **Limites :** les pertes sont des **ordres de grandeur** qui dépendent de la référence choisie (remise 2025, coûts du 1ᵉʳ semestre 2026). On suppose que les clients auraient acheté autant sans remise excessive. Le segment « à risque » repose sur la récence d'achat, pas sur une enquête auprès des clients.
