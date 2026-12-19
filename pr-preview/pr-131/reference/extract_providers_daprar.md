# Extraction des professionnels de santé libéraux (DA_PRA_R).

Construit une ligne par couple praticien x cabinet à partir des photos
mensuelles du référentiel `DA_PRA_R`. Implémentation reprise de
`PROVIDER/provider.sas` du projet
[easy_snds/etl_sas](https://gitlab.com/easy_snds/etl_sas).

## Usage

``` r
extract_providers_daprar(conn, specialty_filter = NULL, sup_columns = NULL)
```

## Arguments

- conn:

  DBI connection. Connexion à la base de données.

- specialty_filter:

  Character vector (Optionnel). Codes spécialités (`PFS_PRA_SPE`,
  référentiel `IR_SPE_V`) à conserver. Défaut à `NULL`.

- sup_columns:

  Character vector (Optionnel). Colonnes supplémentaires de `DA_PRA_R` à
  inclure, valeurs de la première photo. Défaut à `NULL`.

## Value

Lazy table, une ligne par couple praticien x cabinet. Les colonnes
issues de `DA_PRA_R` gardent leur nom (valeurs de la première photo) :

- PFS_PFS_NUM : Numéro du cabinet, clé de jointure à ER_PRS_F.

- STA_PFS_NUM : Cabinet principal.

- IPP_SEX_COD, IPP_ANN_NAI, PFS_PRA_SPE : Attributs du praticien.

- PFS_ACP_DSD : Début de carrière, en date.

- EXC_EXC_NAT : Nature d'activité.

- EXC_EFF_DSD : Date d'entrée déclarée, en date.

Colonnes calculées :

- main_practice : 1 si le cabinet est le cabinet principal.

- main_practice_variable : 1 si le cabinet principal a changé.

- first_seen, last_seen : 1er et dernier mois observés.

- end_date : Fin d'activité.

- end_declared : 1 si `end_date` vient de `EXC_EFF_DSD`.

- code_commune : Code commune INSEE (département + `PFS_EXC_COM`).

## Details

La clé d'un couple est le triplet (`PFS_PFS_NUM`, `IPP_SEX_COD`,
`IPP_ANN_NAI`) : le numéro de cabinet seul peut être réattribué, le sexe
et l'année de naissance sont vides pour les officines. Voir [la fiche
sur le numéro de professionnel de
santé](https://documentation-snds.health-data-hub.fr/snds/fiches/numero_professionel_sante.html#similitudes-et-differences-avec-le-rpps-et-adeli)
de la documentation du SNDS.

Les attributs sont ceux de la première photo de la clé. Les bornes
temporelles sont calculées sur toutes les photos :

- `first_seen` / `last_seen` : premier / dernier mois observé.

- `end_date` : dernier mois observé hors cessation (`EXC_EXC_NAT` = 07).
  Si la clé ne porte que des cessations, la CNAM réécrit `EXC_EFF_DSD`
  avec la date de cessation : on prend alors son maximum (`end_declared`
  = 1).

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
providers <- extract_providers_daprar(conn, specialty_filter = c("1", "22"))
} # }
```
