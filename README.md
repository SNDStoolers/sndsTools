[![codecov](https://codecov.io/gh/sndstoolers/sndsTools/graph/badge.svg?token=NKPHJFLAN8)](https://codecov.io/gh/sndstoolers/sndsTools)
[![GitHub release](https://img.shields.io/github/v/release/SNDStoolers/sndsTools)](https://github.com/SNDStoolers/sndsTools/releases/latest)
[![Documentation](https://img.shields.io/badge/docs-pkgdown-blue.svg)](https://sndstoolers.github.io/sndsTools/)

# `sndsTools` : Extraction de recours aux soins dans le SNDS avec R

## Description

Ce package R permet d'extraire des données de recours aux soins du SNDS (Système National des Données de Santé) pour une population donnée.

## Fonctionnalités

Ce package R simplifie les étapes d'extraction de données du SNDS sur des données utilisées dans la majorité des études sur le SNDS. Les principales fonctionnalités couvertes sont les suivantes :

- Extraction des tables individuelles :

  | Fonction | Données |
  |---|---|
  | [`extract_consultations_erprsf()`](https://sndstoolers.github.io/sndsTools/reference/extract_consultations_erprsf.html) | Consultations dans le DCIR |
  | [`extract_consultations_mcofcstc()`](https://sndstoolers.github.io/sndsTools/reference/extract_consultations_mcofcstc.html) | Consultations externes à l'hôpital (MCO) |
  | [`extract_deaths()`](https://sndstoolers.github.io/sndsTools/reference/extract_deaths.html) | Décès et leurs causes médicales (CIM-10) |
  | [`extract_drugs_erphaf()`](https://sndstoolers.github.io/sndsTools/reference/extract_drugs_erphaf.html) | Délivrances de médicaments dans le DCIR |
  | [`extract_drugs_erucdf()`](https://sndstoolers.github.io/sndsTools/reference/extract_drugs_erucdf.html) | Dispensations de médicaments en accès précoces dans le DCIR |
  | [`extract_ij_erprsf()`](https://sndstoolers.github.io/sndsTools/reference/extract_ij_erprsf.html) | Indemnités journalières sans retraitement (brutes) |
  | [`extract_longtermdiseases_irimbr()`](https://sndstoolers.github.io/sndsTools/reference/extract_longtermdiseases_irimbr.html) | Affections de longue durée (ALD) |
  | [`extract_providers_daprar()`](https://sndstoolers.github.io/sndsTools/reference/extract_providers_daprar.html) | Professionnels de santé libéraux (DA_PRA_R) |
  | [`extract_stays_mcob()`](https://sndstoolers.github.io/sndsTools/reference/extract_stays_mcob.html) | Diagnostics des séjours hospitaliers (MCO) |
  | [`extract_stays_ssr()`](https://sndstoolers.github.io/sndsTools/reference/extract_stays_ssr.html) | Diagnostics des séjours de soins de réadaptation (SSR) |

  Détails sur la [page de référence](https://sndstoolers.github.io/sndsTools/reference/index.html).

- Intègre les requêtes mois par mois sur la date de flux pour les données DCIR conformément aux recommandations de la CNAM.

- Intègre les filtres qualités usuels pour exclure les lignes indésirables (ex. `PRS_DPN_QLP != 71` pour [exclure les remontées pour information dans le DCIR](https://documentation-snds.health-data-hub.fr/snds/fiches/sas_prestation_dcir.html#recommandations-pour-les-requetes)).

## Schéma des données

Chaque étude suit les mêmes étapes. Seuls les paramètres changent.

![Schéma des données : paramétrer, cibler, identifier, extraire, analyser](man/figures/schema.png)

Jaune : propre à l'étude. Bleu : fourni par `sndsTools`. Pointillés : extension. Blocs de code : exemple simplifié du [tutoriel AVC](https://sndstoolers.github.io/sndsTools/articles/tutoriel_avc.html).

## Historique

Ce projet a été initié suite à la rencontre de plusieurs utilisateurs du SNDS lors du congrès Emois en mars 2024. Il est actuellement en phase de développement actif.

C'est un projet communautaire, évolutif par nature, qui vise à rassembler les différents utilisateurs du SNDS.

## Utilisation sur le portail de l'assurance maladie (portail Sniiram)

Deux cas de figure :

### Version V0.3.0, installée sur le portail

La version V0.3.0 est déjà installée sur le portail CNAM : chargez-la directement, sans étape d'installation :

```r
library(sndsTools)
```

Si une fonction manque ou diffère de la documentation, passez à la dernière version.

### Installation de la dernière version

La manipulation ci-dessous ne sert qu'à installer la dernière version du paquet. Elle consiste à copier/coller le code source du paquet sur le portail CNAM :

#### En local (sur votre ordinateur)

- 1. Télécharger [le fichier `sndsTool.R` de la dernière release du paquet disponible sur github](https://github.com/SNDStoolers/sndsTools/releases). Celui-ci contient toutes les fonctions du paquet.

- 2. Ouvrir le fichier `sndsTool.R` et copier tout son contenu.

#### Sur le portail CNAM

- 3. Coller le contenu de ce fichier dans un nouveau script R `sndsTools.R`.

- 4. Charger toutes les fonctions du paquet: `source("sndsTools.R")`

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
