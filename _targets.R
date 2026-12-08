library(targets)
library(tarchetypes)

tar_source("R")
tar_option_set(packages = c("readxl", "dplyr", "survival", "broom"))

list(
  # 01_eda.qmd
  tar_file_read(raw_eda, "disease.xlsx", read = readxl::read_excel(!!.x, sheet = "Sheet1"),
                description = "Sheet1 of disease.xlsx, read for the EDA report"),
  tar_target(d_eda, build_disease_eda(raw_eda),
             description = "EDA data: raw_eda with event/treatment/covariates recoded to labelled factors"),
  tar_target(fit_overall, fit_km_overall(d_eda),
             description = "Overall Kaplan-Meier curve (Surv(disease_days, event) ~ 1)"),
  tar_target(km_by_covariate, fit_km_by_covariate(d_eda),
             description = "Kaplan-Meier curves split by each of the 6 categorical covariates"),

  # 02_inference.qmd
  tar_file_read(raw, "disease.xlsx", read = readxl::read_excel(!!.x, sheet = "Sheet1"),
                description = "Sheet1 of disease.xlsx, read for the inference report"),
  tar_target(d, build_disease_inference(raw),
             description = "Inference data: raw with treatment/covariates recoded to labelled factors"),
  tar_target(fit_tx, fit_km_treatment(d),
             description = "Kaplan-Meier curve by treatment group"),
  tar_target(covariates, c("treatment_f", "csex_f", "m_edu_f", "anc_f", "m_occu_f",
                            "residence_f", "age_marr", "income", "morbi_day"),
             description = "Names of the covariates screened in the univariate Cox models"),
  tar_target(uni, univariate_cox(d, covariates),
             description = "Univariate Cox hazard ratios, one model per covariate"),
  tar_target(cox_full, fit_cox_full(d),
             description = "Multivariable Cox PH model with all covariates"),
  tar_target(zph, check_cox_zph(cox_full),
             description = "Proportional-hazards check (cox.zph) on the multivariable model"),

  # Rendered reports (copies that read the Targets above via tar_read())
  tar_quarto(report_eda, "01_eda_targets.qmd",
             description = "Rendered EDA report (HTML)"),
  tar_quarto(report_inference, "02_inference_targets.qmd",
             description = "Rendered inference report (HTML)")
)
