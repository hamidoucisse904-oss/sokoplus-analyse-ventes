<p align="right"><img src="assets/logo_sokoplus.png" alt="SokoPlus Distribution" width="220"></p>

# SokoPlus Distribution — Pourquoi la marge baisse quand les ventes montent ?

**Projet de data analyst de bout en bout : Excel / Power Query · SQL (PostgreSQL) · Python · Power BI · Streamlit · GitHub**

> Projet final du bootcamp **« Data Analyst Boosté par l'IA » (DataLendo)**. Entreprise et données **fictives**, créées pour la formation.

🔗 **[Application interactive Streamlit](https://sokoplus-hamidou.streamlit.app)** · 📄 **[Synthèse pour le CODIR (PDF)](05_rapport/synthese.pdf)** · 📊 **[Tableau de bord Power BI](04_powerbi/)**

![Tableau de bord Power BI — vue d'ensemble](images/dashboard_1_vue_ensemble.png)

<details>
<summary>📊 Voir les 3 autres pages du tableau de bord</summary>

![Diagnostic de la marge](images/dashboard_2_diagnostic_marge.png)

![Clients](images/dashboard_3_clients.png)

![Recommandations 2027](images/dashboard_4_recommandations.png)

</details>

## Le contexte
SokoPlus Distribution approvisionne des commerçants (boutiques, supermarchés, grossistes, hôtels-restaurants) dans **6 capitales d'Afrique** : Kinshasa, Brazzaville, Dakar, Yaoundé, Lomé et Libreville. En 2026, le chiffre d'affaires progresse fortement, mais la rentabilité baisse. La Directrice commerciale demande : **où perd-on de la marge, pourquoi, et que faire en 2027 ?** Elle veut aussi savoir si les objectifs sont atteints, quels clients protéger, et disposer d'un tableau de bord mensuel.

## Les résultats en 30 secondes

| Constat | Chiffre |
|---|---|
| Croissance du CA net 2026 | **+23,7 %** (1,75 M$ → 2,17 M$) |
| Évolution du taux de marge | **20,8 % → 19,6 % (−1,3 point)** |
| Marge perdue — cause n°1 : remises excessives (terrain, Sénégal et Cameroun, depuis avril 2026) | **≈ 34 000 $** |
| Marge perdue — cause n°2 : coûts alimentaires non répercutés (depuis juillet 2026) | **≈ 27 000 $** |
| Pays ayant atteint leur objectif 2026 | **2 sur 6** (Sénégal 112 %, Togo 106 %) |
| Clients qui font 80 % du CA 2026 | **202 sur 847** (24 %) |
| Clients « à risque » (segmentation RFM) | **261**, soit 438 k$ de CA sur 2 ans |

**Recommandations 2027 :**
1. Plafonner les remises terrain à 6 % (validation au-delà), en priorité au Sénégal et au Cameroun.
2. Répercuter la hausse des coûts alimentaires : révision trimestrielle des prix, renégociation fournisseurs.
3. Rappeler en priorité les 10 grossistes « à risque » (≈ 140 k$ de CA).
4. Fixer des objectifs 2027 en CA **et** en marge.

➡️ [Synthèse complète](05_rapport/synthese.md)

## La démarche

```mermaid
flowchart LR
    A[ERP<br/>3 CSV bruts] --> C[(PostgreSQL<br/>raw → clean → analytics)]
    B[2 fichiers Excel] -->|Power Query| C
    C --> D[Python<br/>pandas · Plotly · RFM]
    D -->|segments clients| E
    C --> E[Power BI<br/>4 pages]
    D --> S[Streamlit<br/>application web]
    E --> F[Synthèse et<br/>recommandations 2027]
```

| Étape | Outil | Ce que j'ai fait |
|---|---|---|
| 1 | **Excel / Power Query** | Nettoyé le catalogue (7 défauts : titres, espaces, catégories mal écrites, doublon, prix en texte…) et dépivoté les objectifs (12 colonnes → 72 lignes), de façon reproductible. Indice : l'Alimentaire a la marge catalogue la plus faible (17 %). → [01_excel](01_excel/) |
| 2 | **SQL (PostgreSQL)** | Mesuré 11 problèmes de qualité (14 clients en double, 25 écritures de villes, 2 formats de date, 150 lignes en double, commandes orphelines…), construit un modèle en étoile `raw → clean → analytics`, prouvé les chiffres de contrôle et répondu à 9 questions métier. → [02_sql](02_sql/) |
| 3 | **Python** | Retrouvé les totaux SQL, visualisé les deux pistes, **chiffré chaque cause en dollars**, mesuré l'atteinte des objectifs et segmenté les 882 clients acheteurs (RFM). → [03_python](03_python/) |
| 4 | **Power BI** | Tableau de bord mensuel de 4 pages (vue d'ensemble, diagnostic de la marge, clients, recommandations 2027), modèle en étoile avec table de dates et table Pays, 19 mesures DAX. → [04_powerbi](04_powerbi/) |
| 5 | **Streamlit** | Application web interactive (filtres pays, canal, année) qui présente l'analyse. → [streamlit_app](streamlit_app/) |
| 6 | **Synthèse** | Une page pour le CODIR : constat, causes chiffrées, 4 recommandations, limites. → [05_rapport](05_rapport/) |

**Chiffres de contrôle, identiques dans les 4 outils :** 48 produits · 72 lignes d'objectifs · 900 clients · 32 641 lignes de ventes · CA net 2025 = 1 750 572 $ · CA net 2026 = 2 166 163 $.

## Aperçu

**Le CA monte, mais le taux de marge décroche à partir de juillet 2026**
![CA et taux de marge mensuels](images/01_ca_et_taux_de_marge_mensuels.png)

**Les remises du canal terrain explosent au Sénégal et au Cameroun**
![Taux de remise par pays et canal](images/02_heatmap_taux_de_remise.png)

**La marge de l'Alimentaire s'effondre au 2ᵉ semestre 2026**
![Taux de marge par catégorie](images/03_taux_de_marge_par_categorie.png)

## Structure du dépôt

```
00_brief/        La demande de la Direction et les 5 questions
01_excel/        Classeur Power Query, code M, guide, mini-analyse
02_sql/          Scripts 01 à 08 (PostgreSQL) et bilan
03_python/       Notebook d'analyse (pandas, Plotly, RFM) et bilan
04_powerbi/      Projet Power BI (.pbip), mesures DAX, guide
05_rapport/      Synthèse pour le CODIR (Markdown et PDF)
streamlit_app/   Application web interactive
data/raw/        Exports bruts de l'ERP (jamais modifiés)
data/processed/  Données nettoyées
images/          Graphiques et captures
```

## Reproduire le projet
Prérequis : PostgreSQL 15+, Python 3.10+, Excel 2016+ (Power Query), Power BI Desktop, Git.

```bash
python -m venv .venv
.venv\Scripts\activate            # macOS / Linux : source .venv/bin/activate
pip install -r requirements.txt

psql -U postgres -c "CREATE DATABASE sokoplus;"
# puis, depuis la racine du projet, les scripts dans l'ordre :
psql -U postgres -d sokoplus -f 02_sql/01_creer_schemas.sql
#   … jusqu'à 02_sql/08_exporter_csv_optionnel.sql

# application Streamlit
streamlit run streamlit_app/app.py
```
Le mot de passe PostgreSQL se met dans un fichier `.env` (modèle : `.env.example`), jamais publié.

## Compétences démontrées
- **Cadrage** : reformuler une demande métier en questions mesurables.
- **Qualité des données** : mesurer avant de corriger, documenter ce que le nettoyage retire, chiffres de contrôle.
- **Excel / Power Query** : nettoyage reproductible, dépivotage, tableau croisé dynamique.
- **SQL** : modèle en étoile, CTE, fonctions de fenêtre, vues, contrôles qualité.
- **Python** : pandas, Plotly, chiffrage d'un impact financier, segmentation RFM, application Streamlit.
- **Power BI** : modélisation, DAX (CALCULATE, SAMEPERIODLASTYEAR, DIVIDE), storytelling en 4 pages.
- **Communication** : synthèse d'une page pour une direction, recommandations chiffrées.
- **IA comme copilote** : Claude Code utilisé à chaque étape, chaque résultat vérifié par un chiffre de contrôle.

## Auteur
**Hamidou Cissé** — Data Analyst · [Portfolio](https://hamidoucisse904-oss.github.io) · [GitHub](https://github.com/hamidoucisse904-oss) · [LinkedIn](https://www.linkedin.com/in/hamidou-cisse-0a5619334/)
