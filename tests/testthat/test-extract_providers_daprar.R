test_that("extract_providers_daprar works on synthetic schema", {
  conn <- connect_synthetic_snds()
  on.exit(DBI::dbDisconnect(conn, shutdown = TRUE), add = TRUE)

  providers <- extract_providers_daprar(conn) |> dplyr::collect()

  n_keys <- dplyr::tbl(conn, "DA_PRA_R") |>
    dplyr::distinct(PFS_PFS_NUM, IPP_SEX_COD, IPP_ANN_NAI) |>
    dplyr::count() |>
    dplyr::pull(n)
  expect_equal(nrow(providers), n_keys)
  expect_s3_class(providers$first_seen, "Date")
})

test_that("extract_providers_daprar computes bounds per key", {
  conn <- connect_synthetic_snds()
  on.exit(DBI::dbDisconnect(conn, shutdown = TRUE), add = TRUE)

  # Fixture derived from the synthetic DA_PRA_R: 3 keys, controlled snapshots.
  # A: active 2 months, ceases on 3rd, main practice changes.
  # B: only cessations -> declared end.
  # C: pharmacy, empty sex and birth year, invalid declared date.
  synth <- dplyr::tbl(conn, "DA_PRA_R") |> dplyr::collect()
  row_a <- synth[1, ]
  row_b <- synth[2, ]
  row_c <- synth[3, ] |> dplyr::mutate(IPP_SEX_COD = NA, IPP_ANN_NAI = NA)
  id_a <- row_a$PFS_PFS_NUM
  id_b <- row_b$PFS_PFS_NUM
  id_c <- row_c$PFS_PFS_NUM

  # Overwrite temporal fields to build the scenarios.
  snapshot <- function(row, yyyymm, nat, eff_dsd, sta_pfs_num, spe) {
    row |>
      dplyr::mutate(
        DTE_ANN_TRT = as.integer(substr(yyyymm, 1L, 4L)),
        DTE_MOI_FIN = as.integer(substr(yyyymm, 5L, 6L)),
        EXC_EXC_NAT = nat,
        EXC_EFF_DSD = eff_dsd,
        STA_PFS_NUM = sta_pfs_num,
        PFS_PRA_SPE = spe
      )
  }

  fake_da_pra_r <- dplyr::bind_rows(
    snapshot(row_a, "202001", 0L, "20150101", id_a, 1L),
    snapshot(row_a, "202002", 0L, "20150101", "X", 1L),
    snapshot(row_a, "202003", 7L, "20200315", "X", 1L),
    snapshot(row_b, "202001", 7L, "20191231", id_b, 22L),
    snapshot(row_b, "202002", 7L, "20191231", id_b, 22L),
    snapshot(row_c, "202105", NA, "bad", id_c, 50L)
  )
  DBI::dbWriteTable(conn, "DA_PRA_R", fake_da_pra_r, overwrite = TRUE)

  providers <- extract_providers_daprar(conn) |> dplyr::collect()
  # Reorder rows to scenario order (A, B, C).
  providers <- providers[match(c(id_a, id_b, id_c), providers$PFS_PFS_NUM), ]

  expect_equal(providers$PFS_PFS_NUM, c(id_a, id_b, id_c))
  # A: main practice then X -> 2 distinct; B and C: single main practice.
  expect_equal(providers$n_main_practices, c(2L, 1L, 1L))
  expect_equal(providers$main_practice, c(1L, 1L, 1L))
  expect_equal(
    providers$first_seen,
    as.Date(c("2020-01-01", "2020-01-01", "2021-05-01"))
  )
  expect_equal(
    providers$last_seen,
    as.Date(c("2020-03-01", "2020-02-01", "2021-05-01"))
  )
  expect_equal(
    providers$end_date,
    as.Date(c("2020-02-01", "2019-12-31", "2021-05-01"))
  )
  expect_equal(providers$end_declared, c(0L, 1L, 0L))
  expect_equal(providers$EXC_EFF_DSD, as.Date(c("2015-01-01", "2019-12-31", NA)))
  expect_equal(
    providers$code_commune,
    paste0(
      substr(c(row_a$PFS_COD_POS, row_b$PFS_COD_POS, row_c$PFS_COD_POS), 1L, 2L),
      c(row_a$PFS_EXC_COM, row_b$PFS_EXC_COM, row_c$PFS_EXC_COM)
    )
  )

  # Specialty filter
  expect_equal(
    extract_providers_daprar(conn, specialty_filter = 22) |> dplyr::count() |> dplyr::pull(n),
    1
  )

  # Extra source columns
  with_sup <- extract_providers_daprar(conn, sup_columns = "PFS_COD_POS") |>
    dplyr::collect()
  with_sup <- with_sup[match(c(id_a, id_b, id_c), with_sup$PFS_PFS_NUM), ]
  expect_equal(
    with_sup$PFS_COD_POS,
    c(row_a$PFS_COD_POS, row_b$PFS_COD_POS, row_c$PFS_COD_POS)
  )
})
