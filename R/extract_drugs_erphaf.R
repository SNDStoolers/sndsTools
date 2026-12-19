# nolint start
#' Extraction des délivrances de médicaments.
#'
#' @description Cette fonction permet
#' d'extraire les délivrances de médicaments par code ATC ou par code CIP13.
#' Les délivrances dont les dates `EXE_SOI_DTD` sont comprises entre
#' `start_date` et `end_date` (incluses) sont extraites.
#'
#' @details Le décalage de remontée des données est pris en compte en récupérant
#' également les délivrances dont les dates `FLX_DIS_DTD` sont comprises dans
#' les `dis_dtd_lag_months` mois suivant end_date.
#'
#' Si `atc_cod_starts_with` ou `cip13_codes` sont fournies, seules les
#' délivrances de médicaments dont le code ATC commence par l'un des éléments de
#' `atc_cod_starts_with` OU dont le code CIP13 est dans `cip13_codes` sont
#' extraites. Dans le cas ou aucun des filtres n'est renseigné, les délivrances
#' pour tous les codes ATC et CIP13 sont extraites. Si l'un des filtres est
#' `NULL`, mais pas l'autre, seul les délivrances pour le filtre non `NULL` sont
#' extraites.
#'
#' Si `patients_ids_filter` est fourni, seules les délivrances de médicaments
#' pour les patients dont les identifiants sont dans `patients_ids_filter` sont
#' extraites. Dans le cas contraire, les délivrances de tous les patients sont
#' extraites.

#' Pour être à flux constant sur l'ensemble des années, il faut utiliser
#' `dis_dtd_lag_months` = 27 Cela rallonge le temps d'extraction alors que
#' l'impact sur l'extraction est minime car [la Cnam estime que 99 % des soins
#' sont remontés à 6
#' mois](https://documentation-snds.health-data-hub.fr/snds/formation_snds/initiation/schema_relationnel_snds.html#_3-3-dcir),
#' c'est-à-dire pour dis_dtd_lag_months = 6.
#'
#' @param conn DBI connection. Une connexion à la base de données
#'   Oracle.
#' @param start_date Date. La date de début de la période
#'   des délivrances des médicaments à extraire.
#' @param end_date Date. La date de fin de la période
#'   des délivrances des médicaments à extraire.
#' @param atc_cod_starts_with_filter Character vector (Optionnel). Les codes ATC
#'   par lesquels les délivrances de médicaments à extraire
#'   doivent commencer. Défaut à NULL.
#' @param cip13_cod_filter Character vector (Optionnel). Les codes CIP des
#'   délivrances de médicaments à extraire en complément des codes ATC. Défaut à
#' NULL.
#' @param patients_ids_filter data.frame (Optionnel). Un data.frame contenant
#'   les paires d'identifiants des patients pour lesquels les délivrances de
#'   médicaments doivent être extraites. Les colonnes de ce data.frame doivent
#'   être "BEN_IDT_ANO" et "BEN_NIR_PSA". Les "BEN_NIR_PSA" doivent être tous
#'   les "BEN_NIR_PSA" associés aux "BEN_IDT_ANO" fournis. Défaut à NULL.
#' @param dis_dtd_lag_months Integer (Optionnel). Le nombre maximum de mois de
#'   décalage de FLX_DIS_DTD par rapport à EXE_SOI DTD pris en compte pour
#'   récupérer les délivrances de médicaments. Défaut à 6 mois.
#' @param sup_columns Character vector (Optionnel). Les colonnes supplémentaires
#'  à ajouter à la table de sortie. Défaut à NULL, donc aucune colonne ajoutée.
#' @return Retourne une lazy table contenant les
#'   délivrances de médicaments. Les colonnes de la table de sortie sont :
#'   - BEN_NIR_PSA : Colonne présente uniquement si les identifiants
#'   patients (`patients_ids_filter`) ne sont pas fournis. Identifiant SNDS,
#'   aussi appelé pseudo-NIR.
#'   - BEN_IDT_ANO : Colonne présente uniquement si les identifiants
#'   patients (`patients_ids_filter`) sont fournis. Numéro d’inscription
#'   au répertoire (NIR) anonymisé.
#'   - EXE_SOI_DTD : Date de la délivrance
#'  - FLX_DIS_DTD : Date de flux
#'   - PHA_ACT_QSN : Quantité délivrée
#'   - PHA_ATC_CLA : Code ATC du médicament délivré
#'   - PHA_PRS_C13 : Code CIP du médicament délivré (nom dans la table
#'    ER_PHA_F : PHA_PRS_C13, nom dans la table IR_PHA_R : PHA_CIP_C13)
#'   - PSP_SPE_COD : Code de spécialité du professionnel de soin prescripteur
#'   (voir nomenclature IR_SPE_V)
#'  - Les colonnes supplémentaires spécifiées dans `sup_columns` si fournies.
#'
#' @examples
#' \dontrun{
#' start_date <- as.Date("2010-01-01")
#' end_date <- as.Date("2010-01-03")
#' atc_cod_starts_with <- c("N04A")
#' conn <- connect_oracle()
#'
#' dispenses <- extract_drugs_erphaf(
#'   conn = conn,
#'   start_date = start_date,
#'   end_date = end_date,
#'   atc_cod_starts_with = atc_cod_starts_with
#' )
#' }
#' @export
#' @family extract
# nolint end
extract_drugs_erphaf <- function(
  conn,
  start_date,
  end_date,
  atc_cod_starts_with_filter = NULL,
  cip13_cod_filter = NULL,
  patients_ids_filter = NULL,
  dis_dtd_lag_months = 6,
  sup_columns = NULL
) {
  stopifnot(
    inherits(conn, "DBIConnection"),
    !is.null(start_date),
    !is.null(end_date),
    inherits(start_date, "Date"),
    inherits(end_date, "Date"),
    start_date <= end_date
  )

  timestamp <- format(Sys.time(), "%Y%m%d_%H%M%S")

  if (!is.null(patients_ids_filter)) {
    stopifnot(
      identical(
        names(patients_ids_filter),
        c("BEN_IDT_ANO", "BEN_NIR_PSA", "BEN_RNG_GEM")
      ),
      !anyDuplicated(patients_ids_filter)
    )
    patients_ids_table_name <- glue::glue("TMP_PATIENTS_IDS_{timestamp}")
    DBI::dbWriteTable(
      conn,
      patients_ids_table_name,
      patients_ids_filter,
      temporary = TRUE,
      overwrite = TRUE
    )
  }
  # TODO: Extract as a utils.
  dis_dtd_end_date <-
    end_date |>
    lubridate::add_with_rollback(months(dis_dtd_lag_months)) |>
    lubridate::floor_date("months")

  start_year <- lubridate::year(start_date)
  end_year <- lubridate::year(dis_dtd_end_date)

  formatted_start_date <- format(start_date, "%Y-%m-%d")
  formatted_end_date <- format(end_date, "%Y-%m-%d")
  formatted_dis_dtd_end_date <- format(dis_dtd_end_date, "%Y-%m-%d")

  first_non_archived_year <- get_first_non_archived_year(conn)
  # For archived years, flx distrib for exec in dec. in year Y are in jan/feb of year Y+1 cf. https://github.com/SNDStoolers/sndsTools/issues/82 # nolint
  # TODO: we need to add a test for this special case.
  if (start_year <= first_non_archived_year) {
    dis_dtd_end_date <- max(
      dis_dtd_end_date,
      end_date |>
        lubridate::add_with_rollback(months(dis_dtd_lag_months + 2)) |>
        lubridate::floor_date("months")
    )
  }

  if (!is.null(atc_cod_starts_with_filter)) {
    logger::log_info(
      glue::glue(
        "Extracting drug dispenses with ATC codes starting with {paste(atc_cod_starts_with_filter, collapse = ' or ')}" # nolint
      )
    )
  } else {
    logger::log_info("Extracting drug dispenses for all ATC codes")
  }

  if (!is.null(cip13_cod_filter)) {
    logger::log_info(
      glue::glue(
        "Extracting drug dispenses with CIP13 codes {paste(cip13_cod_filter, collapse = ' or ')}" # nolint
      )
    )
  } else {
    logger::log_info("Extracting drug dispenses for all CIP13 codes")
  }

  # save the IR_PHA_R table in oracle for further filtering
  ir_pha_r <- tbl_oracle(conn, "IR_PHA_R")

  if (!is.null(atc_cod_starts_with_filter)) {
    starts_with_conditions <- vapply(
      atc_cod_starts_with_filter,
      function(code) {
        glue::glue("PHA_ATC_CLA LIKE '{code}%'")
      },
      character(1)
    )
    atc_conditions <- paste(starts_with_conditions, collapse = " OR ")
    atc_conditions <- glue::glue("({atc_conditions})")
  }

  if (!is.null(cip13_cod_filter)) {
    cip13_conditions <- glue::glue(
      "PHA_CIP_C13 IN ({paste(cip13_cod_filter, collapse = ',')})"
    )
  }
  if (!is.null(atc_cod_starts_with_filter) && !is.null(cip13_cod_filter)) {
    drug_filter <- atc_conditions + " OR " + cip13_conditions
  } else if (
    !is.null(cip13_cod_filter) && is.null(atc_cod_starts_with_filter)
  ) {
    drug_filter <- cip13_conditions
  } else if (
    !is.null(atc_cod_starts_with_filter) &&
      is.null(cip13_cod_filter)
  ) {
    drug_filter <- atc_conditions
  } else {
    drug_filter <- NULL
  }
  logger::log_info(glue::glue("Filtre codes médicaments :\n{drug_filter}"))

  ir_pha_cols <- colnames(ir_pha_r)
  ir_pha_needed_cols <- c("PHA_CIP_C13", "PHA_ATC_CLA")
  for (col in sup_columns) {
    if (col %in% ir_pha_cols) {
      ir_pha_needed_cols <- c(ir_pha_needed_cols, col)
    }
  }
  ir_pha_filtered <- ir_pha_r |>
    dplyr::select(
      dplyr::all_of(ir_pha_needed_cols)
    )

  if (!is.null(drug_filter)) {
    ir_pha_filtered_table <- ir_pha_filtered |>
      dplyr::filter(dbplyr::sql(drug_filter)) |>
      dplyr::distinct()
  } else {
    # we still need PHA_ATC_CLA for the final extraction
    ir_pha_filtered_table <- ir_pha_filtered |>
      dplyr::distinct()
  }

  # concatenate all archived years
  if (start_year <= first_non_archived_year) {
    er_prs_f <- purrr::map(
      start_year:min(end_year, first_non_archived_year - 1),
      function(year) {
        tbl_oracle(conn, glue::glue("ER_PRS_F_{year}"))
      }
    ) |>
      purrr::reduce(dplyr::union_all) |>
      dplyr::union_all(
        tbl_oracle(conn, "ER_PRS_F")
      )

    er_pha_f <- purrr::map(
      start_year:min(end_year, first_non_archived_year - 1),
      function(year) {
        tbl_oracle(conn, glue::glue("ER_PHA_F_{year}"))
      }
    ) |>
      purrr::reduce(dplyr::union_all) |>
      dplyr::union_all(
        tbl_oracle(conn, "ER_PHA_F")
      )

    er_ete_f <- purrr::map(
      start_year:min(end_year, first_non_archived_year - 1),
      function(year) {
        tbl_oracle(conn, glue::glue("ER_ETE_F_{year}"))
      }
    ) |>
      purrr::reduce(dplyr::union_all) |>
      dplyr::union_all(
        tbl_oracle(conn, "ER_ETE_F")
      )
  } else {
    er_prs_f <- tbl_oracle(conn, "ER_PRS_F")
    er_pha_f <- tbl_oracle(conn, "ER_PHA_F")
    er_ete_f <- tbl_oracle(conn, "ER_ETE_F")
  }
  # TODO: might not be useful (to test on portal).
  # Projection avant les jointures : sinon Oracle traîne les ~50 colonnes de
  # chaque table du DCIR à travers les trois jointures puis le DISTINCT final.
  keep_cols <- function(tbl, needed) {
    dplyr::select(tbl, dplyr::any_of(c(needed, sup_columns)))
  }

  er_prs_f <- keep_cols(
    er_prs_f,
    c(
      COLS_DCIR_JOIN_KEY,
      "BEN_NIR_PSA",
      "BEN_RNG_GEM",
      "EXE_SOI_DTD",
      "PSP_SPE_COD",
      "DPN_QLF"
    )
  )
  er_pha_f <- keep_cols(
    er_pha_f,
    c(COLS_DCIR_JOIN_KEY, "PHA_PRS_C13", "PHA_ACT_QSN")
  )
  er_ete_f <- keep_cols(er_ete_f, c(COLS_DCIR_JOIN_KEY, "ETE_IND_TAA"))

  # Flux date filters (FLX_DIS_DTD is an index in DCIR tables)
  dis_dtd_condition <- glue::glue(
    "FLX_DIS_DTD >= DATE '{formatted_start_date}' AND FLX_DIS_DTD <= DATE '{formatted_dis_dtd_end_date}'" # nolint
  )
  er_prs_f_flx_filtered <- er_prs_f |>
    dplyr::filter(dbplyr::sql(dis_dtd_condition))
  er_pha_f_flx_filtered <- er_pha_f |>
    dplyr::filter(dbplyr::sql(dis_dtd_condition))
  er_ete_f_flx_filtered <- er_ete_f |>
    dplyr::filter(dbplyr::sql(dis_dtd_condition))

  soi_dtd_condition <- glue::glue(
    "EXE_SOI_DTD >= DATE '{formatted_start_date}' AND EXE_SOI_DTD <= DATE '{formatted_end_date}'" # nolint
  )
  er_prs_f_dtd_filtered <- er_prs_f_flx_filtered |>
    dplyr::filter(
      dbplyr::sql(soi_dtd_condition),
      DPN_QLF != 71L
    )
  ir_pha_cols_not_in_er_pha <- setdiff(
    colnames(ir_pha_filtered_table),
    colnames(er_pha_f)
  )
  er_pha_drug_filtered <- er_pha_f_flx_filtered |>
    dplyr::inner_join(
      ir_pha_filtered_table |>
        dplyr::select(dplyr::all_of(ir_pha_cols_not_in_er_pha)),
      by = c("PHA_PRS_C13" = "PHA_CIP_C13")
    )
  prs_pha_joined <- er_prs_f_dtd_filtered |>
    dplyr::inner_join(er_pha_drug_filtered, by = COLS_DCIR_JOIN_KEY)

  # ER_ETE_F porte plusieurs lignes par prestation : un left_join dupliquerait
  # les délivrances et imposerait un DISTINCT bloquant sur le résultat des trois
  # jointures. L'anti_join sur les seules clés en T2A, déjà comptées dans le
  # PMSI, donne le même filtre sans fan-out.
  er_ete_f_taa <- er_ete_f_flx_filtered |>
    dplyr::filter(ETE_IND_TAA == 1L) |>
    dplyr::select(dplyr::all_of(COLS_DCIR_JOIN_KEY)) |>
    dplyr::distinct()

  query <- prs_pha_joined |>
    dplyr::anti_join(er_ete_f_taa, by = COLS_DCIR_JOIN_KEY)

  cols_to_select <- c(
    "EXE_SOI_DTD",
    "FLX_DIS_DTD",
    "PHA_ACT_QSN",
    "PHA_ATC_CLA",
    "PHA_PRS_C13",
    "PSP_SPE_COD",
    "BEN_RNG_GEM"
  )
  if (!is.null(sup_columns)) {
    cols_to_select <- c(cols_to_select, sup_columns)
  }

  result <- query |>
    dplyr::select(BEN_NIR_PSA, dplyr::all_of(cols_to_select)) |>
    dplyr::distinct()

  # TODO : lien patients_ids_filter pourrait être extrait en utils
  if (!is.null(patients_ids_filter)) {
    patients_ids_table <- dplyr::tbl(conn, patients_ids_table_name)
    patients_ids_table <- patients_ids_table |>
      dplyr::select(BEN_IDT_ANO, BEN_NIR_PSA, BEN_RNG_GEM) |>
      dplyr::distinct()

    result <- result |>
      dplyr::inner_join(
        patients_ids_table,
        by = c("BEN_NIR_PSA", "BEN_RNG_GEM")
      ) |>
      dplyr::select(BEN_IDT_ANO, dplyr::all_of(cols_to_select)) |>
      dplyr::distinct()
  }

  result
}
