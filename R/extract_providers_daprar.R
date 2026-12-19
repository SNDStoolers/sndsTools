# SPDX-License-Identifier: Apache-2.0
# Copyright (c) Raphaël Fourchault
# Traduction R de PROVIDER/provider.sas (easy_snds/etl_sas), modifiée.
# nolint start
#' Extraction des professionnels de santé libéraux (DA_PRA_R).
#'
#' @description Construit une ligne par couple praticien x cabinet à partir des
#' snapshots mensuels du référentiel `DA_PRA_R`. Implémentation reprise du
#' projet
#' [easy_snds/etl_sas/PROVIDER/provider.sas](https://gitlab.com/easy_snds/etl_sas)
#' (Raphaël Fourchault).
#'
#' @details La clé unique identifiant un praticien et son cabinet est le triplet
#' (`PFS_PFS_NUM`, `IPP_SEX_COD`, `IPP_ANN_NAI`). Il peut donc y avoir plusieurs
#' lignes pour un praticien donné : un par cabinet. Dans ce cas, le cabinet
#' principal est indiqué par la colonne `STA_PFS_NUM`. Le sexe et l'année de
#' naissance sont vides pour les officines. Voir [la fiche sur le numéro de
#' professionnel de santé](
#' https://documentation-snds.health-data-hub.fr/snds/fiches/numero_professionel_sante.html#similitudes-et-differences-avec-le-rpps-et-adeli)
#' de la documentation du SNDS.
#'
#' Les attributs sont ceux du premier snapshot de la clé. Les bornes
#' temporelles sont calculées sur tous les snapshots :
#' - `first_seen` / `last_seen` : premier / dernier mois observé.
#' - `end_date` : dernier mois observé hors cessation (`EXC_EXC_NAT` = 07).
#'   Si la clé ne porte que des cessations, la CNAM réécrit `EXC_EFF_DSD` avec
#'   la date de cessation : on prend alors son maximum (`end_declared` = 1).
#'
#' @param conn DBI connection. Connexion à la base de données.
#' @param specialty_filter Character vector (Optionnel). Codes spécialités
#'   (`PFS_PRA_SPE`, référentiel `IR_SPE_V`) à conserver. Défaut à `NULL` ie.
#'   Toutes spécialités.
#' @param sup_columns Character vector (Optionnel). Colonnes supplémentaires de
#'   `DA_PRA_R` à inclure, valeurs du premier snapshot. Défaut à `NULL`.
#' @return Lazy table, une ligne par couple praticien x cabinet. Les colonnes
#'   issues de `DA_PRA_R` gardent leur nom (valeurs du premier snapshot) :
#'   - PFS_PFS_NUM : Numéro du cabinet, clé de jointure à ER_PRS_F.
#'   - STA_PFS_NUM : Numéro du cabinet principal.
#'   - IPP_SEX_COD (sexe), IPP_ANN_NAI (année de naissance), PFS_PRA_SPE (spécialité) : Attributs du praticien.
#'   - PFS_ACP_DSD : Date de début de carrière.
#'   - EXC_EXC_NAT : Nature d'exercice (référentiel `IR_EPS_V`, ex. `01` ie libéral intégral). Liste complète dans l'
#'     [annexe CNAM](https://gitlab.com/healthdatahub/applications-du-hdh/documentation-snds/-/raw/master/snds/files/CNAM_NEW/dcir_et_referentiels/da_pra_r/Table_simplifi%C3%A9e_DA_PRA_R-Com21062021.pdf).
#'   - EXC_EFF_DSD : Date d'entrée déclarée.
#'
#'   Colonnes calculées :
#'   - main_practice : 1 si le cabinet est le cabinet principal (ie. STA_PFS_NUM == PFS_PFS_NUM).
#'   - n_main_practices : nombre de cabinets principaux distincts observés sur les snapshots.
#'   - first_seen, last_seen : 1er et dernier snapshots mensuels observés (ex. `2024-05-01`).
#'   - end_date : Fin d'activité (ex. `2024-06-01`).
#'   - end_declared : 1 si `end_date` vient de la date d'entrée déclarée (`EXC_EFF_DSD`).
#'   - code_commune : Code commune INSEE (département + `PFS_EXC_COM`).
#'
#' @examples
#' \dontrun{
#' conn <- connect_oracle()
#' providers <- extract_providers_daprar(conn, specialty_filter = c("1", "22"))
#' }
#' @export
#' @family extract
# nolint end
extract_providers_daprar <- function(
  conn,
  specialty_filter = NULL,
  sup_columns = NULL
) {
  stopifnot(inherits(conn, "DBIConnection"))

  # Activity nature flagging a cessation
  cessation_nat <- 7L
  key <- c("PFS_PFS_NUM", "IPP_SEX_COD", "IPP_ANN_NAI")
  source_cols <- c(
    "STA_PFS_NUM",
    "PFS_PRA_SPE",
    "PFS_ACP_DSD",
    "EXC_EXC_NAT",
    "EXC_EFF_DSD",
    sup_columns
  )

  # Cleaned snapshots: snapshot month, declared dates, commune
  month_expr <- "CAST(DTE_ANN_TRT * 100 + DTE_MOI_FIN AS INTEGER) * 100 + 1"
  rows <- tbl_oracle(conn, "DA_PRA_R") |>
    dplyr::mutate(
      nat = dplyr::coalesce(as.integer(EXC_EXC_NAT), 0L),
      month = dbplyr::sql(sql_yyyymmdd_to_date(conn, month_expr)),
      EXC_EFF_DSD = dbplyr::sql(sql_yyyymmdd_to_date(conn, "EXC_EFF_DSD")),
      PFS_ACP_DSD = dbplyr::sql(sql_yyyymmdd_to_date(conn, "PFS_ACP_DSD")),
      code_commune = paste0(substr(PFS_COD_POS, 1L, 2L), PFS_EXC_COM)
    )

  if (!is.null(specialty_filter)) {
    rows <- rows |> dplyr::filter(PFS_PRA_SPE %in% specialty_filter)
  }

  # Bounds per key (windows) then first snapshot of each key.
  # Windows rather than join: keeps NULL keys of pharmacies.
  rows |>
    dplyr::group_by(dplyr::across(dplyr::all_of(key))) |>
    dplyr::mutate(
      last_active = max(
        dplyr::if_else(nat != cessation_nat, month, NA),
        na.rm = TRUE
      ),
      last_seen = max(month, na.rm = TRUE),
      max_start = max(EXC_EFF_DSD, na.rm = TRUE),
      n_main_practices = dplyr::n_distinct(STA_PFS_NUM),
      rank = dplyr::row_number(month)
    ) |>
    dplyr::ungroup() |>
    dplyr::filter(rank == 1L) |>
    dplyr::transmute(
      dplyr::across(dplyr::all_of(c(key, source_cols))),
      main_practice = dplyr::if_else(
        dplyr::coalesce(STA_PFS_NUM == PFS_PFS_NUM, FALSE),
        1L,
        0L
      ),
      n_main_practices,
      first_seen = month,
      last_seen,
      end_date = dplyr::coalesce(last_active, max_start),
      end_declared = dplyr::if_else(is.na(last_active), 1L, 0L),
      code_commune
    )
}

#' SQL convertissant une expression 'YYYYMMDD' en date, NULL si invalide.
#' @param conn Connexion DBI.
#' @param expr Character. Expression SQL.
#' @return Character. Expression SQL.
#' @noRd
sql_yyyymmdd_to_date <- function(conn, expr) {
  if (inherits(conn, "OraConnection")) {
    return(glue::glue(
      "TO_DATE(TO_CHAR({expr}) DEFAULT NULL ON CONVERSION ERROR, 'YYYYMMDD')"
    ))
  }
  glue::glue("CAST(TRY_STRPTIME(CAST({expr} AS VARCHAR), '%Y%m%d') AS DATE)")
}
