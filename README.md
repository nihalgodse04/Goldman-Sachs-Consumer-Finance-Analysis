# Loan Portfolio Risk Analytics & Generative AI Operations

End-to-end loan portfolio risk reporting, executive documentation, prompt engineering evaluation, and automated watchlist generation covering **270,299 loans (2012–2019)**, **$4.17B funded**, an **18.96% resolved bad-loan rate**, and **$279.67M in principal lost**[cite: 1, 2, 3, 4, 5, 6].

## Key Highlights
- **6-Page Power BI Executive Suite:** Portfolio overview, customer/income risk, geographic pricing gaps, loan purpose growth, grade/term deep dive, and executive recommendations[cite: 1, 2, 3, 4, 5, 6].
- **Prompt Engineering (Task A1–A3):** Progressive evaluation (`v1` zero-shot, `v2` role + context, `v3` few-shot + structured output) on anonymized loan records, validated Text-to-SQL (`v1`–`v3`), and a fact-checked 150-word CRO summary.
- **Automated Risk Watchlist (`automation/risk_alert.py`):** Flags `Late (31-120 days)` loans and Grade `E–G` loans with `PTI > 15%`, exports sorted watchlists, builds an LLM alert prompt, and renders `risk_by_state.png`[cite: 8, 9].

## Data Governance & Privacy
- Raw customer-level files (`loans_clean.csv`) and identifier columns are excluded from version control.
- LLM prompts use only aggregated metrics or anonymized sample attributes.

## Quick Start
```bash
pip install -r requirements.txt
python automation/risk_alert.py path/to/loans_clean.csv outputs
```

## Dataset Setup for Automation

`loans_clean.csv` (100.86 MB) is excluded from GitHub due to the 100 MB file size limit (`GH001`) and data governance rules. Place your local copy inside the `automation/` folder before running the pipeline:

1. Copy `loans_clean.csv` into `automation/loans_clean.csv`.
2. Install dependencies:
   ```bash
   pip install -r requirements.txt
