"""SokoPlus Distribution — tableau de bord de l'analyse de la marge (projet de portfolio).

Entreprise et données fictives. Lancer depuis la racine du kit :
    streamlit run streamlit_app/app.py
Les fichiers sont lus avec des chemins relatifs à CE fichier : l'application fonctionne
aussi bien en local que sur Streamlit Community Cloud.
"""
from pathlib import Path

import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import streamlit as st

# --------------------------------------------------------------------------- chemins et style
ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data" / "processed"
ASSETS = ROOT / "assets"

COULEURS = ["#1B4DFF", "#FF7A45", "#0B0D12", "#00C48C", "#F2B705", "#8D99AE"]
BLEU, ORANGE, NOIR, VERT, JAUNE, GRIS = COULEURS
ORDRE_SEGMENTS = ["Champions", "Fidèles", "À potentiel", "À risque", "Perdus"]
COULEURS_SEGMENTS = dict(zip(ORDRE_SEGMENTS, [BLEU, VERT, JAUNE, ORANGE, GRIS]))

st.set_page_config(page_title="SokoPlus · Analyse de la marge", page_icon=str(ASSETS / "icone_sokoplus.png"),
                   layout="wide")
st.markdown(f"""
<style>
  [data-testid="stMetric"] {{ background: #F5F7FF; border-left: 4px solid {BLEU}; padding: .6rem .9rem; border-radius: 6px; }}
  h1, h2, h3 {{ color: {NOIR}; }}
</style>""", unsafe_allow_html=True)


def usd(x):
    """1750572.4 -> '1 750 572 $' (séparateur de milliers à la française)."""
    return f"{x:,.0f}".replace(",", "\u202f") + " $"


def usd_court(x):
    """2166163 -> '2,17 M$' ; 423594 -> '424 k$' (pour les cartes KPI étroites)."""
    if abs(x) >= 1_000_000:
        return f"{x / 1_000_000:.2f}".replace(".", ",") + " M$"
    if abs(x) >= 10_000:
        return f"{x / 1_000:.0f} k$"
    return usd(x)


def pct(x, dec=1):
    return f"{x:.{dec}f}".replace(".", ",") + " %"


def mise_en_forme(fig, hauteur=420):
    fig.update_layout(template="plotly_white", height=hauteur, margin=dict(t=60, l=10, r=10, b=10),
                      colorway=COULEURS, legend=dict(orientation="h", y=-0.15), title_font_size=16)
    return fig


# --------------------------------------------------------------------------- données
@st.cache_data
def charger():
    ventes = pd.read_csv(DATA / "ventes.csv", parse_dates=["date_commande"])
    clients = pd.read_csv(DATA / "clients.csv")
    produits = pd.read_csv(DATA / "produits.csv")
    objectifs = pd.read_csv(DATA / "objectifs.csv", parse_dates=["mois"])
    chemin_seg = DATA / "segments_clients.csv"
    segments = pd.read_csv(chemin_seg) if chemin_seg.exists() else None

    df = (ventes
          .merge(clients[["client_id", "type_client", "ville", "pays"]], on="client_id", how="left")
          .merge(produits[["produit_id", "nom_produit", "categorie"]], on="produit_id", how="left"))
    df["annee"] = df["date_commande"].dt.year
    df["mois"] = df["date_commande"].dt.to_period("M").dt.to_timestamp()
    df["trimestre"] = df["date_commande"].dt.to_period("Q").astype(str)

    # Pertes 2026, mêmes règles que le notebook. Les RÉFÉRENCES sont calculées sur toutes les données
    # (pas sur la sélection) : les filtres ne font que découper un total qui reste le même.
    v25, v26 = df[df["annee"] == 2025], df["annee"] == 2026
    g25 = v25.groupby("canal")
    remise_ref = g25["montant_remise"].sum() / g25["ca_brut"].sum()
    g26 = df[v26].groupby(["pays", "canal"])
    taux26 = g26["montant_remise"].sum() / g26["ca_brut"].sum()
    couples = taux26[taux26 > 0.08].index
    anormal = v26 & df.set_index(["pays", "canal"]).index.isin(couples)
    df["perte_remise"] = 0.0
    df.loc[anormal, "perte_remise"] = ((df.loc[anormal, "remise_pct"] - df.loc[anormal, "canal"].map(remise_ref))
                                       .clip(lower=0) * df.loc[anormal, "ca_brut"])

    s1 = df[v26 & (df["date_commande"] < "2026-07-01")].groupby("produit_id")
    ratio_ref = s1["cout_total"].sum() / s1["ca_brut"].sum()
    alim_s2 = v26 & (df["categorie"] == "Alimentaire") & (df["date_commande"] >= "2026-07-01")
    df["perte_cout"] = 0.0
    df.loc[alim_s2, "perte_cout"] = (df.loc[alim_s2, "cout_total"]
                                     - df.loc[alim_s2, "ca_brut"] * df.loc[alim_s2, "produit_id"].map(ratio_ref))
    infos = dict(remise_ref=remise_ref, couples=[f"{p} · {c}" for p, c in couples])
    return df, clients, objectifs, segments, infos


df_total, clients, objectifs, segments, infos = charger()

# --------------------------------------------------------------------------- en-tête et filtres
st.logo(str(ASSETS / "logo_sokoplus.png"), icon_image=str(ASSETS / "icone_sokoplus.png"), size="large")
entete_logo, entete_titre = st.columns([1, 3], vertical_alignment="center")
entete_logo.image(str(ASSETS / "logo_sokoplus.png"), width=300)
entete_titre.markdown("### Le CA progresse, la rentabilité baisse : où perd-on de la marge ?")
entete_titre.caption("Distributeur B2B dans 6 capitales d'Afrique centrale et de l'Ouest · 2025-2026 · montants en USD · "
                     "entreprise et données fictives (projet de formation)")

with st.sidebar:
    st.header("Filtres")
    choix_annee = st.radio("Année", ["2025 et 2026", "2026", "2025"], index=0)
    annees = {"2025 et 2026": [2025, 2026], "2026": [2026], "2025": [2025]}[choix_annee]
    tous_pays = sorted(df_total["pays"].unique())
    pays = st.multiselect("Pays", tous_pays, default=tous_pays)
    tous_canaux = sorted(df_total["canal"].unique())
    canaux = st.multiselect("Canal", tous_canaux, default=tous_canaux)
    st.caption("Les KPI comparent toujours l'année choisie à l'année précédente "
               "(« 2025 et 2026 » : KPI 2026 vs 2025).")

if not pays or not canaux:
    st.warning("Sélectionnez au moins un pays et un canal dans la barre latérale.")
    st.stop()

df_pc = df_total[df_total["pays"].isin(pays) & df_total["canal"].isin(canaux)]   # pays + canal, toutes années
df = df_pc[df_pc["annee"].isin(annees)]                                         # + année
annee_kpi = max(annees)


# --------------------------------------------------------------------------- page 1
def vue_ensemble():
    st.subheader(f"Vue d'ensemble — {annee_kpi}" + (" vs " + str(annee_kpi - 1) if annee_kpi > 2025 else ""))

    def kpi(d):
        ca, marge = d["ca_net"].sum(), d["marge_brute"].sum()
        cmd = d["commande_id"].nunique()
        return dict(ca=ca, marge=marge, taux=100 * marge / ca if ca else 0, cmd=cmd,
                    clients=d["client_id"].nunique(), panier=ca / cmd if cmd else 0)

    k = kpi(df_pc[df_pc["annee"] == annee_kpi])
    p = kpi(df_pc[df_pc["annee"] == annee_kpi - 1]) if annee_kpi > 2025 else None

    def evol(cle):
        if p is None or not p[cle]:
            return None
        if cle == "taux":
            return f"{k['taux'] - p['taux']:+.1f} pt".replace(".", ",")
        return f"{100 * (k[cle] / p[cle] - 1):+.1f} %".replace(".", ",")

    cols = st.columns(6)
    cols[0].metric("CA net", usd_court(k["ca"]), evol("ca"), help=f"Valeur exacte : {usd(k['ca'])}")
    cols[1].metric("Marge brute", usd_court(k["marge"]), evol("marge"), help=f"Valeur exacte : {usd(k['marge'])}")
    cols[2].metric("Taux de marge", pct(k["taux"]), evol("taux"))
    cols[3].metric("Commandes", f"{k['cmd']:,}".replace(",", "\u202f"), evol("cmd"))
    cols[4].metric("Clients actifs", k["clients"], evol("clients"))
    cols[5].metric("Panier moyen", usd(k["panier"]), evol("panier"))

    # CA et taux de marge par mois
    m = df.groupby("mois", as_index=False).agg(ca_net=("ca_net", "sum"), marge=("marge_brute", "sum"))
    m["taux"] = 100 * m["marge"] / m["ca_net"]
    fig = go.Figure()
    fig.add_bar(x=m["mois"], y=m["ca_net"], name="CA net (USD)", marker_color=BLEU)
    fig.add_scatter(x=m["mois"], y=m["taux"], name="Taux de marge (%)", yaxis="y2", mode="lines+markers",
                    line=dict(color=ORANGE, width=3))
    fig.update_layout(title="Le CA monte, mais le taux de marge décroche à partir de juillet 2026",
                      yaxis=dict(title="CA net (USD)"),
                      yaxis2=dict(title="Taux de marge (%)", overlaying="y", side="right", range=[0, 25], showgrid=False,
                                  tickmode="linear", dtick=5))
    st.plotly_chart(mise_en_forme(fig), width="stretch")

    # Objectifs 2026 par pays (le filtre canal ne s'applique pas : les objectifs sont fixés tous canaux confondus)
    st.subheader("Objectifs 2026 par pays")
    if 2026 not in annees:
        st.info("Les objectifs n'existent que pour 2026 : choisissez « 2026 » ou « 2025 et 2026 ».")
        return
    reel = df_total[(df_total["annee"] == 2026) & df_total["pays"].isin(pays)].groupby("pays")["ca_net"].sum()
    obj = objectifs[objectifs["pays"].isin(pays)].groupby("pays")["objectif_ca"].sum()
    att = pd.DataFrame({"Réalisé 2026": reel, "Objectif 2026": obj})
    att["Atteinte (%)"] = 100 * att["Réalisé 2026"] / att["Objectif 2026"]
    att["Statut"] = att["Atteinte (%)"].ge(100).map({True: "Atteint", False: "Non atteint"})
    att = att.sort_values("Atteinte (%)", ascending=False)
    c1, c2 = st.columns([3, 2])
    fig = px.bar(att.reset_index(names="pays"), x="pays", y="Atteinte (%)", color="Statut", text_auto=".1f",
                 color_discrete_map={"Atteint": VERT, "Non atteint": ORANGE},
                 title=f"{(att['Statut'] == 'Atteint').sum()} pays sur {len(att)} atteignent leur objectif de CA")
    fig.add_hline(y=100, line_dash="dash", line_color=NOIR, annotation_text="Objectif")
    fig.update_layout(yaxis=dict(range=[80, 115]), xaxis_title="")
    c1.plotly_chart(mise_en_forme(fig, 380), width="stretch")
    c2.dataframe(att.style.format({"Réalisé 2026": usd, "Objectif 2026": usd, "Atteinte (%)": lambda x: pct(x)}),
                 width="stretch")
    if set(canaux) != set(tous_canaux):
        c2.caption("ℹ️ Le filtre canal ne s'applique pas ici : les objectifs sont fixés tous canaux confondus.")


# --------------------------------------------------------------------------- page 2
def diagnostic():
    st.subheader("Diagnostic de la marge : deux causes")

    # 1. Heatmap des remises
    r = df.groupby(["pays", "canal", "trimestre"], as_index=False).agg(rem=("montant_remise", "sum"),
                                                                     brut=("ca_brut", "sum"))
    r["taux"] = 100 * r["rem"] / r["brut"]
    r["ligne"] = r["pays"] + " · " + r["canal"]
    piv = r.pivot(index="ligne", columns="trimestre", values="taux")
    fig = px.imshow(piv, text_auto=".1f", aspect="auto",
                    color_continuous_scale=[[0, "#FFFFFF"], [0.35, "#FFD3C2"], [1, ORANGE]],
                    labels=dict(x="Trimestre", y="", color="Remise (%)"),
                    title="Cause n°1 · depuis avril 2026, la remise du canal terrain triple au Sénégal et au Cameroun")
    st.plotly_chart(mise_en_forme(fig, max(320, 32 * len(piv) + 120)), width="stretch")

    # 2. Taux de marge par catégorie et trimestre
    c = df.groupby(["categorie", "trimestre"], as_index=False).agg(marge=("marge_brute", "sum"), ca=("ca_net", "sum"))
    c["taux"] = 100 * c["marge"] / c["ca"]
    fig = px.line(c, x="trimestre", y="taux", color="categorie", markers=True,
                  labels=dict(trimestre="Trimestre", taux="Taux de marge (%)", categorie="Catégorie"),
                  title="Cause n°2 · le taux de marge de l'Alimentaire s'effondre au 3e trimestre 2026")
    fig.update_layout(yaxis=dict(range=[0, 30]))
    st.plotly_chart(mise_en_forme(fig), width="stretch")

    # 3. Pertes chiffrées (2026)
    st.subheader("Combien ces deux causes ont-elles coûté en 2026 ?")
    if 2026 not in annees:
        st.info("Les pertes sont calculées sur 2026 : choisissez « 2026 » ou « 2025 et 2026 ».")
        return
    d26, d25 = df_pc[df_pc["annee"] == 2026], df_pc[df_pc["annee"] == 2025]
    perte_rem, perte_cout = d26["perte_remise"].sum(), d26["perte_cout"].sum()
    taux25 = 100 * d25["marge_brute"].sum() / d25["ca_net"].sum()
    taux26 = 100 * d26["marge_brute"].sum() / d26["ca_net"].sum()
    e_rem, e_cout = -100 * perte_rem / d26["ca_net"].sum(), -100 * perte_cout / d26["ca_net"].sum()
    autres = taux26 - taux25 - e_rem - e_cout

    c1, c2, c3 = st.columns(3)
    c1.metric("Remises excessives", usd(perte_rem), f"{e_rem:+.1f} pt de marge".replace(".", ","), delta_color="normal")
    c2.metric("Surcoût alimentaire (S2)", usd(perte_cout), f"{e_cout:+.1f} pt de marge".replace(".", ","),
              delta_color="normal")
    c3.metric("Total des deux causes", usd(perte_rem + perte_cout))

    fig = go.Figure(go.Waterfall(
        x=["Taux de marge 2025", "Remises excessives", "Surcoût alimentaire", "Autres effets", "Taux de marge 2026"],
        y=[taux25, e_rem, e_cout, autres, taux26], measure=["absolute", "relative", "relative", "relative", "total"],
        text=[pct(taux25), f"{e_rem:+.2f} pt", f"{e_cout:+.2f} pt", f"{autres:+.2f} pt", pct(taux26)],
        textposition="outside", increasing=dict(marker=dict(color=VERT)),
        decreasing=dict(marker=dict(color=ORANGE)), totals=dict(marker=dict(color=BLEU)),
        connector=dict(line=dict(color=GRIS))))
    fig.update_layout(title="Du taux de marge 2025 au taux de marge 2026", showlegend=False,
                      yaxis=dict(title="Taux de marge (%)", range=[min(taux25, taux26) - 4, max(taux25, taux26) + 2]))
    st.plotly_chart(mise_en_forme(fig, 400), width="stretch")
    ref = ", ".join(f"{k} {pct(100 * v)}" for k, v in infos["remise_ref"].items())
    st.caption(
        "**Ordres de grandeur, pas une comptabilité exacte.** "
        f"Remises : sur les couples anormaux en 2026 ({', '.join(infos['couples'])} ; remise > 8 %), "
        f"part de la remise au-delà de la remise moyenne 2025 du canal ({ref}) × CA brut. "
        "Surcoût : sur l'Alimentaire au 2e semestre 2026, coût réel − CA brut × ratio coût/prix du produit "
        "au 1er semestre 2026. « Autres effets » : ce qui reste (mix produits, autres catégories en légère hausse).")


# --------------------------------------------------------------------------- page 3
def page_clients():
    st.subheader("Clients : qui protéger en priorité ?")
    if segments is None:
        st.warning("Fichier `data/processed/segments_clients.csv` introuvable : exécutez d'abord le notebook.")
        return
    seg = segments.merge(clients[["client_id", "nom_client", "type_client", "ville", "pays"]], on="client_id")
    seg = seg[seg["pays"].isin(pays)]
    st.caption("Segmentation RFM (récence, fréquence, montant) calculée sur 2025-2026, tous canaux, "
               "date de référence 01/01/2027. Seul le filtre **pays** s'applique sur cette page.")

    res = seg.groupby("segment").agg(clients=("client_id", "count"), ca=("montant", "sum"),
                                     recence=("recence_j", "mean"), frequence=("frequence", "mean"))
    res = res.reindex([s for s in ORDRE_SEGMENTS if s in res.index])
    res["part_ca"] = 100 * res["ca"] / res["ca"].sum()
    res["part_clients"] = 100 * res["clients"] / res["clients"].sum()

    cols = st.columns(len(res))
    for col, (nom, ligne) in zip(cols, res.iterrows()):
        col.metric(nom, f"{int(ligne['clients'])} clients", f"{pct(ligne['part_ca'])} du CA", delta_color="off")

    c1, c2 = st.columns([3, 2])
    champ = res.loc["Champions"] if "Champions" in res.index else None
    titre = (f"Les Champions ({pct(champ['part_clients'], 0)} des clients) font {pct(champ['part_ca'], 0)} du CA"
             if champ is not None else "Répartition du CA par segment")
    fig = px.treemap(res.reset_index(), path=["segment"], values="ca", color="segment",
                     color_discrete_map=COULEURS_SEGMENTS, title=titre)
    fig.update_traces(texttemplate="<b>%{label}</b><br>%{value:,.0f} $<br>%{percentRoot:.0%} du CA", textfont_size=15)
    c1.plotly_chart(mise_en_forme(fig, 420), width="stretch")
    tableau = res.rename(columns=dict(clients="Clients", ca="CA 2025-2026", recence="Récence moy. (j)",
                                      frequence="Commandes moy.", part_ca="Part du CA", part_clients="Part des clients"))
    c2.dataframe(tableau.style.format({"CA 2025-2026": usd, "Récence moy. (j)": "{:.0f}", "Commandes moy.": "{:.1f}",
                                       "Part du CA": lambda x: pct(x), "Part des clients": lambda x: pct(x)}),
                 width="stretch")

    st.subheader("Liste d'appels : les clients « À risque » qui pèsent le plus")
    nb = st.slider("Nombre de clients", 5, 30, 10)
    risque = (seg[seg["segment"] == "À risque"].nlargest(nb, "montant")
              [["nom_client", "type_client", "ville", "pays", "recence_j", "frequence", "montant", "score_rfm"]]
              .rename(columns=dict(nom_client="Client", type_client="Type", ville="Ville", pays="Pays",
                                   recence_j="Jours sans commande", frequence="Commandes",
                                   montant="CA 2025-2026", score_rfm="Score RFM")))
    risque.index = range(1, len(risque) + 1)
    st.dataframe(risque.style.format({"CA 2025-2026": usd}), width="stretch")
    st.caption(f"{(seg['segment'] == 'À risque').sum()} clients « À risque » au total, "
               f"pour {usd(seg.loc[seg['segment'] == 'À risque', 'montant'].sum())} de CA sur 2 ans.")


# --------------------------------------------------------------------------- navigation
page = st.navigation([
    st.Page(vue_ensemble, title="Vue d'ensemble", icon="📊", url_path="vue-ensemble", default=True),
    st.Page(diagnostic, title="Diagnostic de la marge", icon="🔍", url_path="diagnostic"),
    st.Page(page_clients, title="Clients", icon="👥", url_path="clients"),
], position="top")
page.run()

st.divider()
st.caption("Projet de fin de formation « Data Analyst Boosté par l'IA » · SQL (PostgreSQL) → Python (pandas, Plotly) "
           "→ Streamlit · Données fictives.")
