import sys
from pathlib import Path
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt


def main():
    input_path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("loans_clean.csv")
    output_dir = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("risk_alert_output")

    if not input_path.exists():
        raise FileNotFoundError(f"Could not find input file: {input_path}")

    output_dir.mkdir(parents=True, exist_ok=True)

    df = pd.read_csv(input_path)

    # Normalize PTI to decimal if stored as percentage (e.g., 15.5 vs 0.155)
    pti = pd.to_numeric(df["payment_to_income"], errors="coerce")
    if pti.dropna().median() > 1:
        pti = pti / 100.0
    df["_pti_dec"] = pti

    # Standardize numeric loan amount
    df["_amount_at_risk"] = pd.to_numeric(df["loan_amount"], errors="coerce").fillna(0.0)

    # High-risk rule: Late 31-120 OR Grade E-G with PTI > 15%
    is_late = df["loan_status"].astype(str).str.contains(
        "Late.*31-120", case=False, regex=True, na=False
    )
    is_subprime_high_pti = df["grade"].isin(["E", "F", "G"]) & (df["_pti_dec"] > 0.15)
    watchlist = df[is_late | is_subprime_high_pti].copy()

    # Severity label and sort order
    watchlist["severity"] = np.select(
        [
            is_late.loc[watchlist.index] & is_subprime_high_pti.loc[watchlist.index],
            is_late.loc[watchlist.index],
            is_subprime_high_pti.loc[watchlist.index],
        ],
        [
            "1_CRITICAL_LATE_AND_HIGH_PTI",
            "2_HIGH_LATE_31_120",
            "3_ELEVATED_EG_PTI_15PLUS",
        ],
        default="4_OTHER",
    )
    watchlist["amount_at_risk"] = watchlist["_amount_at_risk"]
    watchlist = watchlist.sort_values(
        by=["severity", "amount_at_risk"], ascending=[True, False]
    )

    # Drop helper columns before export
    export_cols = [c for c in watchlist.columns if not c.startswith("_")]
    watchlist_path = output_dir / "high_risk_watchlist.csv"
    watchlist[export_cols].to_csv(watchlist_path, index=False)

    # Aggregations
    by_state = (
        watchlist.groupby("state", dropna=False)
        .agg(
            loan_count=("amount_at_risk", "size"),
            amount_at_risk=("amount_at_risk", "sum"),
        )
        .sort_values("amount_at_risk", ascending=False)
    )
    by_grade = (
        watchlist.groupby("grade", dropna=False)
        .agg(
            loan_count=("amount_at_risk", "size"),
            amount_at_risk=("amount_at_risk", "sum"),
        )
        .sort_values("amount_at_risk", ascending=False)
    )
    by_status = (
        watchlist.groupby("loan_status", dropna=False)
        .agg(
            loan_count=("amount_at_risk", "size"),
            amount_at_risk=("amount_at_risk", "sum"),
        )
        .sort_values("amount_at_risk", ascending=False)
    )

    total_loans = len(watchlist)
    total_amount = watchlist["amount_at_risk"].sum()

    # Write risk_summary.txt with ready-to-paste LLM prompt
    top_states_text = by_state.head(10).to_string(
        formatters={"amount_at_risk": "${:,.0f}".format}
    )
    lines = [
        "=== HIGH-RISK LOAN WATCHLIST SUMMARY ===",
        f"Source File: {input_path.name}",
        f"Total Flagged Loans: {total_loans:,}",
        f"Total Amount at Risk: ${total_amount:,.2f}",
        "",
        "--- Top 10 States by Amount at Risk ---",
        top_states_text,
        "",
        "--- Breakdown by Grade ---",
        by_grade.to_string(formatters={"amount_at_risk": "${:,.0f}".format}),
        "",
        "--- Breakdown by Loan Status ---",
        by_status.to_string(formatters={"amount_at_risk": "${:,.0f}".format}),
        "",
        "=== READY-TO-PASTE LLM ALERT PROMPT ===",
        "You are a senior loan operations analyst. Using ONLY the aggregated watchlist totals below,",
        "write a concise 120-word weekly delinquency alert for loan officers with 3 prioritized actions.",
        "Do not invent borrower details or recovery figures.",
        f"Total Flagged Loans: {total_loans:,} | Total Amount at Risk: ${total_amount:,.0f}",
        "Top States:\n" + top_states_text,
    ]
    summary_path = output_dir / "risk_summary.txt"
    summary_path.write_text("\n".join(lines), encoding="utf-8")

    # Save Matplotlib chart: top 10 states by amount at risk
    top_plot = by_state.head(10).sort_values("amount_at_risk", ascending=True)
    fig, ax = plt.subplots(figsize=(10, 6))
    fig.patch.set_facecolor("#0f172a")
    ax.set_facecolor("#1e293b")
    bars = ax.barh(
        top_plot.index.astype(str),
        top_plot["amount_at_risk"] / 1e6,
        color="#d4af37",
    )
    ax.set_title(
        "Top 10 States by Amount at Risk ($M)",
        color="white",
        fontsize=14,
        fontweight="bold",
        pad=12,
    )
    ax.set_xlabel("Amount at Risk ($ Millions)", color="white")
    ax.tick_params(colors="white")
    for spine in ax.spines.values():
        spine.set_color("#334155")
    for bar in bars:
        w = bar.get_width()
        ax.text(
            w + (top_plot["amount_at_risk"].max() / 1e6) * 0.015,
            bar.get_y() + bar.get_height() / 2,
            f"${w:.2f}M",
            va="center",
            color="white",
            fontsize=9,
        )
    plt.tight_layout()
    chart_path = output_dir / "risk_by_state.png"
    plt.savefig(chart_path, dpi=200, facecolor=fig.get_facecolor())
    plt.close(fig)

    print(f"Done! Flagged {total_loans:,} loans (${total_amount:,.2f}).")
    print(f"Saved outputs to: {output_dir.resolve()}")


if __name__ == "__main__":
    main()
