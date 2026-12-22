# Bilan de l'étape Python — SokoPlus Distribution

> Projet final du certificat « Data Analyst Boosté par l'IA » (DataLendo). Entreprise et données fictives.
> Outils : Python 3.13, pandas, Plotly, Streamlit · notebook `03_python/analyse_sokoplus_starter.ipynb` (12 TODO), exécuté de bout en bout sans erreur.
> Données : `data/processed/` (copies des vues `analytics` de l'étape SQL).

## 1. Chiffres de contrôle

| Contrôle | Attendu (SQL) | Obtenu (Python) |
|---|---|---|
| Lignes de ventes | 32 641 | 32 641 ✅ |
| Clients | 900 | 900 ✅ (882 avec au moins une vente livrée) |
| CA net 2025 | 1 750 572 $ | 1 750 571,59 $ ✅ |
| CA net 2026 | 2 166 163 $ | 2 166 162,92 $ ✅ |
| Cellule d'assertion du notebook | doit passer | ✅ « Les totaux Python = les totaux SQL » |

**Indicateurs clés par année :**

| | CA net | Marge brute | Taux de marge | Commandes | Clients actifs | Panier moyen |
|---|---|---|---|---|---|---|
| 2025 | 1 750 572 $ | 364 643 $ | 20,8 % | 6 099 | 748 | 287 $ |
| 2026 | 2 166 163 $ | 423 594 $ | 19,6 % | 7 082 | 847 | 306 $ |
| Évolution | +23,7 % | +16,2 % | **−1,3 pt** | +16,1 % | +13,2 % | +6,6 % |

Le taux de marge mensuel reste autour de 21 % jusqu'en juin 2026, puis tombe vers 18 % à partir de juillet 2026.

## 2. Les deux causes de la baisse de marge

| | Cause n°1 — Remises excessives | Cause n°2 — Surcoût alimentaire non répercuté |
|---|---|---|
| **Où** | Canal Commercial terrain, au Sénégal et au Cameroun | Catégorie Alimentaire, dans les 6 pays |
| **Depuis quand** | Avril 2026 (2e trimestre) | Juillet 2026 (3e trimestre) |
| **Ce qu'on observe** | Remise ≈ 5 % jusqu'au T1 2026, puis 14 à 15 % | Taux de marge Alimentaire ≈ 14 %, puis 5,5 % |
| **Marge perdue en 2026** | **≈ 33 900 $** | **≈ 27 300 $** (2e semestre) |
| **Effet sur le taux de marge** | −1,6 pt | −1,3 pt |

**Méthode, expliquée simplement :**
- **Remises.** On prend comme référence la remise « normale », c'est-à-dire le taux de remise moyen 2025 de chaque canal : 4,9 % pour le terrain, 2,9 % pour WhatsApp et 2,1 % pour le site web. On ne regarde que les couples pays-canal anormaux en 2026, ceux dont la remise dépasse 8 %. Ce sont Sénégal · terrain (12,7 %) et Cameroun · terrain (12,6 %). Pour chaque vente, la perte vaut (remise accordée − remise de référence) × CA brut, sans jamais compter une perte négative.
- **Coûts.** Pour chaque produit, on calcule son ratio coût/prix au 1er semestre 2026, avant la hausse. Pour chaque vente Alimentaire du 2e semestre, le coût « attendu » vaut CA brut × ce ratio. La perte est le coût réel moins le coût attendu.
- **Cascade du taux de marge :** 20,8 % en 2025 → remises −1,6 pt → surcoût −1,3 pt → autres effets +1,6 pt → 19,6 % en 2026. Les « autres effets » sont le reste qui boucle le calcul : effet du mix produits, légère hausse de marge des autres catégories et des autres pays.

**Limites :**
- Ce sont des **ordres de grandeur**. Le montant dépend de la référence choisie. Avec les références de l'étape SQL (taux 2025 du pays et du canal ; taux de marge Alimentaire 2025), on obtenait environ 33 k$ et 30 k$.
- On suppose que, sans remises excessives, les clients auraient acheté autant. En réalité, une partie du volume 2026 a peut-être été obtenue grâce à ces remises.
- La perte sur les coûts ne couvre que le 2e semestre 2026 et l'Alimentaire. Une hausse plus faible sur d'autres catégories ne serait pas comptée.
- Les deux causes réunies (≈ 61 k$) dépassent la baisse nette de marge, car d'autres effets positifs la compensent en partie.

## 3. Objectifs 2026

| Pays | Réalisé | Objectif | Atteinte |
|---|---|---|---|
| Sénégal | 469 452 $ | 420 500 $ | **111,6 % ✅** |
| Togo | 169 248 $ | 160 000 $ | **105,8 % ✅** |
| Cameroun | 319 046 $ | 327 000 $ | 97,6 % |
| RDC | 721 710 $ | 754 500 $ | 95,7 % |
| Congo | 304 888 $ | 324 500 $ | 94,0 % |
| Gabon | 181 818 $ | 195 000 $ | 93,2 % |
| **Total** | **2 166 163 $** | **2 181 500 $** | **99,3 %** |

Seuls **2 pays sur 6** atteignent leur objectif. Le Sénégal, premier en atteinte, est aussi le pays qui perd le plus de marge : un objectif fixé uniquement en CA peut encourager les remises.

## 4. Segmentation RFM

**Méthode :**
- **R**écence : jours entre la dernière commande et le 01/01/2027.
- **F**réquence : nombre de commandes.
- **M**ontant : CA net 2025-2026.
- Chaque critère est noté de 1 à 5 par quintiles, c'est-à-dire 5 groupes de taille égale. Pour la récence, une petite valeur est une bonne note.

**Règles :** le client est classé dans le **premier** segment dont il remplit la condition.

| Segment | Règle | Clients | Part des clients | CA 2025-2026 | Part du CA |
|---|---|---|---|---|---|
| Champions | R, F et M ≥ 4 | 166 | 18,8 % | 2 301 058 $ | **58,7 %** |
| Fidèles | R ≥ 3 et F ≥ 3 | 225 | 25,5 % | 799 290 $ | 20,4 % |
| À potentiel | R ≥ 4 | 88 | 10,0 % | 70 644 $ | 1,8 % |
| À risque | tous les autres | 261 | 29,6 % | 437 803 $ | 11,2 % |
| Perdus | R = 1 et plus de 180 jours sans commande | 142 | 16,1 % | 307 940 $ | 7,9 % |

Le résultat est dans `data/processed/segments_clients.csv` (882 clients) et alimente Power BI.

**Clients à protéger :**
- **Les 166 Champions** font près de 59 % du CA. Il faut les garder, sans les « fidéliser » par des remises excessives.
- **Les clients « À risque »** pèsent 11 % du CA. Voici les 10 plus importants, à appeler en priorité (8 grossistes et 2 supermarchés) :

| # | Client | Type | Ville | Dernière commande | CA 2025-2026 |
|---|---|---|---|---|---|
| 1 | Dépôt Bongo Frères | Grossiste | Kinshasa | 26/10/2026 | 19 435 $ |
| 2 | Comptoir Bongo | Grossiste | Kinshasa | 09/11/2026 | 17 373 $ |
| 3 | Dépôt Kouassi Center | Grossiste | Yaoundé | 11/10/2026 | 16 675 $ |
| 4 | Dépôt Diop Plus | Grossiste | Dakar | 03/11/2026 | 14 347 $ |
| 5 | Supérette Kabila | Supermarché | Dakar | 06/08/2026 | 14 078 $ |
| 6 | Comptoir Ekotto Plus | Grossiste | Kinshasa | 20/10/2026 | 13 083 $ |
| 7 | Groupe Kouassi Frères | Grossiste | Yaoundé | 10/11/2026 | 12 239 $ |
| 8 | Comptoir Diop Center | Grossiste | Libreville | 04/09/2026 | 11 079 $ |
| 9 | Supermarché Mutombo Center | Supermarché | Lomé | 07/09/2026 | 10 071 $ |
| 10 | Comptoir Bongo Frères | Grossiste | Lomé | 28/10/2026 | 9 333 $ |

## 5. Ce que je retiens

1. **La croissance n'est pas rentable.** Le CA net 2026 atteint 2 166 163 $ (+23,7 %), avec plus de clients (+13,2 %) et un panier plus gros (+6,6 %). Mais la marge ne progresse que de 16,2 % : le taux de marge passe de 20,8 % à 19,6 % (−1,3 pt).
2. **Remises excessives : ≈ 34 k$ de marge perdue en 2026 (−1,6 pt).** C'est uniquement le canal terrain au Sénégal et au Cameroun, où la remise passe d'environ 5 % à 14-15 % depuis avril 2026.
3. **Surcoût alimentaire non répercuté : ≈ 27 k$ au 2e semestre 2026 (−1,3 pt).** Depuis juillet 2026, le coût d'achat de l'Alimentaire a augmenté sans hausse des prix de vente. Son taux de marge tombe de 14 % à 5,5 %. Ces montants sont des ordres de grandeur.
4. **Clients à protéger.** Les 166 Champions (19 % des clients) font 59 % du CA. 261 clients « À risque » pèsent 11 % du CA (438 k$ sur 2 ans), dont 10 comptes prioritaires, surtout des grossistes. Objectifs 2026 : 2 pays sur 6 seulement (Sénégal et Togo), 99,3 % au total.

## 6. Questions possibles du formateur

1. **Pourquoi vos pertes ne sont-elles pas les mêmes qu'en SQL ?**
   Parce que la référence change. En SQL, j'ai comparé au taux 2025 du même pays et du même canal. En Python, les consignes imposent le taux 2025 du canal, et le ratio du 1er semestre 2026 pour les coûts. Les deux méthodes donnent le même ordre de grandeur (≈ 30 k$ chacune) et le même diagnostic.

2. **Pourquoi `rank(method="first")` avant `pd.qcut` ?**
   Beaucoup de clients ont la même fréquence. Sans départager les ex aequo, `qcut` ne peut pas former 5 groupes de taille égale et échoue. `rank` donne à chacun un rang unique.

3. **Pourquoi la récence est-elle notée « à l'envers » ?**
   Un client qui a commandé récemment est un bon client. On classe donc du plus ancien au plus récent : le plus récent obtient 5.

4. **Pourquoi 882 clients segmentés et pas 900 ?**
   18 clients n'ont aucune vente livrée en 2025-2026 : on ne peut pas calculer leur récence ni leur montant. Ce ne sont pas des clients perdus, ils n'ont jamais acheté sur la période.

5. **Que sont les « autres effets » de la cascade ?**
   C'est la part de l'évolution du taux de marge que les deux causes n'expliquent pas. Ici, elle vaut +1,6 pt : les autres catégories et les autres pays ont un peu amélioré leur marge, ce qui masque en partie les deux problèmes.

## Fichiers produits

- `03_python/analyse_sokoplus_starter.ipynb` : notebook complété et exécuté (15 cellules de code, 0 erreur).
- `data/processed/segments_clients.csv` : les segments RFM pour Power BI.
- `images/` : 6 graphiques en **HTML interactif**. L'export PNG avec kaleido s'est bloqué sur ce poste. La fonction `sauver()` limite désormais l'export à 30 secondes, puis enregistre une version HTML.
- `streamlit_app/app.py` : application de présentation en 3 pages (Vue d'ensemble, Diagnostic de la marge, Clients), prête à publier sur Streamlit Community Cloud.
