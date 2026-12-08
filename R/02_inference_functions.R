build_disease_inference <- function(raw) {
  raw |>
    mutate(
      treatment_f = factor(treatment, levels = c(0, 1), labels = c("No treatment", "Treatment")),
      csex_f      = factor(csex, levels = c(1, 2), labels = c("Male", "Female")),
      m_edu_f     = factor(m_edu, levels = c(1, 2), labels = c("Completed", "Not completed")),
      anc_f       = factor(anc, levels = c(1, 2), labels = c("At least 4 ANC", "Less than 4 ANC")),
      m_occu_f    = factor(m_occu, levels = c(1, 2), labels = c("Working", "Not working")),
      residence_f = factor(residence, levels = c(1, 2), labels = c("Urban", "Rural"))
    )
}

fit_km_treatment <- function(d) {
  survfit(Surv(disease_days, event) ~ treatment_f, data = d)
}

univariate_cox <- function(d, covariates) {
  lapply(covariates, function(v) {
    f <- as.formula(paste("Surv(disease_days, event) ~", v))
    tidy(coxph(f, data = d), exponentiate = TRUE, conf.int = TRUE) |>
      mutate(covariate = v, .before = 1)
  }) |> bind_rows()
}

fit_cox_full <- function(d) {
  coxph(
    Surv(disease_days, event) ~ treatment_f + csex_f + m_edu_f + anc_f +
      m_occu_f + residence_f + age_marr + income + morbi_day,
    data = d
  )
}

check_cox_zph <- function(cox_full) {
  cox.zph(cox_full)
}
