-- =============================================================================
-- SokoPlus Distribution — Étape SQL 6 : répondre aux questions de la Direction   [À COMPLÉTER]
-- -----------------------------------------------------------------------------
-- « Nos ventes ont fortement progressé en 2026, mais notre rentabilité baisse.
--   Où perdons-nous de la marge, et que faire en 2027 ? »
-- Pour chaque question : la requête, puis le résultat et VOTRE interprétation en commentaire.
-- =============================================================================

-- Q1. CA net, marge brute, taux de marge, panier moyen, clients actifs par année,
--     avec l'évolution en % par rapport à l'année précédente.
-- 💡 une CTE par année, puis LAG(...) OVER (ORDER BY annee)
WITH par_annee AS (
    SELECT
        EXTRACT(YEAR FROM date_commande)::INT AS annee,
        SUM(ca_net)                           AS ca_net,
        SUM(marge_brute)                      AS marge_brute,
        COUNT(DISTINCT commande_id)           AS nb_commandes,
        COUNT(DISTINCT client_id)             AS clients_actifs
    FROM clean.fact_ventes
    GROUP BY 1
)
SELECT
    annee,
    ROUND(ca_net)                                      AS ca_net,
    ROUND(marge_brute)                                 AS marge_brute,
    ROUND(100 * marge_brute / ca_net, 1)               AS taux_marge_pct,
    ROUND(ca_net / nb_commandes, 2)                    AS panier_moyen,
    clients_actifs,
    ROUND(100 * (ca_net / LAG(ca_net) OVER w - 1), 1)                                  AS evol_ca_pct,
    ROUND(100 * (marge_brute / LAG(marge_brute) OVER w - 1), 1)                        AS evol_marge_pct,
    ROUND(100 * marge_brute / ca_net - 100 * LAG(marge_brute / ca_net) OVER w, 1)      AS evol_taux_marge_pts,
    ROUND(100 * ((ca_net / nb_commandes) / LAG(ca_net / nb_commandes) OVER w - 1), 1)  AS evol_panier_pct,
    ROUND(100 * (clients_actifs::NUMERIC / LAG(clients_actifs) OVER w - 1), 1)         AS evol_clients_pct
FROM par_annee
WINDOW w AS (ORDER BY annee)
ORDER BY annee;
-- Résultat : 2025 : CA net 1 750 572 · marge 364 643 · taux 20,8 % · panier 287,03 · 748 clients actifs
--            2026 : CA net 2 166 163 · marge 423 594 · taux 19,6 % · panier 305,87 · 847 clients actifs
--            Évolution : CA +23,7 % · marge +16,2 % · taux de marge −1,3 pt · panier +6,6 % · clients +13,2 %
-- Interprétation : la croissance est saine en volume (plus de clients, paniers plus gros), mais la marge
-- progresse 7 points moins vite que le CA. Au taux de 2025, la marge 2026 aurait été supérieure d'environ 27 600 $.


-- Q2. Par pays : taux de marge 2025 vs 2026 côte à côte. Où la baisse est-elle la plus forte ?
-- 💡 SUM(...) FILTER (WHERE date_commande >= '2026-01-01')
SELECT
    c.pays,
    ROUND(100 * SUM(f.marge_brute) FILTER (WHERE f.date_commande <  '2026-01-01')
              / SUM(f.ca_net)      FILTER (WHERE f.date_commande <  '2026-01-01'), 1) AS taux_marge_2025,
    ROUND(100 * SUM(f.marge_brute) FILTER (WHERE f.date_commande >= '2026-01-01')
              / SUM(f.ca_net)      FILTER (WHERE f.date_commande >= '2026-01-01'), 1) AS taux_marge_2026,
    ROUND(100 * SUM(f.marge_brute) FILTER (WHERE f.date_commande >= '2026-01-01')
              / SUM(f.ca_net)      FILTER (WHERE f.date_commande >= '2026-01-01')
        - 100 * SUM(f.marge_brute) FILTER (WHERE f.date_commande <  '2026-01-01')
              / SUM(f.ca_net)      FILTER (WHERE f.date_commande <  '2026-01-01'), 1) AS ecart_pts,
    ROUND(SUM(f.ca_net) FILTER (WHERE f.date_commande >= '2026-01-01'))               AS ca_net_2026
FROM clean.fact_ventes f
JOIN clean.dim_client c ON c.client_id = f.client_id
GROUP BY c.pays
ORDER BY ecart_pts;
-- Résultat : Sénégal 20,8 % -> 17,2 % (−3,6 pts) · Cameroun 21,0 % -> 17,8 % (−3,2 pts) ·
--            Togo −0,5 · Congo −0,2 · RDC 0,0 · Gabon +0,5
-- Interprétation : la baisse n'est PAS générale, elle est concentrée sur 2 pays : Sénégal et Cameroun
-- (788 k$ de CA 2026 à eux deux, 36 % du total). Les 4 autres pays sont stables.


-- Q3. Piste n°1 — les remises : taux de remise par pays, canal et semestre.
--     N'affichez que les combinaisons au-dessus de 8 %.
-- 💡 taux de remise = SUM(montant_remise) / SUM(ca_brut) ; HAVING
SELECT
    c.pays,
    f.canal,
    TO_CHAR(f.date_commande, 'YYYY') || '-S' || CASE WHEN EXTRACT(MONTH FROM f.date_commande) <= 6 THEN 1 ELSE 2 END AS semestre,
    ROUND(100 * SUM(f.montant_remise) / SUM(f.ca_brut), 1) AS taux_remise_pct,
    ROUND(SUM(f.montant_remise))                           AS montant_remises,
    ROUND(SUM(f.ca_brut))                                  AS ca_brut
FROM clean.fact_ventes f
JOIN clean.dim_client c ON c.client_id = f.client_id
GROUP BY c.pays, f.canal, semestre
HAVING SUM(f.montant_remise) / SUM(f.ca_brut) > 0.08
ORDER BY taux_remise_pct DESC;
-- Résultat : 4 combinaisons seulement au-dessus de 8 %, toutes « Commercial terrain » en 2026 :
--   Sénégal 2026-S2 14,5 % · Cameroun 2026-S2 14,2 % · Cameroun 2026-S1 10,5 % · Sénégal 2026-S1 9,9 %

-- Pour comparer : le taux de remise « normal » (toutes combinaisons) par semestre
SELECT
    TO_CHAR(date_commande, 'YYYY') || '-S' || CASE WHEN EXTRACT(MONTH FROM date_commande) <= 6 THEN 1 ELSE 2 END AS semestre,
    ROUND(100 * SUM(montant_remise) / SUM(ca_brut), 1) AS taux_remise_pct
FROM clean.fact_ventes
GROUP BY 1
ORDER BY 1;
-- Résultat : 3,9 % en 2025-S1 et 2025-S2 · 4,5 % en 2026-S1 · 5,5 % en 2026-S2
-- Interprétation (piste n°1 confirmée) : les commerciaux terrain du Sénégal et du Cameroun accordent
-- depuis début 2026 des remises 2,5 à 3,7 fois supérieures à la moyenne, et cela s'aggrave au S2.
-- C'est ce qui explique la baisse de marge propre à ces 2 pays (Q2).


-- Q4. Piste n°2 — les coûts : taux de marge par catégorie et par trimestre.
--     Quelle catégorie décroche, et à partir de quand ?
-- 💡 TO_CHAR(date_commande, 'YYYY-"T"Q')
-- (présenté en tableau croisé : une ligne par catégorie, une colonne par trimestre)
WITH t AS (
    SELECT p.categorie,
           TO_CHAR(f.date_commande, 'YYYY-"T"Q') AS trimestre,
           f.marge_brute, f.ca_net
    FROM clean.fact_ventes f
    JOIN clean.dim_produit p ON p.produit_id = f.produit_id
)
SELECT
    categorie,
    ROUND(100 * SUM(marge_brute) FILTER (WHERE trimestre = '2025-T1') / SUM(ca_net) FILTER (WHERE trimestre = '2025-T1'), 1) AS "2025-T1",
    ROUND(100 * SUM(marge_brute) FILTER (WHERE trimestre = '2025-T2') / SUM(ca_net) FILTER (WHERE trimestre = '2025-T2'), 1) AS "2025-T2",
    ROUND(100 * SUM(marge_brute) FILTER (WHERE trimestre = '2025-T3') / SUM(ca_net) FILTER (WHERE trimestre = '2025-T3'), 1) AS "2025-T3",
    ROUND(100 * SUM(marge_brute) FILTER (WHERE trimestre = '2025-T4') / SUM(ca_net) FILTER (WHERE trimestre = '2025-T4'), 1) AS "2025-T4",
    ROUND(100 * SUM(marge_brute) FILTER (WHERE trimestre = '2026-T1') / SUM(ca_net) FILTER (WHERE trimestre = '2026-T1'), 1) AS "2026-T1",
    ROUND(100 * SUM(marge_brute) FILTER (WHERE trimestre = '2026-T2') / SUM(ca_net) FILTER (WHERE trimestre = '2026-T2'), 1) AS "2026-T2",
    ROUND(100 * SUM(marge_brute) FILTER (WHERE trimestre = '2026-T3') / SUM(ca_net) FILTER (WHERE trimestre = '2026-T3'), 1) AS "2026-T3",
    ROUND(100 * SUM(marge_brute) FILTER (WHERE trimestre = '2026-T4') / SUM(ca_net) FILTER (WHERE trimestre = '2026-T4'), 1) AS "2026-T4"
FROM t
GROUP BY categorie
ORDER BY categorie;
-- Résultat : Alimentaire stable autour de 14 % jusqu'au 2026-T2 (13,5 %), puis s'effondre à 5,5 %
--            aux 2026-T3 et 2026-T4. Les 4 autres catégories restent stables (écarts < 1 pt).
-- Interprétation (piste n°2 confirmée) : à partir de juillet 2026, le coût d'achat de l'Alimentaire est passé
-- de 82 % à 89 % du prix de vente, sans hausse des prix de vente. La hausse touche les 6 pays ; elle est
-- masquée dans les 4 pays où les autres catégories progressent un peu (Q2).

-- Ordre de grandeur de chaque cause en dollars (le chiffrage détaillé sera fait en Python)
--   Piste 1 : remises au-delà du taux 2025 du même pays, sur le canal terrain Sénégal + Cameroun en 2026
--   Piste 2 : marge Alimentaire du S2 2026 recalculée au taux de marge Alimentaire de 2025
WITH base AS (
    SELECT f.*, c.pays, p.categorie
    FROM clean.fact_ventes f
    JOIN clean.dim_client  c ON c.client_id  = f.client_id
    JOIN clean.dim_produit p ON p.produit_id = f.produit_id
),
ref_rem AS (       -- taux de remise 2025 de chaque pays, canal terrain
    SELECT pays, SUM(montant_remise) / SUM(ca_brut) AS taux
    FROM base
    WHERE canal = 'Commercial terrain' AND pays IN ('Sénégal', 'Cameroun') AND date_commande < '2026-01-01'
    GROUP BY pays
),
ref_alim AS (      -- taux de marge Alimentaire 2025
    SELECT SUM(marge_brute) / SUM(ca_net) AS taux
    FROM base
    WHERE categorie = 'Alimentaire' AND date_commande < '2026-01-01'
)
SELECT 'Piste 1 : remises terrain Sénégal + Cameroun (2026)' AS cause,
       ROUND(SUM(b.montant_remise - b.ca_brut * r.taux))    AS marge_perdue_usd
FROM base b
JOIN ref_rem r ON r.pays = b.pays
WHERE b.canal = 'Commercial terrain' AND b.date_commande >= '2026-01-01'
UNION ALL
SELECT 'Piste 2 : coûts Alimentaire non répercutés (2026-S2)',
       ROUND(SUM(b.ca_net) * (SELECT taux FROM ref_alim) - SUM(b.marge_brute))
FROM base b
WHERE b.categorie = 'Alimentaire' AND b.date_commande >= '2026-07-01';
-- Résultat : piste 1 (remises) ≈ 32 949 $ · piste 2 (coûts Alimentaire) ≈ 29 523 $
-- Interprétation : les deux causes pèsent autant (≈ 62 k$ au total). C'est plus que l'écart global de
-- 27,6 k$ (Q1), car d'autres catégories ont légèrement amélioré leur marge et compensent en partie.


-- Q5. Tendance mensuelle : CA net, cumul annuel et moyenne mobile sur 3 mois.
-- 💡 SUM(...) OVER (PARTITION BY année ORDER BY mois) ; AVG(...) OVER (ORDER BY mois ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)
WITH mensuel AS (
    SELECT DATE_TRUNC('month', date_commande)::DATE AS mois,
           SUM(ca_net)                             AS ca_net
    FROM clean.fact_ventes
    GROUP BY 1
)
SELECT
    TO_CHAR(mois, 'YYYY-MM')                                                          AS mois,
    ROUND(ca_net)                                                                     AS ca_net,
    ROUND(SUM(ca_net) OVER (PARTITION BY EXTRACT(YEAR FROM mois) ORDER BY mois))      AS cumul_annuel,
    ROUND(AVG(ca_net) OVER (ORDER BY mois ROWS BETWEEN 2 PRECEDING AND CURRENT ROW))  AS moyenne_mobile_3m
FROM mensuel
ORDER BY mois;
-- Résultat : 2025 progresse régulièrement de 104 k$ (janvier) à 213 k$ (décembre). 2026 démarre à 162 k$,
-- creuse en février (137 k$), puis accélère au S2 (194 k$ en juillet -> 248 k$ en décembre). Le cumul 2026
-- est au-dessus de celui de 2025 chaque mois (1 530 k$ contre 1 196 k$ fin septembre) ; la moyenne mobile passe
-- de 156 k$ en juin à 212 k$ en décembre.
-- Interprétation : décembre est le pic chaque année (fêtes). Le S2 2026 est le plus dynamique en CA, mais c'est
-- aussi le moment où les deux pistes de marge s'aggravent : on a « acheté » une partie de ce volume.


-- Q6. Les 3 produits qui rapportent le plus de marge dans chaque catégorie en 2026.
-- 💡 RANK() OVER (PARTITION BY categorie ORDER BY SUM(marge_brute) DESC)
WITH classement AS (
    SELECT
        p.categorie,
        p.nom_produit,
        SUM(f.marge_brute)                                                     AS marge_2026,
        SUM(f.marge_brute) / SUM(f.ca_net)                                     AS taux_marge,
        RANK() OVER (PARTITION BY p.categorie ORDER BY SUM(f.marge_brute) DESC) AS rang
    FROM clean.fact_ventes f
    JOIN clean.dim_produit p ON p.produit_id = f.produit_id
    WHERE f.date_commande >= '2026-01-01'
    GROUP BY p.categorie, p.nom_produit
)
SELECT categorie, rang, nom_produit,
       ROUND(marge_2026)          AS marge_2026,
       ROUND(100 * taux_marge, 1) AS taux_marge_pct
FROM classement
WHERE rang <= 3
ORDER BY categorie, rang;
-- Résultat (marge 2026) : Petit électroménager : Ventilateur 31,3 k$, Mixeur 27,4 k$, Réchaud 27,4 k$ ·
--   Alimentaire : Farine 50 kg 21,1 k$, Riz 25 kg 14,9 k$, Huile 5 L 5,2 k$ · Électronique : Kit solaire 17,7 k$,
--   Smartphone 13,8 k$, Téléphone double SIM 13,0 k$ · Boissons : Boisson énergisante 13,7 k$, Malt 12,6 k$,
--   Soda cola 9,7 k$ · Hygiène : Couches 10,7 k$, Détergent 10,6 k$, Lessive 7,3 k$
-- Interprétation : le Petit électroménager est le moteur de marge (taux 25-27 %). Les produits phares de
-- l'Alimentaire (farine, riz, huile) n'ont plus que 8-10 % de taux de marge sur l'année : c'est là qu'il faut revoir les prix.


-- Q7. Loi de Pareto : combien de clients font 80 % du CA 2026 ?
-- 💡 part cumulée = SUM(ca) OVER (ORDER BY ca DESC) / SUM(ca) OVER ()
WITH ca_client AS (
    SELECT client_id, SUM(ca_net) AS ca
    FROM clean.fact_ventes
    WHERE date_commande >= '2026-01-01'
    GROUP BY client_id
),
cumul AS (
    SELECT client_id, ca,
           SUM(ca) OVER (ORDER BY ca DESC, client_id) / SUM(ca) OVER () AS part_cumulee
    FROM ca_client
)
SELECT
    COUNT(*)                                       AS clients_actifs_2026,
    COUNT(*) FILTER (WHERE part_cumulee <= 0.80) + 1 AS clients_pour_80pct_ca,   -- +1 : le client qui fait franchir les 80 %
    ROUND(100.0 * (COUNT(*) FILTER (WHERE part_cumulee <= 0.80) + 1) / COUNT(*), 1) AS part_des_clients_pct
FROM cumul;
-- Résultat : 202 clients sur 847 actifs en 2026 (23,8 %) font 80 % du CA 2026.
-- Interprétation : un Pareto proche du « 20/80 » classique : ces 202 clients sont la priorité de la
-- relation commerciale (suivi dédié, et attention à ne pas les « fidéliser » par des remises excessives).


-- Q8. Clients à risque : actifs en 2025, mais aucune commande depuis le 1er juillet 2026.
-- 💡 HAVING MAX(date_commande) < '2026-07-01'
WITH a_risque AS (
    SELECT
        f.client_id,
        MAX(f.date_commande)                                       AS derniere_commande,
        SUM(f.ca_net) FILTER (WHERE f.date_commande < '2026-01-01') AS ca_2025
    FROM clean.fact_ventes f
    GROUP BY f.client_id
    HAVING COUNT(*) FILTER (WHERE f.date_commande < '2026-01-01') > 0   -- actif en 2025
       AND MAX(f.date_commande) < '2026-07-01'                          -- muet depuis le 1er juillet 2026
)
SELECT
    COUNT(*)              AS nb_clients_a_risque,
    ROUND(SUM(ca_2025))   AS ca_2025_en_jeu,
    ROUND(100 * SUM(ca_2025) / (SELECT SUM(ca_net) FROM clean.fact_ventes WHERE date_commande < '2026-01-01'), 1) AS part_ca_2025_pct
FROM a_risque;
-- Résultat : 124 clients à risque, qui pesaient 214 304 $ de CA en 2025 (12,2 % du CA 2025).

-- Les 10 plus gros clients à risque (à appeler en priorité)
SELECT
    c.client_id, c.nom_client, c.type_client, c.pays,
    MAX(f.date_commande)                                                AS derniere_commande,
    ROUND(SUM(f.ca_net) FILTER (WHERE f.date_commande < '2026-01-01')) AS ca_2025
FROM clean.fact_ventes f
JOIN clean.dim_client c ON c.client_id = f.client_id
GROUP BY c.client_id, c.nom_client, c.type_client, c.pays
HAVING COUNT(*) FILTER (WHERE f.date_commande < '2026-01-01') > 0
   AND MAX(f.date_commande) < '2026-07-01'
ORDER BY ca_2025 DESC
LIMIT 10;
-- Résultat : en tête, 7 grossistes à plus de 12 k$ de CA 2025 chacun : Groupe Ekotto Plus (RDC, 20,6 k$),
-- Dépôt Ondo Plus (Gabon, 20,5 k$), Groupe Mutombo (Congo, 17,4 k$), Groupe Mbala (RDC, 16,3 k$),
-- Groupe Diop & Fils (RDC, 13,2 k$), Dépôt Fall Express (Cameroun, 12,4 k$), Groupe Massamba Center (Congo, 12,4 k$).
-- Interprétation : les plus gros comptes à risque sont des GROSSISTES. Ces 7 comptes à eux seuls représentent
-- ~113 k$ de CA 2025 (la moitié du CA en jeu) : une liste d'appels prioritaire pour les commerciaux.


-- Q9. Réalisé vs objectif 2026 par pays (les objectifs viennent de votre fichier Excel).
--     Quels pays ont atteint leur objectif ?
WITH realise AS (
    SELECT c.pays, SUM(f.ca_net) AS ca_net_2026
    FROM clean.fact_ventes f
    JOIN clean.dim_client c ON c.client_id = f.client_id
    WHERE f.date_commande BETWEEN '2026-01-01' AND '2026-12-31'
    GROUP BY c.pays
),
objectif AS (
    SELECT pays, SUM(objectif_ca) AS objectif_2026
    FROM clean.objectifs
    GROUP BY pays
)
SELECT
    o.pays,
    ROUND(r.ca_net_2026)                           AS ca_net_2026,
    ROUND(o.objectif_2026)                         AS objectif_2026,
    ROUND(r.ca_net_2026 - o.objectif_2026)         AS ecart,
    ROUND(100 * r.ca_net_2026 / o.objectif_2026, 1) AS taux_atteinte_pct,
    CASE WHEN r.ca_net_2026 >= o.objectif_2026 THEN 'Atteint' ELSE 'Non atteint' END AS statut
FROM objectif o
LEFT JOIN realise r ON r.pays = o.pays       -- LEFT JOIN : un pays sans vente resterait visible
ORDER BY taux_atteinte_pct DESC;
-- Résultat : Atteint : Sénégal 111,6 % (+49,0 k$) · Togo 105,8 % (+9,2 k$)
--            Non atteint : Cameroun 97,6 % · RDC 95,7 % (−32,8 k$) · Congo 94,0 % · Gabon 93,2 %
--            Total : 2 166 163 réalisés pour 2 181 500 d'objectif, soit 99,3 %.
-- Interprétation : seuls 2 pays sur 6 atteignent leur objectif, mais le 1er (Sénégal) est aussi celui qui
-- perd le plus de marge (Q2) et accorde le plus de remises (Q3) : un objectif de CA seul ne suffit pas.


-- ✍️ CONCLUSION SQL : en 3 lignes, que répondez-vous déjà à la Directrice ?
--
-- 1. Le CA 2026 progresse de +23,7 % mais le taux de marge perd 1,3 pt (20,8 % -> 19,6 %), soit ≈ 27,6 k$ de marge en moins.
-- 2. Deux causes de poids égal : remises excessives du canal terrain au Sénégal et au Cameroun (≈ 33 k$) et
--    hausse des coûts de l'Alimentaire non répercutée depuis juillet 2026 (≈ 30 k$, taux de marge 14 % -> 5,5 %).
-- 3. Pour 2027 : plafonner les remises terrain, revoir les prix de l'Alimentaire, fixer des objectifs de MARGE
--    (pas seulement de CA), et relancer en priorité les 124 clients à risque, surtout les grossistes.
