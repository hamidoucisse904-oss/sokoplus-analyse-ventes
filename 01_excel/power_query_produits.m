let
    // Étape 1 — Ouvrir le classeur source (adapter le chemin si le kit a été déplacé).
    Source = Excel.Workbook(
        File.Contents("C:\Users\Saadjo\Desktop\certification finale\KITS_CLAUDE_CODE\kit_1_excel\data\produits_brut.xlsx"),
        null,
        true
    ),

    // Étape 2 — Sélectionner la feuille Catalogue.
    FeuilleCatalogue = Source{[Item="Catalogue", Kind="Sheet"]}[Data],

    // Étape 3 — Retirer le titre, la date de mise à jour et la ligne vide.
    SansTitre = Table.Skip(FeuilleCatalogue, 3),

    // Étape 4 — Utiliser la première ligne restante comme en-têtes.
    EnTetes = Table.PromoteHeaders(SansTitre, [PromoteAllScalars=true]),

    // Étape 5 — Nettoyer les espaces et caractères superflus des champs texte.
    TexteNettoye = Table.TransformColumns(
        EnTetes,
        {
            {"Code produit", each if _ = null then null else Text.Trim(Text.Clean(Text.From(_))), type text},
            {"Désignation", each if _ = null then null else Text.Trim(Text.Clean(Text.From(_))), type text},
            {"Catégorie", each if _ = null then null else Text.Trim(Text.Clean(Text.From(_))), type text},
            {"Fournisseur", each if _ = null then null else Text.Trim(Text.Clean(Text.From(_))), type text}
        }
    ),

    // Étape 6 — Ramener les variantes de casse à l'une des cinq catégories officielles.
    CategoriesNormalisees = Table.TransformColumns(
        TexteNettoye,
        {
            {
                "Catégorie",
                each
                    if _ = null or _ = "" then null
                    else
                        let Cle = Text.Lower(Text.Trim(_), "fr-FR")
                        in
                            if Cle = "alimentaire" then "Alimentaire"
                            else if Cle = "boissons" then "Boissons"
                            else if Cle = "hygiène & entretien" then "Hygiène & Entretien"
                            else if Cle = "petit électroménager" then "Petit électroménager"
                            else if Cle = "électronique" then "Électronique"
                            else error "Catégorie inconnue : " & _,
                type text
            }
        }
    ),

    // Étape 7 — Attribuer Électronique aux deux produits dont la catégorie est vide.
    CategoriesCompletes = Table.AddColumn(
        CategoriesNormalisees,
        "Catégorie corrigée",
        each
            if [Catégorie] = null then
                if List.Contains({"P143", "P148"}, [Code produit]) then "Électronique"
                else error "Catégorie manquante non prévue pour " & [Code produit]
            else [Catégorie],
        type text
    ),
    AncienneCategorieRetiree = Table.RemoveColumns(CategoriesCompletes, {"Catégorie"}),
    CategorieRenommee = Table.RenameColumns(AncienneCategorieRetiree, {{"Catégorie corrigée", "Catégorie"}}),

    // Étape 8 — Retirer le doublon en s'appuyant sur l'identifiant produit.
    DoublonsRetires = Table.Distinct(Table.Buffer(CategorieRenommee), {"Code produit"}),

    // Étape 9 — Convertir les prix en nombres décimaux avec la culture française.
    PrixConvertis = Table.TransformColumns(
        DoublonsRetires,
        {
            {
                "Prix d'achat",
                each if _ = null then error "Prix d'achat manquant"
                     else Number.FromText(Text.Trim(Text.Replace(Text.From(_), "$", "")), "fr-FR"),
                type number
            },
            {
                "Prix de vente",
                each if _ = null then error "Prix de vente manquant"
                     else Number.FromText(Text.Trim(Text.Replace(Text.From(_), "$", "")), "fr-FR"),
                type number
            }
        }
    ),

    // Étape 10 — Renommer les champs selon le schéma attendu par la base SQL.
    ColonnesRenommees = Table.RenameColumns(
        PrixConvertis,
        {
            {"Code produit", "produit_id"},
            {"Désignation", "nom_produit"},
            {"Catégorie", "categorie"},
            {"Prix d'achat", "prix_achat"},
            {"Prix de vente", "prix_vente"},
            {"Fournisseur", "fournisseur"}
        }
    ),

    // Étape 11 — Placer les colonnes dans l'ordre demandé.
    ColonnesReordonnees = Table.ReorderColumns(
        ColonnesRenommees,
        {"produit_id", "nom_produit", "categorie", "prix_achat", "prix_vente", "fournisseur"}
    ),

    // Étape 12 — Repérer les champs vides avant de retourner la table.
    LignesAvecValeurVide = Table.SelectRows(
        ColonnesReordonnees,
        each
            [produit_id] = null or [produit_id] = ""
            or [nom_produit] = null or [nom_produit] = ""
            or [categorie] = null or [categorie] = ""
            or [prix_achat] = null or [prix_vente] = null
            or [fournisseur] = null or [fournisseur] = ""
    ),

    // Étape 13 — Vérifier le nombre de produits, les catégories et les valeurs vides.
    Controle = if Table.RowCount(ColonnesReordonnees) <> 48 then error "Le catalogue doit contenir 48 produits."
        else if List.Count(List.Distinct(ColonnesReordonnees[categorie])) <> 5 then error "Le catalogue doit contenir exactement 5 catégories."
        else if Table.RowCount(LignesAvecValeurVide) <> 0 then error "Une valeur vide subsiste dans le catalogue."
        else ColonnesReordonnees
in
    Controle
