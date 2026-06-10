.DEFAULT_GOAL := help
R := Rscript --vanilla

.PHONY: help deps demo test coverage lint style docs validate docker docker-size clean

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

deps: ## Restore the renv-locked dependency library
	$(R) -e 'if (!requireNamespace("renv", quietly=TRUE)) install.packages("renv"); renv::restore(prompt = FALSE)'

demo: ## Cache pharmaverseadam demo data and launch the app locally
	$(R) -e 'source("data/demo/make_demo_data.R")'
	$(R) -e 'shiny::runApp("app.R", port = 3838, launch.browser = TRUE)'

test: ## Run the testthat unit suite (modules + internal package)
	$(R) -e 'options(box.path = getwd()); testthat::test_dir("tests/testthat", stop_on_failure = TRUE)'
	$(R) -e 'testthat::test_local("triallens")'

coverage: ## Compute coverage of app/logic and fail under 85%
	$(R) -e 'source("tests/coverage.R")'

e2e: ## Run the shinytest2 end-to-end suite
	$(R) -e 'shinytest2::test_app(".")'

lint: ## Lint the codebase (tidyverse style)
	$(R) -e 'lintr::lint_dir("app"); lintr::lint_dir("tests")'

style: ## Auto-format with styler
	$(R) -e 'styler::style_dir("app"); styler::style_dir("tests")'

docs: ## Render the Quarto documentation site
	quarto render docs

validate: ## Render the validation summary report
	quarto render validation/validation_summary.qmd

docker: ## Build the production Docker image
	docker build -f deploy/Dockerfile -t triallens:latest .

docker-size: docker ## Build and assert image size < 2.5 GB
	@$(R) -e 'sz <- as.numeric(system2("docker", c("image","inspect","triallens:latest","--format","{{.Size}}"), stdout=TRUE)); gb <- sz/1e9; cat(sprintf("Image size: %.2f GB\n", gb)); if (gb >= 2.5) quit(status = 1)'

clean: ## Remove build artifacts and logs
	rm -rf docs/_site docs/.quarto covr_report logs/*.jsonl
