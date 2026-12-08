library(targets)
library(tarchetypes)

tar_source("R")
tar_option_set(packages = c("readxl", "dplyr", "survival", "broom"))

list(
  # 01_eda.qmd
  tar_file_read(raw_eda, "disease.xlsx", read = readxl::read_excel(!!.x, sheet = "Sheet1")),
  tar_target(d_eda, build_disease_eda(raw_eda)),
  tar_target(fit_overall, fit_km_overall(d_eda)),
  tar_target(km_by_covariate, fit_km_by_covariate(d_eda)),

  # 02_inference.qmd
  tar_file_read(raw, "disease.xlsx", read = readxl::read_excel(!!.x, sheet = "Sheet1")),
  tar_target(d, build_disease_inference(raw)),
  tar_target(fit_tx, fit_km_treatment(d)),
  tar_target(covariates, c("treatment_f", "csex_f", "m_edu_f", "anc_f", "m_occu_f",
                            "residence_f", "age_marr", "income", "morbi_day")),
  tar_target(uni, univariate_cox(d, covariates)),
  tar_target(cox_full, fit_cox_full(d)),
  tar_target(zph, check_cox_zph(cox_full)),

  # Rendered reports (copies that read the Targets above via tar_read())
  tar_quarto(report_eda, "01_eda_targets.qmd"),
  tar_quarto(report_inference, "02_inference_targets.qmd")
)
