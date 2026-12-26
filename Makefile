# check package
check:
	Rscript -e 'devtools::check(error_on="error")'
# Build the package website
site: schema
	Rscript -e 'roxygen2::roxygenise()'
	Rscript -e 'pkgdown::clean_site();devtools::load_all();pkgdown::build_site()'
# Build the package website (only modified files are rebuilt)
site-lazy: schema
	Rscript -e 'pkgdown::build_site(lazy = TRUE)'
# Build one vignette: usage make vignette FILE=vignettes/01-setup.Rmd
vignette:
	Rscript -e 'devtools::load_all();devtools::build_rmd("${FILE}")'
# Render the README schema, only if its source changed (requires webshot2 and Chrome)
schema: man/figures/schema.png
man/figures/schema.png: man/figures/schema.mmd tools/render_schema.R
	Rscript tools/render_schema.R
# install the package
install:
	Rscript -e 'devtools::install(upgrade=FALSE)'
# Build the package documentation
docs-r:
	Rscript -e 'pkgload::load_all();devtools::document()'
# Build the package sources as .tar.gz
build:
	Rscript -e 'devtools::install(upgrade=FALSE);devtools::build()'
	mv ../sndsTools_* .
# Lint the package
lint:
	Rscript -e 'lintr::lint_package()'
# Lint a file: usage make lint-file FILE=R/01-setup.R
lint-file:
	Rscript -e 'lintr::lint("${FILE}")'
# Style the package
style:
	air format .
# Style a file: usage make style-file FILE=R/01-setup.R
style-file:
	air format ${FILE}
# Test the package
test:
	Rscript -e 'devtools::test()'
# Auto-test (only code or tests that change)
autotest:
	Rscript -e 'devtools::load_all();testthat::auto_test(code_path = "R/", test_path = "tests/testthat/")'
# Test a single file : usage make test-file FILE=tests/testthat/test-01-setup.R
test-file:
	Rscript -e 'devtools::load_all();testthat::test_file("${FILE}")'
# Move binary to the right place
mv-binary:
	Rscript -e 'file.copy(from="~/Citrix_documents/IMPORT/sndsTools_0.0.0.1.tar.gz", to="~/sasdata1/prg/", overwrite = TRUE)'
# Concatenate all R functions into a single file to move into the CNAM server
concat:
	cat R/* > sndsTools.R
# Publish a new version using the version from DESCRIPTION
release:
	@VERSION=$$(sed -n 's/^Version: //p' DESCRIPTION); \
	git tag -a "v$$VERSION" -m "Release version $$VERSION" && \
	git push origin "v$$VERSION"
