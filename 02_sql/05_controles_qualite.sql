-- =============================================================================
-- SokoPlus Distribution — Étape SQL 5 : contrôler le nettoyage   [À COMPLÉTER]
-- Un analyste senior prouve que ses chiffres sont justes AVANT de les présenter.
-- =============================================================================

-- TODO 1 : Un tableau « ce que le nettoyage a retiré » :
--   clients bruts / clients uniques / commandes brutes / commandes rattachées /
--   commandes livrées / lignes brutes / lignes retenues
-- 💡 une suite de SELECT 'libellé', COUNT(*) FROM ... réunis par UNION ALL
-- ✅ attendu : 900 clients uniques, 32 641 lignes retenues
SELECT 1 AS ordre, 'Clients bruts'          AS etape, COUNT(*) AS nb FROM raw.clients
UNION ALL SELECT 2, 'Clients uniques',                COUNT(*) FROM clean.dim_client
UNION ALL SELECT 3, 'Commandes brutes',               COUNT(*) FROM raw.commandes
UNION ALL SELECT 4, 'Commandes rattachées à un client', COUNT(*) FROM clean.commandes
UNION ALL SELECT 5, 'Commandes livrées',              COUNT(*) FROM clean.commandes WHERE statut = 'Livrée'
UNION ALL SELECT 6, 'Lignes brutes',                  COUNT(*) FROM raw.lignes_commande
UNION ALL SELECT 7, 'Lignes uniques (sans doublon)',  COUNT(DISTINCT ligne_id) FROM raw.lignes_commande
UNION ALL SELECT 8, 'Lignes retenues (fact_ventes)',  COUNT(*) FROM clean.fact_ventes
ORDER BY ordre;
-- Résultat :
--   Clients bruts 914 -> clients uniques 900          (-14 doublons exacts)          ✅ 900
--   Commandes brutes 14 226 -> rattachées 14 217      (-9 orphelines C9000 à C9008)
--   Commandes livrées 13 201                          (-744 annulées, -272 retournées)
--   Lignes brutes 35 517 -> uniques 35 367            (-150 doublons exacts)
--   Lignes retenues 32 641                            ✅ 32 641
-- Interprétation : chaque écart correspond exactement à un problème mesuré au script 03.

-- Détail : pourquoi 2 726 lignes uniques ont-elles été retirées ? (1 motif par ligne, dans l'ordre)
WITH l AS (SELECT DISTINCT ON (ligne_id) * FROM raw.lignes_commande ORDER BY ligne_id)
SELECT CASE
           WHEN c.commande_id IS NULL                  THEN '1. commande orpheline'
           WHEN c.statut <> 'Livrée'                   THEN '2. commande annulée ou retournée'
           WHEN l.quantite::INT NOT BETWEEN 1 AND 999  THEN '3. quantité hors 1-999'
           ELSE '4. retenue'
       END      AS motif,
       COUNT(*) AS nb_lignes
FROM l
LEFT JOIN clean.commandes c ON c.commande_id = l.commande_id
GROUP BY 1
ORDER BY 1;
-- Résultat : orphelines 21 · annulées / retournées 2 533 · quantité hors 1-999 172 · retenues 32 641
--            (21 + 2 533 + 172 + 32 641 = 35 367 lignes uniques ✅)
-- Remarque : 172 et non 186 (180 + 6) quantités aberrantes, car les autres sont déjà comptées
-- dans un motif précédent (commande annulée / retournée / orpheline) ou étaient des doublons :
-- une ligne n'est comptée qu'une fois, sous son premier motif.
-- 20 commandes livrées disparaissent car TOUTES leurs lignes avaient une quantité invalide :
-- d'où 13 181 commandes dans fact_ventes (6 099 + 7 082) pour 13 201 commandes livrées.


-- TODO 2 : Vérifier qu'il ne reste que 6 villes et 3 canaux propres
SELECT 'ville' AS colonne, ville AS valeur, COUNT(*) AS nb FROM clean.dim_client GROUP BY ville
UNION ALL
SELECT 'canal', canal, COUNT(*) FROM clean.commandes GROUP BY canal
UNION ALL
SELECT 'statut', statut, COUNT(*) FROM clean.commandes GROUP BY statut
ORDER BY colonne, valeur;
-- Résultat : 6 villes  (Brazzaville 115, Dakar 180, Kinshasa 237, Libreville 110, Lomé 90, Yaoundé 168) ✅
--            3 canaux  (Commercial terrain 7 387, WhatsApp 4 319, Site web 2 511)                    ✅
--            3 statuts (Livrée 13 201, Annulée 744, Retournée 272)                                     ✅
-- (les 9 commandes orphelines retirées étaient toutes « livrées » : 13 210 au script 03 -> 13 201)

-- Le couple ville / pays est-il cohérent ? (chaque ville doit avoir un seul pays)
SELECT ville, pays, COUNT(*) AS nb_clients
FROM clean.dim_client
GROUP BY ville, pays
ORDER BY ville;
-- Résultat : 6 couples seulement, chaque ville a un seul pays (Kinshasa-RDC, Brazzaville-Congo,
-- Dakar-Sénégal, Yaoundé-Cameroun, Lomé-Togo, Libreville-Gabon) ✅ -> les analyses par pays sont fiables.


-- TODO 3 : Vérifier qu'aucune date n'est vide et que la période va du 01/01/2025 au 31/12/2026
SELECT
    COUNT(*) FILTER (WHERE date_commande IS NULL) AS dates_vides_commandes,
    MIN(date_commande)                            AS premiere_date,
    MAX(date_commande)                            AS derniere_date
FROM clean.commandes;

SELECT
    COUNT(*) FILTER (WHERE date_commande IS NULL) AS dates_vides_ventes,
    MIN(date_commande)                            AS premiere_vente,
    MAX(date_commande)                            AS derniere_vente
FROM clean.fact_ventes;
-- Résultat : 0 date vide dans commandes comme dans fact_ventes ; période du 2025-01-01 au 2026-12-31 ✅
-- Interprétation : les 841 dates JJ/MM/AAAA ont toutes été converties (aucun NULL, aucune date hors période).


-- TODO 4 : Vérifier que CA brut − remises = CA net (à l'arrondi près)
SELECT
    SUM(ca_brut)                              AS total_ca_brut,
    SUM(montant_remise)                       AS total_remises,
    SUM(ca_net)                               AS total_ca_net,
    SUM(ca_brut) - SUM(montant_remise) - SUM(ca_net) AS ecart_total,
    COUNT(*) FILTER (WHERE ABS(ca_brut - montant_remise - ca_net) > 0.01) AS lignes_ecart_sup_1_centime
FROM clean.fact_ventes;

-- Même logique pour la marge : CA net − coût total = marge brute
SELECT
    COUNT(*) FILTER (WHERE ABS(ca_net - cout_total - marge_brute) > 0.01) AS lignes_marge_incoherente
FROM clean.fact_ventes;
-- Résultat : CA brut 4 103 990,42 − remises 187 263,94 = 3 916 726,48 vs CA net 3 916 734,51
--            -> écart total de 8,03 $ ; 0 ligne avec un écart de plus d'1 centime ✅
--            Marge : 0 ligne incohérente ✅
-- Interprétation : chaque colonne est arrondie séparément à 2 décimales, donc 803 lignes
-- ont un écart d'exactement 1 centime (quand le montant tombe pile sur un demi-centime,
-- la remise et le CA net sont tous deux arrondis vers le haut).
-- 8 $ sur 3,9 M$ = 0,0002 % : c'est l'« arrondi près » attendu, pas une erreur.


-- TODO 5 : Les chiffres de référence par année : CA net, marge brute, nombre de commandes
-- ✅ attendu : CA net 2025 = 1 750 572 · CA net 2026 = 2 166 163
SELECT
    EXTRACT(YEAR FROM date_commande)::INT          AS annee,
    ROUND(SUM(ca_net))                             AS ca_net,
    ROUND(SUM(marge_brute))                        AS marge_brute,
    ROUND(100 * SUM(marge_brute) / SUM(ca_net), 1) AS taux_marge_pct,
    COUNT(DISTINCT commande_id)                    AS nb_commandes,
    COUNT(*)                                       AS nb_lignes
FROM clean.fact_ventes
GROUP BY 1
ORDER BY 1;
-- Résultat :
--   2025 : CA net 1 750 572 ✅ · marge brute 364 643 · taux de marge 20,8 % · 6 099 commandes · 15 132 lignes
--   2026 : CA net 2 166 163 ✅ · marge brute 423 594 · taux de marge 19,6 % · 7 082 commandes · 17 509 lignes
-- Interprétation : les 4 chiffres de contrôle sont retrouvés exactement -> le nettoyage est validé.
-- Premier constat métier : le CA net progresse de +23,7 % mais le taux de marge perd 1,3 point
-- (20,8 % -> 19,6 % ; 1,3 calculé sur les valeurs non arrondies 20,83 % et 19,55 %) : c'est bien le problème décrit par la Directrice, à creuser au script 06.
