# =============================================================================
# SokoPlus — Charger la base dans Supabase (PostgreSQL en ligne)
# A lancer depuis la RACINE du projet, dans le terminal de VS Code :
#     .\02_sql\charger_supabase.ps1
# Le mot de passe est demande de facon invisible : il n'est ni affiche,
# ni enregistre dans un fichier, ni envoye sur GitHub.
# =============================================================================
$ErrorActionPreference = "Continue"

Write-Host ""
Write-Host "Colle la chaine de connexion Supabase (bouton Connect > Session pooler)." -ForegroundColor Cyan
Write-Host "Exemple : postgresql://postgres.abcdefgh:[YOUR-PASSWORD]@aws-0-eu-west-3.pooler.supabase.com:5432/postgres"
$url = (Read-Host "Chaine de connexion").Trim()
# On retire le [YOUR-PASSWORD] ou [YOUR-DATABASE-PASSWORD] eventuel : le mot de passe passe par PGPASSWORD
$url = $url -replace ':\[[^\]]*\]@', '@'
if ($url -notmatch '^postgres(ql)?://') { Write-Host "Chaine invalide : elle doit commencer par postgresql://" -ForegroundColor Red; exit 1 }

$sec = Read-Host "Mot de passe de la base Supabase (rien ne s'affiche, c'est normal)" -AsSecureString
$env:PGPASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
$env:PGSSLMODE = "require"
$env:PGCLIENTENCODING = "UTF8"

Write-Host "`nTest de connexion..." -ForegroundColor Cyan
psql $url -v ON_ERROR_STOP=1 -t -c "SELECT 'connexion OK';"
if ($LASTEXITCODE -ne 0) { Write-Host "Connexion impossible : verifie la chaine et le mot de passe." -ForegroundColor Red; $env:PGPASSWORD = $null; exit 1 }

$scripts = "01_creer_schemas.sql", "02_charger_donnees.sql", "04_nettoyer_et_modeliser.sql", "05_controles_qualite.sql", "07_vues_powerbi.sql"
foreach ($s in $scripts) {
    Write-Host "`n=== $s ===" -ForegroundColor Cyan
    psql $url -v ON_ERROR_STOP=1 -q -f "02_sql\$s" | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Host "Erreur dans $s : montre ce message a Claude." -ForegroundColor Red; $env:PGPASSWORD = $null; exit 1 }
    Write-Host "OK" -ForegroundColor Green
}

Write-Host "`n=== Segments RFM (resultat Python) ===" -ForegroundColor Cyan
psql $url -v ON_ERROR_STOP=1 -q -c "TRUNCATE analytics.segments_clients;"
psql $url -v ON_ERROR_STOP=1 -q -c "\copy analytics.segments_clients FROM 'data/processed/segments_clients.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')"
if ($LASTEXITCODE -ne 0) { Write-Host "Erreur au chargement des segments." -ForegroundColor Red; $env:PGPASSWORD = $null; exit 1 }

Write-Host "`n=== Chiffres de controle (attendus : 900 / 32641 / 1750572 / 2166163 / 882) ===" -ForegroundColor Cyan
psql $url -c "SELECT (SELECT COUNT(*) FROM clean.dim_client) AS clients, (SELECT COUNT(*) FROM clean.fact_ventes) AS lignes_ventes, (SELECT ROUND(SUM(ca_net)) FROM clean.fact_ventes WHERE EXTRACT(YEAR FROM date_commande) = 2025) AS ca_net_2025, (SELECT ROUND(SUM(ca_net)) FROM clean.fact_ventes WHERE EXTRACT(YEAR FROM date_commande) = 2026) AS ca_net_2026, (SELECT COUNT(*) FROM analytics.segments_clients) AS segments;"

$env:PGPASSWORD = $null
Write-Host "Termine : la base SokoPlus est dans Supabase." -ForegroundColor Green
