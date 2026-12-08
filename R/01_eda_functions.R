build_disease_eda <- function(raw) {
  raw |>
    mutate(
      event_f     = factor(event, levels = c(0, 1), labels = c("Censored", "Recovered")),
      treatment_f = factor(treatment, levels = c(0, 1), labels = c("No treatment", "Treatment")),
      csex_f      = factor(csex, levels = c(1, 2), labels = c("Male", "Female")),
      m_edu_f     = factor(m_edu, levels = c(1, 2), labels = c("Completed", "Not completed")),
      anc_f       = factor(anc, levels = c(1, 2), labels = c("At least 4 ANC", "Less than 4 ANC")),
      m_occu_f    = factor(m_occu, levels = c(1, 2), labels = c("Working", "Not working")),
      residence_f = factor(residence, levels = c(1, 2), labels = c("Urban", "Rural"))
    )
}

fit_km_overall <- function(d) {
  survfit(Surv(disease_days, event) ~ 1, data = d)
}

fit_km_by_covariate <- function(d) {
  covariates <- c("treatment_f", "csex_f", "m_edu_f", "anc_f", "m_occu_f", "residence_f")
  fits <- lapply(covariates, function(v) {
    survfit(as.formula(paste("Surv(disease_days, event) ~", v)), data = d)
  })
  names(fits) <- covariates
  fits
}
