/* Question 2: YoY change for 'python' and 'dbt' (Last 10 available years).
   Focus: Comparing posts tagged ONLY with 'python' vs ONLY 'dbt'.
*/

WITH target_years AS (
    -- Dynamically calculate the 10-year window based on the dataset's max date
    SELECT 
        EXTRACT(YEAR FROM MAX(creation_date)) as end_yr,
        EXTRACT(YEAR FROM MAX(creation_date)) - 9 as start_yr
    FROM `bigquery-public-data.stackoverflow.posts_questions`
),

filtered_posts AS (
    SELECT 
        EXTRACT(YEAR FROM creation_date) AS yr,
        tags,
        answer_count,
        accepted_answer_id
    FROM `bigquery-public-data.stackoverflow.posts_questions`
    WHERE 
        -- Filter for posts with ONLY one tag, specifically python or dbt
        (tags = 'python' OR tags = 'dbt')
        AND EXTRACT(YEAR FROM creation_date) >= (SELECT start_yr FROM target_years)
),

yearly_metrics AS (
    SELECT 
        yr,
        tags AS tag_name,
        COUNT(*) AS total_questions,
        SUM(answer_count) AS total_answers,
        COUNT(accepted_answer_id) AS total_approved
    FROM filtered_posts
    GROUP BY 1, 2
),

ratios AS (
    SELECT 
        yr,
        tag_name,
        SAFE_DIVIDE(total_answers, total_questions) AS q_to_a_ratio,
        SAFE_DIVIDE(total_approved, total_questions) AS approval_rate
    FROM yearly_metrics
)

SELECT 
    yr as year,
    tag_name,
    q_to_a_ratio,
    approval_rate,
    -- Calculate Year-over-Year change using LAG
    q_to_a_ratio - LAG(q_to_a_ratio) OVER(PARTITION BY tag_name ORDER BY yr) AS yoy_ratio_change
FROM ratios
ORDER BY tag_name, year DESC;