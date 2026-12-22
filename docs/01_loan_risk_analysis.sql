CREATE DATABASE IF NOT EXISTS goldman_sachs_db;
USE goldman_sachs_db;

DROP TABLE IF EXISTS loans_clean;

CREATE TABLE loans_clean(
	loan_id BIGINT PRIMARY KEY,
    customer_id VARCHAR(64),
    loan_status VARCHAR(40),
    loan_amount DOUBLE,
    state VARCHAR(10),
    funded_amount DOUBLE,
    term VARCHAR(20),
    int_rate DOUBLE,
    installment DOUBLE,
    grade VARCHAR(5),
    issue_date DATE,
    issue_year INT,
    pymnt_plan BOOLEAN,
    type VARCHAR(30),
    purpose VARCHAR(50),
    description TEXT,
    term_months INT,
    emp_title VARCHAR(255),
    emp_length VARCHAR(30),
    home_ownership VARCHAR(30),
    annual_inc DOUBLE,
    verification_status VARCHAR(40),
    zip_code VARCHAR(20),
    addr_state VARCHAR(10),
    avg_cur_bal DOUBLE,
    Tot_cur_bal DOUBLE,
    emp_length_num INT NULL,
    subregion VARCHAR(50),
    region VARCHAR(30),
    bad_loan_flag INT,
    resolved_flag INT,
    delinquent_flag INT,
    payment_to_income DOUBLE,
    income_band VARCHAR(25),
    issue_month VARCHAR(10),
    scheduled_interest DOUBLE,
    high_risk_flag INT
);

SELECT
    COUNT(*) AS total_rows,
    SUM(resolved_flag) AS resolved_loans,
    SUM(bad_loan_flag) AS bad_loans,
    ROUND(SUM(bad_loan_flag) * 100.0 / NULLIF(SUM(resolved_flag), 0), 2) AS resolved_bad_rate_pct
FROM loans_clean;



-- Q1: Customer Demographics by Region
 
WITH region_demographics AS (
    SELECT
        region,
        COUNT(DISTINCT customer_id) AS unique_customers,
        COUNT(*) AS total_loans,
        ROUND(AVG(annual_inc), 2) AS avg_annual_income,
        ROUND(
            SUM(CASE WHEN grade IN ('A', 'B') THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS prime_ab_share_pct,
        ROUND(
            SUM(CASE WHEN grade IN ('E', 'F', 'G') THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS subprime_eg_share_pct
    FROM loans_clean
    WHERE region IS NOT NULL
    GROUP BY region
)
SELECT
    RANK() OVER (ORDER BY prime_ab_share_pct DESC) AS prime_rank,
    region,
    unique_customers,
    total_loans,
    avg_annual_income,
    prime_ab_share_pct,
    subprime_eg_share_pct
FROM region_demographics
ORDER BY prime_rank ASC, region ASC;




-- BQ2: Portfolio Health
-- Q2-A: Count and percentage of loans in each loan_status

SELECT
    loan_status,
    COUNT(*) AS loan_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_loans
FROM loans_clean
GROUP BY loan_status
ORDER BY loan_count DESC;

-- Q2-B: Bad-loan rate on all loans vs. resolved loans
SELECT
    COUNT(*) AS total_loans,
    SUM(resolved_flag) AS resolved_loans,
    SUM(bad_loan_flag) AS bad_loans,
    ROUND(SUM(bad_loan_flag) * 100.0 / COUNT(*), 2) AS bad_loan_rate_all_loans_pct,
    ROUND(SUM(bad_loan_flag) * 100.0 / NULLIF(SUM(resolved_flag), 0), 2) AS bad_loan_rate_resolved_loans_pct
FROM loans_clean;





-- BQ3: High-Risk Loan Identification

WITH risk_flagged_loans AS (
    SELECT
        loan_id,
        grade,
        income_band,
        loan_amount,
        funded_amount,
        payment_to_income,
        resolved_flag,
        bad_loan_flag,
        CASE
            WHEN grade IN ('E', 'F', 'G') AND (loan_amount > 20000 OR payment_to_income > 0.15)
			THEN 'High'
            
            WHEN grade IN ('E', 'F', 'G')
                 OR LOWER(TRIM(income_band)) IN ('under $45k', '< $45k', '<$45k')
                 OR payment_to_income > 0.15
			THEN 'Medium'
            ELSE 'Low'
        END AS risk_flag
    FROM loans_clean
)
SELECT
    risk_flag,
    COUNT(*) AS loan_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_loans,
    ROUND(SUM(funded_amount), 2) AS total_funded_amount,
    SUM(resolved_flag) AS resolved_loans,
    SUM(bad_loan_flag) AS bad_loans,
    ROUND(SUM(bad_loan_flag) * 100.0 / NULLIF(SUM(resolved_flag), 0), 2) AS actual_bad_loan_rate_resolved_pct,
    ROUND(SUM(bad_loan_flag) * 100.0 / COUNT(*), 2) AS actual_bad_loan_rate_all_pct
FROM risk_flagged_loans
GROUP BY risk_flag
ORDER BY
    CASE risk_flag
        WHEN 'High' THEN 1
        WHEN 'Medium' THEN 2
        WHEN 'Low' THEN 3
END;




-- BQ4: Loan Performance by State (States with >= 500 Loans)

WITH state_metrics AS (
    SELECT
        state,
        region,
        COUNT(*) AS total_loans,
        SUM(resolved_flag) AS resolved_loans,
        SUM(bad_loan_flag) AS bad_loans,
        ROUND(SUM(bad_loan_flag) * 100.0 / NULLIF(SUM(resolved_flag), 0), 2) AS resolved_bad_rate_pct,
        ROUND(AVG(loan_amount), 2) AS avg_loan_amount,
        ROUND(AVG(int_rate) * 100, 2) AS avg_int_rate_pct
    FROM loans_clean
    GROUP BY state, region
    HAVING COUNT(*) >= 500
),
ranked_states AS (
    SELECT
        *,
        RANK() OVER (ORDER BY resolved_bad_rate_pct ASC) AS lowest_risk_rank,
        RANK() OVER (ORDER BY resolved_bad_rate_pct DESC) AS highest_risk_rank
    FROM state_metrics
)
SELECT
    CASE
        WHEN lowest_risk_rank <= 5 
        THEN 'Lowest 5 Bad-Loan Rate'
        ELSE 'Highest 5 Bad-Loan Rate'
    END AS state_group,
    state,
    region,
    total_loans,
    resolved_loans,
    bad_loans,
    resolved_bad_rate_pct,
    avg_loan_amount,
    avg_int_rate_pct
FROM ranked_states
WHERE lowest_risk_rank <= 5 OR highest_risk_rank <= 5
ORDER BY resolved_bad_rate_pct ASC;





-- BQ5: Yearly Loan Growth and Fastest-Growing Purposes (2015-2019)

-- Q5-A: Yearly loan volume and funded amount with YoY % growth
WITH yearly_growth AS (
    SELECT
        issue_year,
        COUNT(*) AS total_loans,
        ROUND(SUM(funded_amount), 2) AS total_funded_amount
    FROM loans_clean
    WHERE issue_year IS NOT NULL
    GROUP BY issue_year
)
SELECT
    issue_year,
    total_loans,
    LAG(total_loans) OVER (ORDER BY issue_year) AS prev_year_loans,
    ROUND(
        (total_loans - LAG(total_loans) OVER (ORDER BY issue_year)) * 100.0 / NULLIF(LAG(total_loans) OVER (ORDER BY issue_year), 0), 2) 
        AS yoy_loan_count_growth_pct,
    total_funded_amount,
    LAG(total_funded_amount) OVER (ORDER BY issue_year) AS prev_year_funded_amount,
    ROUND(
		(total_funded_amount - LAG(total_funded_amount) OVER (ORDER BY issue_year)) * 100.0 / NULLIF(LAG(total_funded_amount) OVER (ORDER BY issue_year), 0),2) 
		AS yoy_funded_amount_growth_pct

FROM yearly_growth
ORDER BY issue_year ASC;


-- Q5-B: Loan purposes with fastest growth in funded amount between 2015 and 2019
WITH purpose_15_19 AS (
    SELECT
        purpose,
        ROUND(SUM(CASE WHEN issue_year = 2015 THEN funded_amount ELSE 0 END), 2) AS funded_2015,
        ROUND(SUM(CASE WHEN issue_year = 2019 THEN funded_amount ELSE 0 END), 2) AS funded_2019
    FROM loans_clean
    WHERE issue_year IN (2015, 2019)
    GROUP BY purpose
)
SELECT
    purpose,
    funded_2015,
    funded_2019,
    ROUND(funded_2019 - funded_2015, 2) AS dollar_change_15_19,
    ROUND((funded_2019 - funded_2015) * 100.0 / NULLIF(funded_2015, 0),2) AS pct_growth_15_19
FROM purpose_15_19
ORDER BY pct_growth_15_19 DESC, dollar_change_15_19 DESC;




-- Q6: Borrower Profile and Repayment

-- Q6-A: Borrower profile and repayment by home_ownership
SELECT
    home_ownership,
    COUNT(*) AS loan_count,
    SUM(resolved_flag) AS resolved_loans,
    ROUND(AVG(loan_amount), 2) AS avg_loan_amount,
    ROUND(  SUM(  CASE WHEN loan_status = 'Fully Paid' THEN 1 ELSE 0 END  ) * 100.0 / NULLIF(SUM(resolved_flag), 0),   2) AS repayment_rate_pct,
    ROUND(  SUM(bad_loan_flag) * 100.0 / NULLIF(SUM(resolved_flag), 0),   2) AS bad_loan_rate_pct
FROM loans_clean
WHERE home_ownership IS NOT NULL
GROUP BY home_ownership
ORDER BY loan_count DESC;

-- Q6B: Borrower profile and repayment by verification_status
SELECT
    verification_status,
    COUNT(*) AS loan_count,
    SUM(resolved_flag) AS resolved_loans,
    ROUND(AVG(loan_amount), 2) AS avg_loan_amount,
    ROUND(  SUM(  CASE WHEN loan_status = 'Fully Paid' THEN 1 ELSE 0 END  ) * 100.0 / NULLIF(SUM(resolved_flag), 0),  2) AS repayment_rate_pct,
    ROUND(  SUM(bad_loan_flag) * 100.0 / NULLIF(SUM(resolved_flag), 0), 2  ) AS bad_loan_rate_pct
FROM loans_clean
WHERE verification_status IS NOT NULL
GROUP BY verification_status
ORDER BY loan_count DESC;





-- Q7: Interest Rate Analysis (Single Scan via Pre-Aggregated CTE)

WITH base_agg AS (
    SELECT
        grade,
        purpose,
        region,
        COUNT(*) AS loan_count,
        SUM(resolved_flag) AS resolved_loans,
        SUM(bad_loan_flag) AS bad_loans,
        SUM(int_rate) AS sum_int_rate
    FROM loans_clean
    WHERE grade IS NOT NULL AND purpose IS NOT NULL AND region IS NOT NULL
    GROUP BY grade, purpose, region
)
SELECT
    'By Grade' AS dimension,
    grade AS segment,
    SUM(loan_count) AS loan_count,
    ROUND(SUM(sum_int_rate) * 100.0 / NULLIF(SUM(loan_count), 0), 2) AS avg_int_rate_pct,
    ROUND(SUM(bad_loans) * 100.0 / NULLIF(SUM(resolved_loans), 0), 2) AS resolved_bad_loan_rate_pct
FROM base_agg
GROUP BY grade

UNION ALL

SELECT
    'By Purpose' AS dimension,
    purpose AS segment,
    SUM(loan_count) AS loan_count,
    ROUND(SUM(sum_int_rate) * 100.0 / NULLIF(SUM(loan_count), 0), 2) AS avg_int_rate_pct,
    ROUND(SUM(bad_loans) * 100.0 / NULLIF(SUM(resolved_loans), 0), 2) AS resolved_bad_loan_rate_pct
FROM base_agg
GROUP BY purpose

UNION ALL

SELECT
    'By Region' AS dimension,
    region AS segment,
    SUM(loan_count) AS loan_count,
    ROUND(SUM(sum_int_rate) * 100.0 / NULLIF(SUM(loan_count), 0), 2) AS avg_int_rate_pct,
    ROUND(SUM(bad_loans) * 100.0 / NULLIF(SUM(resolved_loans), 0), 2) AS resolved_bad_loan_rate_pct
FROM base_agg
GROUP BY region
ORDER BY dimension ASC, avg_int_rate_pct DESC;





-- Q8: Loan Purpose Trends (Ranked by Loan Count and Funded Amount + Share of Principal Lost)

WITH purpose_summary AS (
    SELECT
        purpose,
        COUNT(*) AS loan_count,
        ROUND(SUM(funded_amount), 2) AS total_funded_amount,
        SUM(resolved_flag) AS resolved_loans,
        SUM(bad_loan_flag) AS bad_loans,
        ROUND(
            SUM(bad_loan_flag) * 100.0 / NULLIF(SUM(resolved_flag), 0), 2) AS resolved_bad_loan_rate_pct,
        ROUND(
            SUM(CASE WHEN bad_loan_flag = 1 THEN funded_amount ELSE 0 END), 2) AS principal_lost
    FROM loans_clean
    WHERE purpose IS NOT NULL
    GROUP BY purpose
)
SELECT
    RANK() OVER (ORDER BY loan_count DESC) AS loan_count_rank,
    RANK() OVER (ORDER BY total_funded_amount DESC) AS funded_amount_rank,
    purpose,
    loan_count,
    total_funded_amount,
    resolved_bad_loan_rate_pct,
    principal_lost,
    ROUND( principal_lost * 100.0 / NULLIF(SUM(principal_lost) OVER (), 0), 2) AS share_of_total_principal_lost_pct
FROM purpose_summary
ORDER BY funded_amount_rank ASC, loan_count_rank ASC;





-- BQ9: Income vs. Default (Five Income Bands)

SELECT
    income_band,
    COUNT(*) AS loan_count,
    ROUND(AVG(loan_amount), 2) AS avg_loan_amount,
    ROUND(AVG(int_rate) * 100, 2) AS avg_int_rate_pct,
    ROUND(AVG(payment_to_income) * 100, 2) AS avg_pti_pct,
    ROUND(   SUM(bad_loan_flag) * 100.0 / NULLIF(SUM(resolved_flag), 0)  , 2) AS resolved_bad_loan_rate_pct
FROM loans_clean
WHERE income_band IS NOT NULL
GROUP BY income_band
ORDER BY
    CASE LOWER(TRIM(income_band))
        WHEN 'under $45k' THEN 1
        WHEN '$45k–60k' THEN 2
        WHEN '$45k-60k' THEN 2
        WHEN '$60k–75k' THEN 3
        WHEN '$60k-75k' THEN 3
        WHEN '$75k–100k' THEN 4
        WHEN '$75k-100k' THEN 4
        WHEN '$100k and above' THEN 5
        WHEN '$100k+' THEN 5
        ELSE 99 END ASC;




-- BQ10: Delinquent Loan Monitoring (Top 10 Per State by Severity & Funded Amount + Total at Risk by Status)

-- Q10-A: Top 10 delinquent loans per state ranked by severity then funded_amount (DENSE_RANK)
WITH ranked_delinquent AS (
    SELECT
        customer_id,
        state,
        grade,
        loan_amount,
        funded_amount,
        installment,
        ROUND(payment_to_income * 100, 2) AS pti_pct,
        loan_status,
        DENSE_RANK() OVER (
            PARTITION BY state
            ORDER BY
                CASE loan_status
                    WHEN 'Late (31-120 days)' THEN 1
                    WHEN 'Late (16-30 days)' THEN 2
                    WHEN 'In Grace Period' THEN 3
                    ELSE 4 END ASC,
                funded_amount DESC) AS severity_amount_rank
    FROM loans_clean
    WHERE loan_status IN ('In Grace Period', 'Late (16-30 days)', 'Late (31-120 days)')
)
SELECT
    state,
    severity_amount_rank,
    customer_id,
    grade,
    loan_amount,
    installment,
    pti_pct,
    loan_status
FROM ranked_delinquent
WHERE severity_amount_rank <= 10
ORDER BY state ASC, severity_amount_rank ASC, funded_amount DESC;


-- Q10-B: Total amount at risk by delinquent status
SELECT
    loan_status,
    COUNT(*) AS delinquent_loan_count,
    ROUND(SUM(funded_amount), 2) AS total_amount_at_risk
FROM loans_clean
WHERE loan_status IN ('In Grace Period', 'Late (16-30 days)', 'Late (31-120 days)')
GROUP BY loan_status
ORDER BY
    CASE loan_status
        WHEN 'Late (31-120 days)' THEN 1
        WHEN 'Late (16-30 days)' THEN 2
        WHEN 'In Grace Period' THEN 3
        ELSE 4 END ASC;

