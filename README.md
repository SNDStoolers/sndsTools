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
flowchart TB
    PARAM[/"<b>1 · Paramétrer</b><br/>période · codes · filtres"/]
    CONN[("<b>Connexion</b><br/>portail CNAM ou données synthétiques")]
    CIBLE["<b>2 · Cibler</b><br/>une fonction extract_*() sans filtre patient"]
    IDS["<b>3 · Identifier</b><br/>retrieve_all_psa_*()"]

    subgraph MODULES["<b>4 · Extraire</b> : modules indépendants, à combiner"]
        direction TB
        DCIR["<b>DCIR</b><br/>consultations<br/>médicaments<br/>indemnités journalières"]
        PMSI["<b>PMSI</b><br/>séjours MCO<br/>séjours SSR<br/>consultations externes"]
        REF["<b>Référentiels</b><br/>ALD<br/>décès"]
        NEW["<b>Nouveau module</b><br/>qui · quand · quoi"]
    end

    OUT["<b>5 · Analyser</b><br/>tables liées par BEN_IDT_ANO"]

    PARAM --> CIBLE
    CONN --> CIBLE
    CIBLE -- "pseudo-NIR" --> IDS
    IDS -- "patients_ids_filter" --> MODULES
    MODULES -- "lazy tables" --> OUT

    classDef etude fill:#fff3d6,stroke:#c98a00,color:#222
    classDef outil fill:#e3f3f8,stroke:#3b8ba5,color:#222
    classDef ajout fill:#ffffff,stroke:#777777,color:#222,stroke-dasharray:5 4
    class PARAM,OUT etude
    class CONN,CIBLE,IDS,DCIR,PMSI,REF outil
    class NEW ajout
    style MODULES fill:none,stroke:#3b8ba5
```

Jaune : propre à l'étude. Bleu : fourni par `sndsTools`. Pointillés : extension.

- **Modulaire** : une fonction par domaine de soins, utilisable seule.
- **Réplicable** : même code sur le portail CNAM et sur données synthétiques, filtres qualité intégrés.
- **Généralisable** : période, codes et patients sont des arguments.

### Exemple : le tutoriel AVC

| Étape | [Étude AVC](https://sndstoolers.github.io/sndsTools/articles/tutoriel_avc.html) | À changer pour une autre étude |
|---|---|---|
| 1. Paramétrer | 2024, CIM-10 `I61` à `I64` | Période, codes |
| 2. Cibler | `extract_stays_mcob()` | Source de ciblage : séjours, ALD, médicaments... |
| 3. Identifier | `retrieve_all_psa_from_psa()` | Rien |
| 4. Extraire | `extract_consultations_erprsf()`, `extract_longtermdiseases_irimbr()`, `extract_drugs_erphaf()` | Modules et filtres |
| 5. Analyser | Spécialités, ALD, classes ATC | Analyses |

### Tables de sortie

Chaque table répond à trois questions : qui (`BEN_IDT_ANO`), quand (date), quoi (codes). Colonnes principales, avec un filtre patient :

```mermaid
%%{init: {"er": {"nodeSpacing": 20, "rankSpacing": 60}}}%%
erDiagram
    direction LR
    PATIENT["retrieve_all_psa_*()"] {
        id BEN_IDT_ANO "patient"
        id BEN_NIR_PSA "1 à n par patient"
        id BEN_RNG_GEM "rang gémellaire"
    }
    SEJOUR_MCO["extract_stays_mcob()"] {
        date EXE_SOI_DTD "entrée"
        cim10 DGN_PAL "DP, aussi DGN_REL et ASS_DGN"
    }
    SEJOUR_SSR["extract_stays_ssr()"] {
        date EXE_SOI_DTD "début de semaine"
        cim10 MOR_PRP "aussi ETL_AFF et DGN_COD"
    }
    CONSULT_MCO["extract_consultations_mcofcstc()"] {
        date EXE_SOI_DTD "consultation"
        ccam CCAM_COD "aussi ACT_COD et EXE_SPE"
    }
    CONSULT_VILLE["extract_consultations_erprsf()"] {
        date EXE_SOI_DTD "consultation"
        code PSE_SPE_COD "aussi PRS_NAT_REF"
    }
    MEDICAMENT["extract_drugs_erphaf()"] {
        date EXE_SOI_DTD "délivrance"
        atc PHA_ATC_CLA "aussi PHA_PRS_C13"
    }
    MEDICAMENT_UCD["extract_drugs_erucdf()"] {
        date EXE_SOI_DTD "délivrance"
        ucd UCD_UCD_COD "médicament"
    }
    IJ["extract_ij_erprsf()"] {
        date EXE_SOI_DTD "début, fin EXE_SOI_DTF"
        code PRS_NAT_REF "nature de l'indemnité"
    }
    ALD["extract_longtermdiseases_irimbr()"] {
        date IMB_ALD_DTD "début, fin IMB_ALD_DTF"
        cim10 MED_MTF_COD "aussi IMB_ALD_NUM"
    }
    DECES["extract_deaths()"] {
        date EXE_SOI_DTD "décès"
        cim10 CIM_COD "cause, type dans STATUS"
    }

    PATIENT ||--o{ SEJOUR_MCO : ""
    PATIENT ||--o{ SEJOUR_SSR : ""
    PATIENT ||--o{ CONSULT_MCO : ""
    PATIENT ||--o{ CONSULT_VILLE : ""
    PATIENT ||--o{ MEDICAMENT : ""
    PATIENT ||--o{ MEDICAMENT_UCD : ""
    PATIENT ||--o{ IJ : ""
    PATIENT ||--o{ ALD : ""
    PATIENT ||--o{ DECES : ""
```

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
