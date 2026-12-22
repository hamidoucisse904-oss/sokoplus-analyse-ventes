# Étape SQL (PostgreSQL) — SokoPlus Distribution

**Ce que j'ai fait :** chargé les 3 exports ERP et les 2 fichiers Excel (`raw`), mesuré 11 problèmes de qualité (doublons, 25 écritures de villes, 2 formats de date, orphelins, quantités et prix invalides), construit un modèle en étoile nettoyé (`clean`) et des vues sans données personnelles pour Python et Power BI (`analytics`). Détails : [BILAN_SQL.md](BILAN_SQL.md).

**Contrôles :** 900 clients · 32 641 lignes de ventes · CA net 2025 = 1 750 572 $ · CA net 2026 = 2 166 163 $ : tous retrouvés ✅. Les scripts `02_sql/01` à `08` tournent d'affilée sans erreur.

**Résultats clés :**
1. CA net +23,7 % en 2026, mais taux de marge 20,8 % → 19,6 % (−1,3 pt).
2. Deux causes : remises terrain au Sénégal et au Cameroun (≈ 33 k$) et coûts Alimentaire non répercutés depuis juillet 2026 (≈ 30 k$).
3. 202 clients font 80 % du CA ; 124 clients à risque (214 k$ de CA 2025) ; objectifs atteints dans 2 pays sur 6.
