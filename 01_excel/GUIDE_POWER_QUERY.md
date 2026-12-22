# Guide Power Query — SokoPlus Distribution

Ce guide décrit comment refaire les requêtes à partir des fichiers bruts. Les fichiers sources restent inchangés. Le code M complet est dans [power_query_produits.m](./power_query_produits.m) et [power_query_objectifs.m](./power_query_objectifs.m). Les chemins inscrits dans la première étape de chaque requête correspondent à ce kit ; si vous le déplacez, remplacez le chemin de `File.Contents`.

## A. Catalogue produits

1. Ouvrez un nouveau classeur Excel.
2. Cliquez **Données > Obtenir des données > À partir d'un classeur…** (dans certaines versions : **À partir d'un fichier > À partir d'un classeur**).
3. Sélectionnez `data\produits_brut.xlsx`, puis dans le Navigateur choisissez la feuille **Catalogue** et cliquez **Transformer les données**.
4. Dans l'Éditeur Power Query, cliquez **Accueil > Éditeur avancé**.
5. Remplacez le contenu par celui de `power_query_produits.m`, puis cliquez **Terminé**.
6. Vérifiez que l'aperçu affiche les colonnes `produit_id`, `nom_produit`, `categorie`, `prix_achat`, `prix_vente`, `fournisseur`.
7. Cliquez **Accueil > Fermer et charger > Fermer et charger dans…**, choisissez **Tableau** et **Nouvelle feuille de calcul**.
8. Renommez la feuille chargée **Catalogue** si nécessaire. Pour l'export, sélectionnez cette feuille puis suivez la section **Exporter les CSV** ci-dessous.

La requête retire les trois lignes précédant l'en-tête, nettoie les espaces, normalise les catégories, complète les catégories manquantes de P143 et P148, élimine le doublon P106 et convertit les prix au format numérique français.

## B. Objectifs 2026

1. Dans le même classeur, cliquez **Données > Obtenir des données > À partir d'un classeur…** (dans certaines versions : **À partir d'un fichier > À partir d'un classeur**).
2. Sélectionnez `data\objectifs_2026.xlsx`, choisissez **Objectifs 2026** dans le Navigateur et cliquez **Transformer les données**.
3. Dans l'Éditeur Power Query, cliquez **Accueil > Éditeur avancé**.
4. Remplacez le contenu par celui de `power_query_objectifs.m`, puis cliquez **Terminé**.
5. Vérifiez les quatre colonnes `pays`, `ville`, `mois`, `objectif_ca` et les 72 lignes.
6. Cliquez **Accueil > Fermer et charger > Fermer et charger dans…**, choisissez **Tableau** et **Nouvelle feuille de calcul**.
7. Renommez la feuille **Objectifs**, si nécessaire.
8. Enregistrez le classeur de travail au format **Classeur Excel (.xlsx)** dans `livrables\SokoPlus_Excel.xlsx` avant de créer les CSV.

La requête écarte le titre, la ligne `TOTAL` et la colonne `Total`, dépivote les mois et convertit chaque mois en date du premier jour de 2026.

## C. Exporter les deux CSV UTF-8 séparés par des virgules

Excel enregistre le CSV de la feuille active uniquement. Enregistrez donc chaque table séparément, sans remplacer le classeur Excel :

1. Activez la feuille **Catalogue**.
2. Cliquez **Fichier > Enregistrer sous > Parcourir**.
3. Dans **Type**, choisissez **CSV UTF-8 (délimité par des virgules) (*.csv)**.
4. Enregistrez sous `livrables\produits_clean.csv`. Si Excel prévient que seul le classeur actif sera enregistré, confirmez l'enregistrement CSV.
5. Fermez le fichier CSV sans enregistrer d'autres modifications, puis rouvrez le classeur Excel contenant les deux requêtes.
6. Activez la feuille **Objectifs** et répétez ces étapes en enregistrant sous `livrables\objectifs_2026_long.csv`.

Vérifiez que le séparateur est la virgule, que `mois` est au format `AAAA-MM-JJ` et que les accents sont préservés. Le script [nettoyage_excel.py](./nettoyage_excel.py) produit également les deux CSV directement, en UTF-8 sans BOM, avec une virgule comme séparateur.

## A4. Tableau croisé dynamique du taux de marge moyen

La formule utilisée est `(prix_vente - prix_achat) / prix_vente`.

1. Sur la feuille **Catalogue**, sélectionnez une cellule du tableau chargé.
2. Cliquez **Insertion > Tableau croisé dynamique > À partir d'un tableau ou d'une plage**.
3. Choisissez **Nouvelle feuille de calcul** et validez.
4. Dans la liste des champs, faites glisser `categorie` dans **Lignes** et `taux_marge_catalogue` dans **Valeurs**.
5. Dans **Paramètres des champs de valeurs**, sélectionnez **Moyenne** (et non Somme).
6. Formatez les valeurs en pourcentage avec deux décimales, puis renommez la feuille **Analyse**.
7. Renommez la feuille du TCD **Analyse** (ou **Analyse_TCD** si une feuille Analyse existe déjà). La catégorie ayant la plus faible moyenne est celle à noter pour les analyses ultérieures.

Le classeur fourni contient aussi une feuille **Analyse** avec les moyennes déjà calculées. Le tableau croisé dynamique créé dans Excel reste la méthode à utiliser pour démontrer la tâche A4.
