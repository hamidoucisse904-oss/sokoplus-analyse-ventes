-- =============================================================================
-- SokoPlus Distribution — Étape SQL 4 : nettoyer et construire le modèle en étoile   [À COMPLÉTER]
-- -----------------------------------------------------------------------------
--            dim_client           dim_produit
--                  \                 /
--                    fact_ventes  (1 ligne = 1 produit vendu dans une commande livrée)
--                         |
--                  objectifs (par pays et par mois, venant d'Excel)
-- =============================================================================

-- ------------------------------------------------------------- dim_client
DROP TABLE IF EXISTS clean.dim_client CASCADE;
CREATE TABLE clean.dim_client AS
WITH dedoublonne AS (
    -- TODO 1 : ne garder qu'UNE ligne par client_id
    -- ⚠️ Tant que ce TODO n'est pas fait, la clé primaire plus bas refuse les doublons : c'est voulu !
    -- 💡 SELECT DISTINCT ON (client_id) * FROM raw.clients ORDER BY client_id
    -- (règle R1 : les 14 doublons sont des copies exactes, garder la 1re suffit -> 900 clients)
    SELECT DISTINCT ON (client_id) *
    FROM raw.clients
    ORDER BY client_id
)
SELECT
    client_id,
    TRIM(nom_client)                                         AS nom_client,
    COALESCE(NULLIF(TRIM(type_client), ''), 'Non renseigné') AS type_client,
    -- TODO 2 : remettre les 6 villes au propre (Kinshasa, Brazzaville, Dakar, Yaoundé, Lomé, Libreville)
    -- 💡 CASE LOWER(TRIM(ville)) WHEN 'kin' THEN 'Kinshasa' ... END
    -- (règle R2 : 25 écritures -> 6 villes ; LOWER + TRIM règle la casse et les espaces,
    --  le CASE règle les accents manquants et les abréviations)
    CASE LOWER(TRIM(ville))
        WHEN 'kinshasa'    THEN 'Kinshasa'
        WHEN 'kin'         THEN 'Kinshasa'
        WHEN 'brazzaville' THEN 'Brazzaville'
        WHEN 'brazza'      THEN 'Brazzaville'
        WHEN 'dakar'       THEN 'Dakar'
        WHEN 'yaoundé'     THEN 'Yaoundé'
        WHEN 'yaounde'     THEN 'Yaoundé'
        WHEN 'lomé'        THEN 'Lomé'
        WHEN 'lome'        THEN 'Lomé'
        WHEN 'libreville'  THEN 'Libreville'
        ELSE TRIM(ville)   -- une variante imprévue resterait visible au contrôle du script 05
    END                                                      AS ville,
    TRIM(pays)                                               AS pays,
    NULLIF(TRIM(email), '')                                  AS email,
    date_inscription::DATE                                   AS date_inscription
FROM dedoublonne;

ALTER TABLE clean.dim_client ADD PRIMARY KEY (client_id);

-- ------------------------------------------------------------ dim_produit (fourni)
-- Le catalogue a déjà été nettoyé dans Excel : on le type.
-- REPLACE(',', '.') : un CSV enregistré par un Excel français écrit "12,5"
DROP TABLE IF EXISTS clean.dim_produit CASCADE;
CREATE TABLE clean.dim_produit AS
SELECT
    TRIM(produit_id)                             AS produit_id,
    TRIM(nom_produit)                            AS nom_produit,
    TRIM(categorie)                              AS categorie,
    REPLACE(prix_achat, ',', '.')::NUMERIC(10,2) AS prix_achat_catalogue,
    REPLACE(prix_vente, ',', '.')::NUMERIC(10,2) AS prix_vente_catalogue,
    TRIM(fournisseur)                            AS fournisseur
FROM raw.produits_excel;

ALTER TABLE clean.dim_produit ADD PRIMARY KEY (produit_id);

-- -------------------------------------------------------------- commandes
DROP TABLE IF EXISTS clean.commandes CASCADE;
CREATE TABLE clean.commandes AS
SELECT
    c.commande_id,
    -- TODO 3 : convertir les DEUX formats de date en DATE
    -- 💡 CASE WHEN ... ~ '^\d{4}-\d{2}-\d{2}$' THEN TO_DATE(..., 'YYYY-MM-DD') WHEN ... END
    -- (règle R4 : 13 385 dates AAAA-MM-JJ + 841 dates JJ/MM/AAAA)
    CASE
        WHEN c.date_commande ~ '^\d{4}-\d{2}-\d{2}$' THEN TO_DATE(c.date_commande, 'YYYY-MM-DD')
        WHEN c.date_commande ~ '^\d{2}/\d{2}/\d{4}$' THEN TO_DATE(c.date_commande, 'DD/MM/YYYY')
    END AS date_commande,      -- un format inconnu donnerait NULL -> repéré par le contrôle 3 du script 05
    c.client_id,
    -- TODO 4 : harmoniser le canal -> 'Commercial terrain', 'WhatsApp', 'Site web'
    -- (règle R5 : 'Terrain' = 'Commercial terrain' ; la casse est ignorée grâce à LOWER)
    CASE LOWER(TRIM(c.canal))
        WHEN 'commercial terrain' THEN 'Commercial terrain'
        WHEN 'terrain'            THEN 'Commercial terrain'
        WHEN 'whatsapp'           THEN 'WhatsApp'
        WHEN 'site web'           THEN 'Site web'
        ELSE TRIM(c.canal)
    END AS canal,
    -- TODO 5 : harmoniser le statut -> 'Livrée', 'Annulée', 'Retournée'
    -- 💡 LOWER(statut) LIKE 'livr%'
    -- (règle R6 : 'livr%' attrape Livrée, LIVRÉE, Livree, livree, avec ou sans accent)
    CASE
        WHEN LOWER(TRIM(c.statut)) LIKE 'livr%'    THEN 'Livrée'
        WHEN LOWER(TRIM(c.statut)) LIKE 'annul%'   THEN 'Annulée'
        WHEN LOWER(TRIM(c.statut)) LIKE 'retourn%' THEN 'Retournée'
        ELSE TRIM(c.statut)
    END AS statut
FROM raw.commandes c
-- TODO 6 : exclure les commandes orphelines (client inexistant)
-- 💡 une jointure interne avec clean.dim_client suffit
-- (règle R7 : la jointure interne élimine les 9 commandes des clients C9000 à C9008)
JOIN clean.dim_client dc ON dc.client_id = c.client_id
;

ALTER TABLE clean.commandes ADD PRIMARY KEY (commande_id);

-- ------------------------------------------------------------ fact_ventes
DROP TABLE IF EXISTS clean.fact_ventes CASCADE;
CREATE TABLE clean.fact_ventes AS
WITH lignes AS (
    SELECT DISTINCT ON (ligne_id)                         -- supprime les doublons
        ligne_id::INT                                     AS ligne_id,
        commande_id,
        produit_id,
        quantite::INT                                     AS quantite,
        -- TODO 7 : certains prix sont écrits "12,50" -> les convertir en NUMERIC(10,2)
        -- (règle R9 : 1 006 prix concernés ; sans REPLACE, '23,67'::NUMERIC plante)
        REPLACE(TRIM(prix_unitaire), ',', '.')::NUMERIC(10,2) AS prix_unitaire,
        cout_unitaire::NUMERIC(10,2)                      AS cout_unitaire,
        -- TODO 8 : une remise vide vaut 0
        -- (règle R10 : 1 422 remises vides ; NULLIF transforme '' en NULL, COALESCE le remplace par 0)
        COALESCE(NULLIF(TRIM(remise_pct), ''), '0')::NUMERIC(5,4) AS remise_pct
    FROM raw.lignes_commande
    ORDER BY ligne_id
)
SELECT
    l.ligne_id,
    l.commande_id,
    c.date_commande,
    c.client_id,
    l.produit_id,
    c.canal,
    l.quantite,
    l.prix_unitaire,
    l.cout_unitaire,
    l.remise_pct,
    -- TODO 9 : ajouter les colonnes calculées (voir les définitions du brief), arrondies à 2 décimales :
    --   ca_brut, montant_remise, ca_net, cout_total, marge_brute
    -- (règle R12, définitions validées avec la Direction)
    ROUND(l.quantite * l.prix_unitaire, 2)                                 AS ca_brut,
    ROUND(l.quantite * l.prix_unitaire * l.remise_pct, 2)                  AS montant_remise,
    ROUND(l.quantite * l.prix_unitaire * (1 - l.remise_pct), 2)            AS ca_net,
    ROUND(l.quantite * l.cout_unitaire, 2)                                 AS cout_total,
    ROUND(l.quantite * l.prix_unitaire * (1 - l.remise_pct)
          - l.quantite * l.cout_unitaire, 2)                               AS marge_brute
FROM lignes l
JOIN clean.commandes   c ON c.commande_id = l.commande_id   -- élimine aussi les 21 lignes des commandes orphelines
JOIN clean.dim_produit p ON p.produit_id  = l.produit_id
-- TODO 10 : garder uniquement les commandes livrées et les quantités entre 1 et 999
-- (règle R11 : exclut annulées / retournées, 180 quantités <= 0 et 6 quantités à 9 999)
WHERE c.statut = 'Livrée'
  AND l.quantite BETWEEN 1 AND 999
;

ALTER TABLE clean.fact_ventes ADD PRIMARY KEY (ligne_id);
ALTER TABLE clean.fact_ventes ADD FOREIGN KEY (client_id)  REFERENCES clean.dim_client(client_id);
ALTER TABLE clean.fact_ventes ADD FOREIGN KEY (produit_id) REFERENCES clean.dim_produit(produit_id);
CREATE INDEX idx_fact_date ON clean.fact_ventes (date_commande);

-- -------------------------------------------------------------- objectifs (fourni)
DROP TABLE IF EXISTS clean.objectifs CASCADE;
CREATE TABLE clean.objectifs AS
SELECT
    TRIM(pays)  AS pays,
    TRIM(ville) AS ville,
    CASE                                    -- Excel peut exporter 2026-01-01 ou 01/01/2026
        WHEN mois ~ '^\d{4}-\d{2}-\d{2}' THEN TO_DATE(LEFT(mois, 10), 'YYYY-MM-DD')
        ELSE TO_DATE(LEFT(mois, 10), 'DD/MM/YYYY')
    END AS mois,
    REPLACE(REPLACE(objectif_ca, ' ', ''), ',', '.')::NUMERIC(12,2) AS objectif_ca
FROM raw.objectifs_excel;
