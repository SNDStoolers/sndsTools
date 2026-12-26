[![codecov](https://codecov.io/gh/sndstoolers/sndsTools/graph/badge.svg?token=NKPHJFLAN8)](https://codecov.io/gh/sndstoolers/sndsTools)
[![GitHub release](https://img.shields.io/github/v/release/SNDStoolers/sndsTools)](https://github.com/SNDStoolers/sndsTools/releases/latest)
[![Documentation](https://img.shields.io/badge/docs-pkgdown-blue.svg)](https://sndstoolers.github.io/sndsTools/)

# `sndsTools` : Extraction de recours aux soins dans le SNDS avec R

## Description

Ce package R permet d'extraire des données de recours aux soins du SNDS (Système National des Données de Santé) pour une population donnée.

## Fonctionnalités

Ce package R simplifie les étapes d'extraction de données du SNDS sur des données utilisées dans la majorité des études sur le SNDS. Les principales fonctionnalités couvertes sont les suivantes :

- Effectuer l'extraction des tables individuelles pour les données suivantes :
    - Consultations dans le DCIR,
    - Médicaments dans le DCIR,
    - Affections de longue durée (ALD),
    - Hospitalisations dans le MCO,
    - Consultations dans le MCO.

- Intègre les requêtes mois par mois sur la date de flux pour les données DCIR conformément aux recommandations de la CNAM.

- Intègre les filtres qualités usuels pour exclure les lignes indésirables (ex. `PRS_DPN_QLP != 71` pour [exclure les remontées pour information dans le DCIR](https://documentation-snds.health-data-hub.fr/snds/fiches/sas_prestation_dcir.html#recommandations-pour-les-requetes)).

## Schéma des données

Chaque étude suit les mêmes étapes. Seuls les paramètres changent.

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 600}}}%%
flowchart TB
    PARAM["<b>1 · Paramétrer</b><br/>période · codes · filtres<br/><i>ex. tutoriel AVC</i><pre style='text-align:left;margin:2px 0 0;padding:6px;background:white;color:black'>start_date #lt;- as.Date(#quot;2024-01-01#quot;)<br/>end_date #lt;- as.Date(#quot;2024-12-31#quot;)<br/>codes_avc #lt;- c(#quot;I61#quot;, #quot;I62#quot;, #quot;I63#quot;, #quot;I64#quot;)</pre>"]
    CONN["<b>Connexion</b><br/>portail CNAM ou données synthétiques<br/><i>ex. tutoriel AVC</i><pre style='text-align:left;margin:2px 0 0;padding:6px;background:white;color:black'>conn #lt;- connect_oracle()</pre>"]
    CIBLE["<b>2 · Cibler</b><br/>une fonction extract_*() sans filtre patient<br/><i>ex. tutoriel AVC</i><pre style='text-align:left;margin:2px 0 0;padding:6px;background:white;color:black'>sejours_avc #lt;- extract_stays_mcob(<br/>&nbsp;&nbsp;conn, start_date, end_date,<br/>&nbsp;&nbsp;dp_cim10_codes_filter = codes_avc,<br/>&nbsp;&nbsp;or_dr_with_same_codes_filter = TRUE<br/>)</pre>"]
    IDS["<b>3 · Identifier</b><br/>tous les pseudo-NIR de chaque patient<br/><i>ex. tutoriel AVC</i><pre style='text-align:left;margin:2px 0 0;padding:6px;background:white;color:black'>patients_avc #lt;- retrieve_all_psa_from_psa(<br/>&nbsp;&nbsp;ben_table_name = sejours_avc,<br/>&nbsp;&nbsp;conn = conn,<br/>&nbsp;&nbsp;check_arc_table = FALSE<br/>)</pre>"]

    subgraph MODULES["<b>4 · Extraire</b> : modules indépendants, à combiner"]
        direction TB
        DCIR["<b>DCIR</b><br/>consultations · médicaments · indemnités journalières<br/><i>ex. tutoriel AVC</i><pre style='text-align:left;margin:2px 0 0;padding:6px;background:white;color:black'>consultations_avc #lt;- extract_consultations_erprsf(<br/>&nbsp;&nbsp;conn, start_date, end_date,<br/>&nbsp;&nbsp;pse_spe_filter = c(32, 10, 47, 3),<br/>&nbsp;&nbsp;patients_ids_filter = patients_avc<br/>)<br/>medicaments_avc #lt;- extract_drugs_erphaf(<br/>&nbsp;&nbsp;conn, start_date, end_date,<br/>&nbsp;&nbsp;atc_cod_starts_with_filter = c(#quot;N#quot;, #quot;C#quot;),<br/>&nbsp;&nbsp;patients_ids_filter = patients_avc<br/>)</pre>"]
        REF["<b>Référentiels</b><br/>ALD · décès<br/><i>ex. tutoriel AVC</i><pre style='text-align:left;margin:2px 0 0;padding:6px;background:white;color:black'>ald_avc #lt;- extract_longtermdiseases_irimbr(<br/>&nbsp;&nbsp;conn, start_date, end_date,<br/>&nbsp;&nbsp;excl_etm_nat = c(#quot;11#quot;, #quot;12#quot;, #quot;13#quot;),<br/>&nbsp;&nbsp;patients_ids_filter = patients_avc<br/>)</pre>"]
        PMSI["<b>PMSI</b><br/>séjours MCO · séjours SSR · consultations externes"]
        NEW["<b>Module custom de l'utilisateur</b><br/>patient · date · code"]
        DCIR ~~~ PMSI
        REF ~~~ NEW
    end

    OUT["<b>5 · Analyser</b><br/>tables liées par BEN_IDT_ANO<br/><i>ex. tutoriel AVC</i><pre style='text-align:left;margin:2px 0 0;padding:6px;background:white;color:black'>medicaments_avc |><br/>&nbsp;&nbsp;dplyr::count(PHA_ATC_CLA, sort = TRUE)</pre>"]

    PARAM --> CIBLE
    CONN --> CIBLE
    CIBLE -- "sejours_avc" --> IDS
    IDS -- "patients_avc" --> MODULES
    MODULES -- "consultations_avc · medicaments_avc · ald_avc" --> OUT

    classDef etude fill:#fff3d6,stroke:#c98a00,color:#222
    classDef outil fill:#e3f3f8,stroke:#3b8ba5,color:#222
    classDef ajout fill:#ffffff,stroke:#777777,color:#222,stroke-dasharray:5 4
    class PARAM,OUT etude
    class CONN,CIBLE,IDS,DCIR,PMSI,REF outil
    class NEW ajout
    style MODULES fill:none,stroke:#3b8ba5
```

Jaune : propre à l'étude. Bleu : fourni par `sndsTools`. Pointillés : extension. Blocs de code : exemple simplifié du [tutoriel AVC](https://sndstoolers.github.io/sndsTools/articles/tutoriel_avc.html).

## Historique

Ce projet a été initié suite à la rencontre de plusieurs utilisateurs du SNDS lors du congrès Emois en mars 2024. Il est actuellement en phase de développement actif.

C'est un projet communautaire, évolutif par nature, qui vise à rassembler les différents utilisateurs du SNDS.

## Installation sur le portail de l'assurance maladie (CNAM)

Il est nécessaire de copier/coller le code source du paquet sur le portail CNAM. Pour cela, il faut suivre les étapes suivantes :

- 1. En local (sur votre ordinateur) : Télécharger [le fichier `sndsTool.R` de la dernière release du paquet disponible sur github](https://github.com/SNDStoolers/sndsTools/releases). Celui-ci contient toutes les fonctions du paquet.

- 2. En local, ouvrir le fichier `sndsTool.R` et copier tout son contenu.

- 3. Sur le portail CNAM, coller le contenu de ce fichier dans un nouveau script R `sndsTools.R`.

- 4. Sur le portail CNAM, charger toutes les fonctions du paquet: `source("sndsTools.R")`

## Contexte technique

### Données

Les données sont issues du SNDS et sont hébergées sur le [portail de l'assurance maladie (CNAM)](https://portail.sniiram.ameli.fr/). Pour mener utiliser ce package, il est nécessaire d'avoir un accès aux [données individuelles bénéficiaires exhaustives de consommation de soins](https://documentation-snds.health-data-hub.fr/snds/formation_snds/documents_cnam/guides_pedagogiques_snds/guide_pedagogique_acces_permanents.html#qui-a-acces-au-snds-et-a-quelles-donnees).

### Technologies

- Langage de programmation : R
- Packages utilisés : dplyr, dbplyr, DBI, glue, lubridate, progress

## Liens utiles

- **lien vers cette page de la documentation** : [https://sndstoolers.github.io/sndsTools/index.html](https://sndstoolers.github.io/sndsTools/index.html)

- **Dépôt du code source** : [https://github.com/SNDStoolers/sndsTools](https://github.com/SNDStoolers/sndsTools)

- **Prise en main rapide** : [Prise en main](https://sndstoolers.github.io/sndsTools/articles/paresnds.html)

- [Référence](https://sndstoolers.github.io/sndsTools/reference/index.html) des fonctions utilisées

- [Guide de contribution](https://sndstoolers.github.io/sndsTools/articles/contribuer.html)

- [Principes de gouvernance](https://sndstoolers.github.io/sndsTools/articles/gouvernance.html)

- [Canal de discussion Tchap](https://tchap.gouv.fr/#/room/!VvGizERQTCBTXKScgj:agent.social.tchap.gouv.fr?via=agent.social.tchap.gouv.fr&via=agent.tchap.gouv.fr&via=agent.finances.tchap.gouv.fr)

- [Présentation du package à l'Institut du Cerveau, janvier 2026](https://info.m2dou.fr/_static/files/presentations/2026-01-26_sndsTools_ICM.pdf)

- [Présentations du projet (slides pdf)](https://github.com/SNDStoolers/administrative/tree/main/presentations)
