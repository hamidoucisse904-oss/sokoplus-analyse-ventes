-- =============================================================================
-- SokoPlus Distribution — Étape SQL 7 : vues pour Power BI et Python   [À COMPLÉTER]
-- Power BI et Python se connectent UNIQUEMENT au schéma analytics : si demain on
-- change le nettoyage, le rapport ne casse pas.
-- =============================================================================

-- EXEMPLE (fourni)
CREATE OR REPLACE VIEW analytics.v_objectifs AS
SELECT pays, ville, mois, objectif_ca
FROM clean.objectifs;

-- TODO 1 : analytics.v_ventes — toutes les colonnes de clean.fact_ventes
-- (colonnes listées explicitement plutôt que SELECT * : le « contrat » avec Power BI est visible et stable)
CREATE OR REPLACE VIEW analytics.v_ventes AS
SELECT
    ligne_id, commande_id, date_commande, client_id, produit_id, canal,
    quantite, prix_unitaire, cout_unitaire, remise_pct,
    ca_brut, montant_remise, ca_net, cout_total, marge_brute
FROM clean.fact_ventes;


-- TODO 2 : analytics.v_clients — client_id, nom_client, type_client, ville, pays, date_inscription
-- 💡 on n'expose PAS l'email : une donnée personnelle inutile au rapport
CREATE OR REPLACE VIEW analytics.v_clients AS
SELECT client_id, nom_client, type_client, ville, pays, date_inscription
FROM clean.dim_client;


-- TODO 3 : analytics.v_produits — produit_id, nom_produit, categorie, fournisseur, prix catalogue
CREATE OR REPLACE VIEW analytics.v_produits AS
SELECT produit_id, nom_produit, categorie, fournisseur,
       prix_achat_catalogue, prix_vente_catalogue
FROM clean.dim_produit;


-- Table remplie par le notebook Python (segmentation RFM) — fournie
CREATE TABLE IF NOT EXISTS analytics.segments_clients (
    client_id   TEXT PRIMARY KEY,
    recence_j   INT,
    frequence   INT,
    montant     NUMERIC(12,2),
    score_rfm   TEXT,
    segment     TEXT
);
