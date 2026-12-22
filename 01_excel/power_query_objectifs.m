let
    // Étape 1 — Ouvrir le classeur source (adapter le chemin si le kit a été déplacé).
    Source = Excel.Workbook(
        File.Contents("C:\Users\Saadjo\Desktop\certification finale\KITS_CLAUDE_CODE\kit_1_excel\data\objectifs_2026.xlsx"),
        null,
        true
    ),

    // Étape 2 — Sélectionner la feuille des objectifs.
    FeuilleObjectifs = Source{[Item="Objectifs 2026", Kind="Sheet"]}[Data],

    // Étape 3 — Retirer le titre et la ligne vide située avant les en-têtes.
    SansTitre = Table.Skip(FeuilleObjectifs, 2),

    // Étape 4 — Promouvoir la ligne des noms de colonnes.
    EnTetes = Table.PromoteHeaders(SansTitre, [PromoteAllScalars=true]),

    // Étape 5 — Écarter la colonne Total calculée et la ligne TOTAL.
    SansTotalColonne = Table.RemoveColumns(EnTetes, {"Total"}, MissingField.Ignore),
    SansTotalLigne = Table.SelectRows(
        SansTotalColonne,
        each [Pays] <> null and Text.Upper(Text.Trim(Text.From([Pays]))) <> "TOTAL"
    ),

    // Étape 6 — Dépivoter les colonnes mensuelles en attribut et valeur.
    Depivote = Table.UnpivotOtherColumns(
        SansTotalLigne,
        {"Pays", "Ville"},
        "mois_texte",
        "objectif_ca"
    ),

    // Étape 7 — Associer chaque en-tête de mois à son numéro dans l'année.
    MoisNumero = [
        Janv=1,
        #"Févr"=2,
        Mars=3,
        Avr=4,
        Mai=5,
        Juin=6,
        Juil=7,
        #"Août"=8,
        Sept=9,
        Oct=10,
        Nov=11,
        #"Déc"=12
    ],
    MoisEnDate = Table.AddColumn(
        Depivote,
        "mois",
        each Date.FromText(
            "2026-" & Text.PadStart(Text.From(Record.Field(MoisNumero, [mois_texte])), 2, "0") & "-01",
            [Culture="fr-FR"]
        ),
        type date
    ),

    // Étape 8 — Fixer les types et garder les quatre colonnes du livrable.
    TypeObjectifFixe = Table.TransformColumnTypes(
        MoisEnDate,
        {{"Pays", type text}, {"Ville", type text}, {"objectif_ca", Int64.Type}, {"mois", type date}},
        "fr-FR"
    ),
    ColonnesRenommees = Table.RenameColumns(TypeObjectifFixe, {{"Pays", "pays"}, {"Ville", "ville"}}),
    ColonnesReordonnees = Table.ReorderColumns(ColonnesRenommees, {"pays", "ville", "mois", "objectif_ca"}),
    LignesTriees = Table.Sort(ColonnesReordonnees, {{"pays", Order.Ascending}, {"ville", Order.Ascending}, {"mois", Order.Ascending}}),

    // Étape 9 — Repérer les champs vides avant le contrôle final.
    LignesAvecValeurVide = Table.SelectRows(
        LignesTriees,
        each [pays] = null or [pays] = "" or [ville] = null or [ville] = ""
            or [mois] = null or [objectif_ca] = null
    ),

    // Étape 10 — Vérifier les 72 lignes attendues et l'absence de valeur vide.
    Controle = if Table.RowCount(LignesTriees) <> 72 then error "Les objectifs doivent contenir 72 lignes."
        else if Table.RowCount(LignesAvecValeurVide) <> 0 then error "Une valeur vide subsiste dans les objectifs."
        else LignesTriees
in
    Controle
