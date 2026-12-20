# Extraction des professionnels de santé libéraux (DA_PRA_R).

Construit une ligne par couple praticien x cabinet à partir des
snapshots mensuels du référentiel `DA_PRA_R`. Implémentation reprise du
projet
[easy_snds/etl_sas/PROVIDER/provider.sas](https://gitlab.com/easy_snds/etl_sas)
(Raphaël Fourchault).

## Usage

``` r
extract_providers_daprar(conn, specialty_filter = NULL, sup_columns = NULL)
```

## Arguments

- conn:

  DBI connection. Connexion à la base de données.

- specialty_filter:

  Character vector (Optionnel). Codes spécialités (`PFS_PRA_SPE`,
  référentiel `IR_SPE_V`) à conserver. Défaut à `NULL` ie. Toutes
  spécialités.

- sup_columns:

  Character vector (Optionnel). Colonnes supplémentaires de `DA_PRA_R` à
  inclure, valeurs du premier snapshot. Défaut à `NULL`.

## Value

Lazy table, une ligne par couple praticien x cabinet. Les colonnes
issues de `DA_PRA_R` gardent leur nom (valeurs du premier snapshot) :

- PFS_PFS_NUM : Numéro du cabinet, clé de jointure à ER_PRS_F.

- STA_PFS_NUM : Numéro du cabinet principal.

- IPP_SEX_COD (sexe), IPP_ANN_NAI (année de naissance), PFS_PRA_SPE
  (spécialité) : Attributs du praticien.

- PFS_ACP_DSD : Date de début de carrière.

- EXC_EXC_NAT : Nature d'exercice (référentiel `IR_EPS_V`, ex. `01` ie
  libéral intégral). Liste complète dans l' [annexe
  CNAM](https://gitlab.com/healthdatahub/applications-du-hdh/documentation-snds/-/raw/master/snds/files/CNAM_NEW/dcir_et_referentiels/da_pra_r/Table_simplifi%C3%A9e_DA_PRA_R-Com21062021.pdf).

- EXC_EFF_DSD : Date d'entrée déclarée.

Colonnes calculées :

- main_practice : 1 si le cabinet est le cabinet principal (ie.
  STA_PFS_NUM == PFS_PFS_NUM).

- n_main_practices : nombre de cabinets principaux distincts observés
  sur les snapshots.

- first_seen, last_seen : 1er et dernier snapshots mensuels observés
  (ex. `2024-05-01`).

- end_date : Fin d'activité (ex. `2024-06-01`).

- end_declared : 1 si `end_date` vient de la date d'entrée déclarée
  (`EXC_EFF_DSD`).

- code_commune : Code commune INSEE (département + `PFS_EXC_COM`).

## Details

La clé unique identifiant un praticien et son cabinet est le triplet
(`PFS_PFS_NUM`, `IPP_SEX_COD`, `IPP_ANN_NAI`). Il peut donc y avoir
plusieurs lignes pour un praticien donné : un par cabinet. Dans ce cas,
le cabinet principal est indiqué par la colonne `STA_PFS_NUM`. Le sexe
et l'année de naissance sont vides pour les officines. Voir [la fiche
sur le numéro de professionnel de
santé](https://documentation-snds.health-data-hub.fr/snds/fiches/numero_professionel_sante.html#similitudes-et-differences-avec-le-rpps-et-adeli)
de la documentation du SNDS.

Les attributs sont ceux du premier snapshot de la clé. Les bornes
temporelles sont calculées sur tous les snapshots :

- `first_seen` / `last_seen` : premier / dernier mois observé.

- `end_date` : dernier mois observé hors cessation (`EXC_EXC_NAT` = 07).
  Si la clé ne porte que des cessations, la CNAM réécrit `EXC_EFF_DSD`
  avec la date de cessation : on prend alors son maximum (`end_declared`
  = 1).

## See also

Other extract:
[`extract_consultations_erprsf()`](https://sndstoolers.github.io/sndsTools/reference/extract_consultations_erprsf.md),
[`extract_consultations_mcofcstc()`](https://sndstoolers.github.io/sndsTools/reference/extract_consultations_mcofcstc.md),
[`extract_deaths()`](https://sndstoolers.github.io/sndsTools/reference/extract_deaths.md),
[`extract_drugs_erphaf()`](https://sndstoolers.github.io/sndsTools/reference/extract_drugs_erphaf.md),
[`extract_drugs_erucdf()`](https://sndstoolers.github.io/sndsTools/reference/extract_drugs_erucdf.md),
[`extract_ij_erprsf()`](https://sndstoolers.github.io/sndsTools/reference/extract_ij_erprsf.md),
[`extract_longtermdiseases_irimbr()`](https://sndstoolers.github.io/sndsTools/reference/extract_longtermdiseases_irimbr.md),
[`extract_stays_mcob()`](https://sndstoolers.github.io/sndsTools/reference/extract_stays_mcob.md),
[`extract_stays_ssr()`](https://sndstoolers.github.io/sndsTools/reference/extract_stays_ssr.md),
[`snds_codes()`](https://sndstoolers.github.io/sndsTools/reference/snds_codes.md)

## Examples

``` r
if (FALSE) { # \dontrun{
conn <- connect_oracle()
providers <- extract_providers_daprar(conn, specialty_filter = c("1", "22"))
} # }
```
