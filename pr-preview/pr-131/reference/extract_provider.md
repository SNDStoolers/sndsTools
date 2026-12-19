# Extraction des professionnels de santé libéraux (DA_PRA_R).

Construit une ligne par couple praticien x cabinet à partir des photos
mensuelles du référentiel `DA_PRA_R`. Implémentation reprise de
`PROVIDER/provider.sas` du projet
[easy_snds/etl_sas](https://gitlab.com/easy_snds/etl_sas).

## Usage

``` r
extract_provider(conn, specialty_filter = NULL)
```

## Arguments

- conn:

  DBI connection. Connexion à la base de données.

- specialty_filter:

  Character vector (Optionnel). Codes spécialités (`PFS_PRA_SPE`,
  référentiel `IR_SPE_V`) à conserver. Défaut à `NULL`.

## Value

Lazy table, une ligne par couple praticien x cabinet :

- pp_id : Numéro du cabinet (`PFS_PFS_NUM`), clé de jointure à ER_PRS_F.

- p_id : Cabinet principal (`STA_PFS_NUM`).

- p_id_variable : 1 si le cabinet principal a changé dans le temps.

- pp_main_practice : 1 si le cabinet est le cabinet principal.

- p_sex, p_birth_year, p_specialty : Attributs du praticien.

- p_activity_start_date : Début de carrière (`PFS_ACP_DSD`).

- pp_activity_type : Nature d'activité à la 1re photo (`EXC_EXC_NAT`).

- pp_first_seen, pp_last_seen : 1er et dernier mois observés.

- pp_start_date : Date d'entrée déclarée (`EXC_EFF_DSD`).

- pp_end_date : Fin d'activité.

- pp_end_declared : 1 si `pp_end_date` vient de `EXC_EFF_DSD`.

- code_commune : Code commune INSEE (département + `PFS_EXC_COM`).

## Details

La clé d'un couple est le triplet (`PFS_PFS_NUM`, `IPP_SEX_COD`,
`IPP_ANN_NAI`) : le numéro de cabinet seul peut être réattribué, le sexe
et l'année de naissance sont vides pour les officines.

Les attributs sont ceux de la première photo de la clé. Les bornes
temporelles sont calculées sur toutes les photos :

- `pp_first_seen` / `pp_last_seen` : premier / dernier mois observé.

- `pp_end_date` : dernier mois observé hors cessation (`EXC_EXC_NAT` =
  07). Si la clé ne porte que des cessations, la CNAM réécrit
  `EXC_EFF_DSD` avec la date de cessation : on prend alors son maximum
  (`pp_end_declared` = 1).

Les étapes géographiques du SAS (passage des codes commune en géographie
2026, Corse, jointure à `location`) ne sont pas reprises : elles
dépendent de tables externes au SNDS.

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
providers <- extract_provider(conn, specialty_filter = c("1", "22"))
} # }
```
