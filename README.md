# Consumer Loan Portfolio Risk Analytics and Generative AI Operations

An end-to-end credit risk analytics, executive business intelligence, Generative AI evaluation, and automated delinquency monitoring framework analyzing **270,299 consumer loans (2012 to 2019)** representing **\$4.17B in funded volume**.

---

## Table of Contents

 1. [Business Problem and Objective](#business-problem-and-objective)
 2. [Executive Portfolio Snapshot](#executive-portfolio-snapshot)
 3. [Key Analytical Insights](#key-analytical-insights)
 4. [Strategic Recommendations](#strategic-recommendations)
 5. [Generative AI Integration and Validation](#generative-ai-integration-and-validation)
 6. [Automated Risk Watchlist Pipeline](#automated-risk-watchlist-pipeline)
 7. [Tools and Technologies](#tools-and-technologies)
 8. [Repository Architecture](#repository-architecture)
 9. [Dataset Setup and Execution Guide](#dataset-setup-and-execution-guide)
10. [Data Governance and Privacy](#data-governance-and-privacy)

---

## Business Problem and Objective

Consumer lending portfolios generate substantial interest income, yet headline repayment metrics often obscure underlying credit deterioration. With **63.06%** of this portfolio still marked as current, raw default ratios across all active accounts underestimate true credit risk.

The primary objectives of this project are to:

* Establish a rigorous, resolved-loan default methodology that isolates true credit loss from active loan volume.
* Identify the strongest structural drivers of principal loss across credit grades, borrower income bands, geographic subregions, and loan purposes.
* Benchmark and harden Generative AI workflows (risk triage, Text-to-SQL, and executive synthesis) against hallucinations and denominator errors.
* Deploy an automated Python pipeline that flags emerging delinquency exposure and delivers structured, auditable alerts for loan operations teams.

---

## Executive Portfolio Snapshot

| Metric | Portfolio Value | Definition / Scope |
| :--- | :--- | :--- |
| **Total Loan Volume** | 270,299 loans | Originations spanning 2012 to 2019 |
| **Total Funded Amount** | \$4.17 billion | Gross principal originated |
| **Current Loan Share** | 63.06% | Active loans excluded from resolved default denominator |
| **Resolved Bad-Loan Rate** | 18.96% | `(Charged Off + Default) / (Fully Paid + Charged Off + Default)` |
| **Total Principal Lost** | \$279.67 million | Sum of loan amounts for Charged Off and Default loans |
| **Estimated Net Interest Margin** | \$1.91 billion | Portfolio-level interest return estimate |
| **Average Interest Rate** | 13.08% | Mean contract interest rate across portfolio |
| **Average Payment-to-Income (PTI)** | 8.41% | Mean monthly installment relative to borrower income |

---

## Key Analytical Insights

* **Severe Credit Grade Concentration:** Default risk escalates steeply down the credit spectrum. Resolved bad-loan rates climb from **5.81% in Grade A** and **12.27% in Grade B** to **38.12% in Grade E**, **46.15% in Grade F**, and **48.14% in Grade G**.
* **Debt Consolidation Dominates Dollar Losses:** Loans originated for `debt_consolidation` account for **64.72% of total principal lost**, making it the single largest source of dollar exposure in the portfolio.
* **Small Business Carries Elevated Default Frequency:** While smaller in total volume, `small_business` loans record a **27.19% resolved bad-loan rate**, significantly above the 18.96% portfolio baseline.
* **Regional Risk and Pricing Disconnect:** Subregion default rates span a **4.80 percentage point gap**, ranging from **16.99% in the Mountain subregion** to **21.79% in East South Central**. However, average interest rates remain tightly compressed between **12.88% and 13.35%**, indicating that geographic pricing does not adequately compensate for regional default risk.
* **Income Band Vulnerability:** Borrowers in the `Under $45k` income band experience the highest structural default pressure at **22.41%**, particularly when combined with renting tenure or high interest rates.

---

## Strategic Recommendations

1. **Tighten Underwriting Guardrails on Subprime Grades:** Implement stricter loan-size caps and lower maximum payment-to-income (PTI) thresholds for Grades E through G to curb tail-risk principal losses.
2. **Recalibrate Regional and Purpose Pricing Spreads:** Widen risk-based interest rate spreads in higher-default subregions such as East South Central and re-evaluate underwriting terms for `small_business` applicants.
3. **Prioritize High-Exposure Delinquency Outreach:** Direct collections and hardship-restructuring teams toward late-stage accounts (`Late 31-120 days`) ranked by dollar exposure and `debt_consolidation` concentration rather than uniform queue order.

---

## Generative AI Integration and Validation

Rather than relying on unconstrained prompts, this repository documents a structured, three-tier evaluation methodology designed for enterprise reliability:

### Task A1: Loan Risk Explainer (v1 to v3)

* **Evaluation Scope:** Benchmarked across five anonymized records from `loans_clean.csv` representing `Fully Paid`, `Charged Off`, and `Late (31-120 days)` statuses.
* **Progression:** Moved from zero-shot baseline (`v1`, which fabricated external life events and contradicted realized charge-offs) to role plus portfolio benchmarks (`v2`), and finally to few-shot examples with a strict output schema (`v3`).
* **Result:** Eliminated hallucinations and standardized output into deterministic `Risk Level`, `Top 3 Reasons`, and `Recommended Action` fields ready for loan officer triage.

### Task A2: Text-to-SQL Validation (v1 to v3)

* **Evaluation Scope:** Tested automated SQL generation against three core business questions (overall bad-loan rate, grade risk vs. pricing, and top five states by principal lost).
* **Progression:** Fixed the common baseline denominator error in `v1` (dividing by all loans instead of resolved loans) by injecting exact metric definitions in `v2`, followed by `NULLIF` divide-by-zero protection, explicit rounding, and `HAVING COUNT(*) >= 500` sample-size filters in `v3`.

### Task A3: Executive Risk Synthesis

* **Evaluation Scope:** Generated a constrained 150-word Chief Risk Officer (CRO) summary using strictly aggregated portfolio metrics.
* **Validation:** Every numeric claim was audited line by line against portfolio benchmarks with a 100% pass rate and zero fabricated recovery figures.

---

## Automated Risk Watchlist Pipeline

The production script (`automation/risk_alert.py`) automates weekly risk surveillance and isolates generated artifacts into a dedicated output directory.

* **Flagging Logic:** Identifies all loans classified as `Late (31-120 days)` OR graded `E, F, or G` with `payment_to_income > 15%`.
* **Severity Tiering:** Assigns deterministic triage tiers (`1_CRITICAL_LATE_AND_HIGH_PTI`, `2_HIGH_LATE_31_120`, `3_ELEVATED_EG_PTI_15PLUS`) sorted by descending dollar exposure.
* **Generated Artifacts:**
  * `high_risk_watchlist.csv`: Prioritized, sortable account list for operations teams.
  * `risk_summary.txt`: Aggregated exposure breakdowns by state, grade, and status, plus a pre-formatted, privacy-safe LLM alert prompt.
  * `risk_by_state.png`: High-resolution horizontal bar chart visualizing the top ten states by amount at risk (`$M`).

---

## Tools and Technologies

* **Data Analysis and Automation:** Python 3.13 (`pandas`, `numpy`, `matplotlib`)
* **Database and Querying:** SQL (PostgreSQL / Standard SQL compatible)
* **Business Intelligence:** Power BI (6-page executive reporting suite)
* **Generative AI Engineering:** Prompt Engineering, Few-Shot Learning, Text-to-SQL Validation, Structured Output Design
* **Version Control and Engineering:** Git, GitHub, `.gitignore` data governance

---

## Repository Architecture

```text
Goldman-Sachs-Consumer-Finance-Analysis/
├── README.md
├── requirements.txt
├── .gitignore
├── gs-python-eda.ipynb
├── automation/
│   └── risk_alert.py
├── dashboards/
│   ├── Page1.png
│   ├── Page2.png
│   ├── Page3.png
│   ├── Page4.png
│   ├── Page5.png
│   └── Page6.png
├── docs/
│   ├── task_a1_prompt_engineering.docx
│   ├── task_a1_prompt_engineering.pdf
│   ├── five_strongest_risk_drivers.pdf
│   └── sql_queries_v3.sql
└── outputs/
    ├── risk_summary.txt
    └── risk_by_state.png
```

---

## Dataset Setup and Execution Guide

Because `loans_clean.csv` (100.86 MB) exceeds GitHub's 100.00 MB file size limit (`GH001`) and contains granular loan-level records, it is excluded from version control. Follow these steps to run the automation pipeline locally:

### 1. Place the Dataset

Copy your local copy of `loans_clean.csv` into the `automation/` folder:

```text
automation/loans_clean.csv
```

### 2. Install Dependencies

From the repository root directory, install the required Python libraries:

```bash
pip install -r requirements.txt
```

*(If you experience network timeouts while downloading large wheels, run: `pip install --default-timeout=120 --retries 5 -r requirements.txt`.)*

### 3. Run the Watchlist Script

Execute the script from the repository root. Outputs are written to the `outputs/` folder to keep the root directory clean:

```bash
python automation/risk_alert.py automation/loans_clean.csv outputs
```

*(Note: To run the script against a newer CSV stored in another directory without moving the file, replace the first argument with the full file path, for example: `D:\data\loans_clean.csv`.)*

### 4. Schedule Weekly Automation (Windows Task Scheduler)

To run this pipeline automatically every week:

1. Open **Windows Task Scheduler** and select **Create Basic Task**.
2. Set the trigger to **Weekly** (for example, Mondays at 08:00 AM).
3. Select **Start a program**, set the program to `python`, add arguments `automation/risk_alert.py automation/loans_clean.csv outputs`, and set **Start in** to your repository root folder.

---

## Data Governance and Privacy

* Raw customer-level datasets (`loans_clean.csv`) and personally identifiable information (PII) are strictly excluded via `.gitignore`.
* All Generative AI workflows operate exclusively on aggregated portfolio summaries or fully anonymized sample rows.
* Automated alert prompts exported in `risk_summary.txt` contain zero individual borrower records, ensuring safe ingestion by enterprise language models.
