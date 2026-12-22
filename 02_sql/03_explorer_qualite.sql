-- =============================================================================
-- SokoPlus Distribution — Étape SQL 3 : profiler les données brutes   [À COMPLÉTER]
-- Règle d'or : on ne nettoie JAMAIS sans avoir d'abord mesuré les problèmes.
-- Pour chaque TODO, écrivez la requête puis notez le résultat en commentaire.
-- =============================================================================

-- EXEMPLE (fourni) : combien de lignes dans chaque table brute ?
SELECT 'clients' AS table_source, COUNT(*) AS nb FROM raw.clients
UNION ALL SELECT 'commandes', COUNT(*) FROM raw.commandes
UNION ALL SELECT 'lignes_commande', COUNT(*) FROM raw.lignes_commande;
-- Résultat : clients 914 · commandes 14 226 · lignes_commande 35 517
-- (+ produits_excel 48 et objectifs_excel 72, chargés par le script 02)

-- TODO 1 : Quels client_id apparaissent plusieurs fois dans raw.clients ?
-- 💡 GROUP BY + HAVING COUNT(*) > 1
-- Résultat : 14 clients en double (chacun 2 fois) : C1007, C1018, C1196, C1224, C1364,
--            C1526, C1652, C1686, C1749, C1781, C1836, C1861, C1875, C1881
SELECT client_id, COUNT(*) AS nb_occurrences
FROM raw.clients
GROUP BY client_id
HAVING COUNT(*) > 1
ORDER BY client_id;

-- Les doublons sont-ils des copies exactes ? (on compare toutes les colonnes)
SELECT COUNT(*) AS lignes_brutes,
       COUNT(DISTINCT client_id) AS clients_uniques,
       (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM raw.clients) t) AS lignes_distinctes
FROM raw.clients;
-- Résultat : 914 lignes brutes · 900 clients uniques · 900 lignes distinctes.
-- Interprétation : les 14 lignes en trop sont des COPIES EXACTES (toutes colonnes
-- identiques) -> on peut garder n'importe laquelle sans perdre d'information.
-- On retrouvera bien les 900 clients uniques attendus.


-- TODO 2 : De combien de façons différentes les villes sont-elles écrites ?
-- 💡 GROUP BY ville ORDER BY ville — regardez les majuscules et les espaces
-- Résultat : 25 écritures différentes pour 6 villes réelles
-- (les crochets [ ] rendent visibles les espaces en début / fin)
SELECT '[' || ville || ']' AS ville_brute, COUNT(*) AS nb_clients
FROM raw.clients
GROUP BY ville
ORDER BY LOWER(TRIM(ville)), ville;

SELECT COUNT(DISTINCT ville) AS nb_ecritures FROM raw.clients;
-- Résultat : 25 écritures. Détail des pièges :
--   Brazzaville : Brazzaville 99, brazzaville 9, BRAZZAVILLE 5, Brazza 4 (abréviation)
--   Dakar       : Dakar 159, ' Dakar' 10 (espace devant), DAKAR 8, dakar 5
--   Kinshasa    : Kinshasa 217, kinshasa 9, Kin 7 (abréviation), KINSHASA 5, 'Kinshasa ' 4 (espace derrière)
--   Libreville  : Libreville 102, libreville 4, 'Libreville ' 3, LIBREVILLE 2
--   Lomé        : Lomé 77, Lome 7 (sans accent), lomé 4, LOME 2
--   Yaoundé     : Yaoundé 148, yaoundé 9, YAOUNDE 8, Yaounde 7 (sans accent)
-- Interprétation : 4 types d'erreurs -> casse, espaces, accents manquants, abréviations.
-- Un simple TRIM + INITCAP ne suffit pas (Kin, Brazza, Lome, Yaounde) : il faut un CASE
-- sur LOWER(TRIM(ville)) qui liste toutes les variantes.


-- TODO 3 : Combien de clients ont un type_client vide ? Un email vide ?
-- 💡 COUNT(*) FILTER (WHERE COALESCE(TRIM(type_client), '') = '')
SELECT
    COUNT(*) FILTER (WHERE COALESCE(TRIM(type_client), '') = '') AS type_client_vide,
    COUNT(*) FILTER (WHERE COALESCE(TRIM(email), '') = '')       AS email_vide,
    COUNT(*)                                                     AS total_lignes
FROM raw.clients;
-- Résultat : 21 type_client vides · 162 emails vides (sur 914 lignes brutes).
-- Interprétation : on ne supprime pas ces clients (ils ont des commandes et du CA).
-- type_client vide -> 'Non renseigné' ; email vide -> NULL (et l'email ne sera de
-- toute façon pas exposé dans analytics).


-- TODO 4 : Les dates de commande sont-elles toutes au même format ?
-- 💡 Expressions régulières : date_commande ~ '^\d{4}-\d{2}-\d{2}$' (AAAA-MM-JJ)
--                             date_commande ~ '^\d{2}/\d{2}/\d{4}$' (JJ/MM/AAAA)
SELECT
    CASE
        WHEN date_commande ~ '^\d{4}-\d{2}-\d{2}$' THEN 'AAAA-MM-JJ'
        WHEN date_commande ~ '^\d{2}/\d{2}/\d{4}$' THEN 'JJ/MM/AAAA'
        ELSE 'autre / vide'
    END            AS format_date,
    COUNT(*)       AS nb_commandes,
    MIN(date_commande) AS exemple
FROM raw.commandes
GROUP BY 1
ORDER BY 2 DESC;
-- Résultat : AAAA-MM-JJ 13 385 commandes · JJ/MM/AAAA 841 commandes · aucun autre format, aucune vide.

-- JJ/MM ou MM/JJ ? Si le 1er nombre dépasse parfois 12, c'est forcément le jour.
SELECT
    COUNT(*) FILTER (WHERE SPLIT_PART(date_commande, '/', 1)::INT > 12) AS premier_nombre_sup_12,
    COUNT(*) FILTER (WHERE SPLIT_PART(date_commande, '/', 2)::INT > 12) AS deuxieme_nombre_sup_12
FROM raw.commandes
WHERE date_commande ~ '^\d{2}/\d{2}/\d{4}$';
-- Résultat : 497 dates ont un 1er nombre > 12, aucune n'a un 2e nombre > 12.
-- Interprétation : le 1er nombre est donc bien le JOUR -> format JJ/MM/AAAA confirmé
-- (et non MM/JJ à l'américaine). Il faudra convertir les deux formats avec TO_DATE.


-- TODO 5 : Quelles valeurs prennent les colonnes statut et canal ?
-- 💡 Deux GROUP BY réunis par UNION ALL
SELECT 'statut' AS colonne, statut AS valeur, COUNT(*) AS nb FROM raw.commandes GROUP BY statut
UNION ALL
SELECT 'canal',             canal,            COUNT(*)       FROM raw.commandes GROUP BY canal
ORDER BY colonne, valeur;
-- Résultat statut (8 écritures pour 3 statuts) :
--   Livrée    : Livrée 12 120, livree 373, LIVRÉE 372, Livree 345  -> 13 210 commandes
--   Annulée   : Annulée 687, annulee 57                             ->    744
--   Retournée : Retournée 245, retournee 27                         ->    272
-- Résultat canal (6 écritures pour 3 canaux) :
--   Commercial terrain : Commercial terrain 6 853, Terrain 539 -> 7 392
--   WhatsApp           : WhatsApp 4 021, whatsapp 300          -> 4 321
--   Site web           : Site web 2 325, site web 188          -> 2 513
-- Interprétation : si on filtrait sur statut = 'Livrée' tel quel, on perdrait
-- 1 090 commandes livrées (8 %) -> il faut harmoniser AVANT de filtrer
-- (LOWER(statut) LIKE 'livr%'). Idem pour le canal : 'Terrain' = 'Commercial terrain'.


-- TODO 6 : Y a-t-il des commandes dont le client n'existe pas (commandes « orphelines ») ?
-- 💡 LEFT JOIN raw.clients ... WHERE cl.client_id IS NULL
-- (DISTINCT dans la sous-requête : sinon les 14 clients en double dupliqueraient les commandes)
SELECT c.client_id, COUNT(*) AS nb_commandes
FROM raw.commandes c
LEFT JOIN (SELECT DISTINCT client_id FROM raw.clients) cl ON cl.client_id = c.client_id
WHERE cl.client_id IS NULL
GROUP BY c.client_id
ORDER BY c.client_id;
-- Résultat : 9 commandes orphelines, 1 chacune pour les clients C9000 à C9008,
-- qui n'existent pas dans le fichier clients.

-- Combien de lignes de commande portent ces commandes orphelines ?
SELECT COUNT(*) AS lignes_de_commandes_orphelines
FROM raw.lignes_commande l
WHERE l.commande_id IN (
    SELECT c.commande_id FROM raw.commandes c
    WHERE c.client_id NOT IN (SELECT client_id FROM raw.clients)
);
-- Résultat : 21 lignes de commande rattachées à ces 9 commandes orphelines.
-- Interprétation : on ne peut pas les attribuer à un pays ni à un client -> on les
-- exclut (jointure interne avec dim_client), sinon la clé étrangère client_id casserait.


-- TODO 7 : Combien de lignes de commande sont en double (même ligne_id) ?
-- 💡 COUNT(*) - COUNT(DISTINCT ligne_id)
SELECT COUNT(*)                            AS lignes_brutes,
       COUNT(DISTINCT ligne_id)            AS ligne_id_uniques,
       COUNT(*) - COUNT(DISTINCT ligne_id) AS lignes_en_double
FROM raw.lignes_commande;
-- Résultat : 35 517 lignes brutes · 35 367 ligne_id uniques · 150 lignes en double.

-- Les doublons sont-ils des copies exactes ?
SELECT COUNT(*) AS lignes_distinctes
FROM (SELECT DISTINCT * FROM raw.lignes_commande) t;
-- Résultat : 35 367 lignes distinctes = 35 367 ligne_id uniques.
-- Interprétation : les 150 doublons sont des copies exactes (export ERP en double).
-- Si on les gardait, on compterait deux fois leur CA -> DISTINCT ON (ligne_id).


-- TODO 8 : Combien de quantités nulles ou négatives ? aberrantes (>= 1000) ?
--          Combien de prix écrits avec une virgule ? de remises vides ?
-- 💡 quantite::INT, prix_unitaire LIKE '%,%'
SELECT
    COUNT(*) FILTER (WHERE quantite::INT <= 0)                      AS qte_nulle_ou_negative,
    COUNT(*) FILTER (WHERE quantite::INT >= 1000)                   AS qte_aberrante,
    MIN(quantite::INT)                                              AS qte_min,
    MAX(quantite::INT)                                              AS qte_max,
    COUNT(*) FILTER (WHERE prix_unitaire LIKE '%,%')                AS prix_avec_virgule,
    COUNT(*) FILTER (WHERE cout_unitaire LIKE '%,%')                AS cout_avec_virgule,
    COUNT(*) FILTER (WHERE COALESCE(TRIM(remise_pct), '') = '')     AS remise_vide,
    MAX(NULLIF(TRIM(remise_pct), '')::NUMERIC)                      AS remise_max
FROM raw.lignes_commande;
-- Résultat :
--   quantités nulles ou négatives : 180 (120 zéros + 60 négatives, minimum -42)
--   quantités aberrantes (>= 1000) : 6 (toutes à 9 999, une saisie « bidon »)
--   prix écrits avec une virgule   : 1 006 (ex. '23,67') ; les coûts n'ont pas ce problème (0)
--   remises vides                  : 1 422 ; remise maximale 0,22 (22 %) -> pas de remise > 100 %
-- Interprétation : une quantité <= 0 ou à 9 999 n'est pas une vraie vente -> on ne garde
-- que 1 à 999. '23,67'::NUMERIC planterait -> REPLACE(',', '.') avant de convertir.
-- Une remise vide n'est pas « inconnue » mais « pas de remise » -> 0 (règle validée).


-- ✍️ SYNTHÈSE : listez ici les règles de nettoyage que vous allez appliquer à l'étape 4.
--
-- dim_client
--   R1. Dédoublonner : 1 ligne par client_id (DISTINCT ON) -> 914 lignes => 900 clients.
--   R2. Villes : CASE sur LOWER(TRIM(ville)) -> 25 écritures => 6 villes
--       (Kinshasa, Brazzaville, Dakar, Yaoundé, Lomé, Libreville ; 'kin' et 'brazza' inclus).
--   R3. type_client vide -> 'Non renseigné' (21) ; email vide -> NULL (162).
--
-- commandes
--   R4. Dates : TO_DATE selon le format, 'YYYY-MM-DD' (13 385) ou 'DD/MM/YYYY' (841).
--   R5. Canal : 'Terrain' -> 'Commercial terrain' ; casse harmonisée -> 3 canaux.
--   R6. Statut : LOWER(statut) LIKE 'livr%' / 'annul%' / 'retourn%' -> 'Livrée', 'Annulée', 'Retournée'.
--   R7. Exclure les 9 commandes orphelines (C9000 à C9008) par jointure interne avec dim_client.
--
-- fact_ventes
--   R8.  Dédoublonner les lignes : DISTINCT ON (ligne_id) -> 150 copies retirées.
--   R9.  Prix : REPLACE(',', '.') puis NUMERIC(10,2) (1 006 prix concernés).
--   R10. Remise vide -> 0 (1 422 lignes).
--   R11. Garder uniquement les commandes livrées ET les quantités entre 1 et 999
--        (exclut 180 quantités <= 0 et 6 quantités à 9 999).
--   R12. Colonnes calculées arrondies à 2 décimales : ca_brut, montant_remise, ca_net,
--        cout_total, marge_brute.
--
-- Contrôle attendu au script 05 : 900 clients · 32 641 lignes · CA net 2025 = 1 750 572
-- · CA net 2026 = 2 166 163.
