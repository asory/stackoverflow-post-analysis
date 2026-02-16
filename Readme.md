# Newsela Senior Analytics Engineering - Stack Overflow Post Analysis

## Data Assumptions & Limitations

- **Dataset Currency:** Upon inspection of the `bigquery-public-data.stackoverflow.posts_questions` table, the last modified date is **November 24, 2022**.
- **Timeframe Selection:** Since data for the current year (2026) is unavailable in this public dataset, the "current year" analysis (Question 1) focuses on **2022**, which represents the latest complete set of activity.
- **Year-over-Year (YoY) Analysis:** For Question 2, the 10-year period is calculated backwards from 2022 (covering **2013-2022**) to ensure a consistent trend analysis.
- **Approved Answer Definition:** Throughout all queries, an "approved answer" is identified by a non-null `accepted_answer_id` on the question record.

## Visual Dashboard

An interactive Looker Studio dashboard accompanies the SQL queries, providing visual exploration of all three questions:

[View Dashboard](https://lookerstudio.google.com/s/rNAdRrjjiu0) | [Dashboard PDF](presentation.pdf)

---

## Question 1: Tag Analysis - Most/Least Answers & Approval Rates

**File:** [`question_1_tags.sql`](question_1_tags.sql)

### Prompt

> What tags on a Stack Overflow question lead to the most answers and the highest rate of approved answers for the current year? What tags lead to the least? How about combinations of tags?

### Technical Approach

1. **Dynamic year detection:** The query uses a CTE (`latest_year_info`) to dynamically determine the most recent year in the dataset, making the query reusable as the dataset is updated.
2. **Tag parsing:** Stack Overflow stores tags in a delimited format (`<tag1><tag2>`). The query uses `TRIM` to strip the outer angle brackets and `SPLIT` on `><` to convert the string into an array. This approach was chosen over `REGEXP_REPLACE` for better performance.
3. **Tag flattening:** `UNNEST` explodes the tag array into individual rows, enabling per-tag aggregation.
4. **Statistical significance filter:** A `HAVING total_questions > 100` clause filters out low-volume tags that could skew rate-based metrics with small sample sizes.
5. **Metrics:** For each tag, the query calculates total questions, total answers, and approval rate (`accepted_answer_id` count / question count) using `SAFE_DIVIDE` to avoid division-by-zero errors.

### Results Summary

Across **23,020,127 total questions** analyzed, with an overall approval rate of **0.51**:

- **Most answers (individual tags):** `javascript`, `python`, `java`, `c#`, and `c++` dominate in total answer volume, reflecting the largest developer communities on the platform.
- **Tag combinations with most engagement:** `html|css`, `javascript|jquery`, `php|mysql`, `python|pandas`, `mysql|sql`, and `java|android` are among the top multi-tag combinations by question volume.
- **Least answers:** Niche or emerging technology tags have fewer answers, though they may still have respectable approval rates.

> **Note:** To view the least-performing tags, change `ORDER BY total_answers DESC` to `ASC`, or adjust the `approval_rate` ordering. The query is designed to be easily modified for both directions. The dashboard treemap visualization allows interactive exploration of both individual and combination tags.

---

## Question 2: Python vs dbt - YoY Trend Analysis

**File:** [`question_2_YoY_change.sql`](question_2_YoY_change.sql)

### Prompt

> For posts tagged with only 'python' or 'dbt', what is the year over year change of question-to-answer ratio for the last 10 years? How about the rate of approved answers? How do they compare?

### Technical Approach

1. **Dynamic 10-year window:** A CTE (`target_years`) calculates the start and end years from the dataset's max date, ensuring the query automatically adjusts as data is updated.
2. **Exclusive tag filtering:** The query filters on `tags = 'python'` and `tags = 'dbt'` (exact match), ensuring only posts with **exclusively** that single tag are included - not posts that happen to include python or dbt among other tags.
3. **Yearly aggregation:** Metrics are computed per year per tag: total questions, total answers, and count of questions with an accepted answer.
4. **Ratio calculation:** Question-to-answer ratio (`total_answers / total_questions`) and approval rate (`total_approved / total_questions`) are computed using `SAFE_DIVIDE`.
5. **YoY change:** The `LAG` window function computes the year-over-year difference in the question-to-answer ratio, partitioned by tag to keep python and dbt trends independent.

### Results Summary

- **Q-to-A Ratio - Steady decline for Python:** Python's question-to-answer ratio dropped sharply from ~6.0 (2008) to ~1.0 (2022), reflecting a platform-wide trend of fewer answers per question as Stack Overflow matured. The steepest decline occurred between 2008-2014, stabilizing around ~1.5-2.0 from 2015 onward.
- **Q-to-A Ratio - dbt:** dbt data is only visible in the later years (emerging ~2018+), with ratios consistently lower than Python's, characteristic of a smaller, newer community.
- **Approval Rate - Consistent decline for both:** Python's approval rate dropped from ~0.87 (2008) to ~0.29 (2022). This steady decline mirrors the broader Stack Overflow trend where questions increasingly go without an accepted answer.
- **Platform context:** The dual-axis chart shows that while total question volume (Record Count) remained relatively stable (~1.5M-2M/year), the total answer count has been declining since ~2014, explaining the ratio compression.
- **Key takeaway:** Both Python and dbt follow the same macro trend of declining engagement metrics, but Python's larger volume provides a smoother, more reliable trendline. dbt's smaller sample leads to higher volatility.

---

## Question 3: Post Qualities Correlated with Answer Success

**File:** [`question_3_Qualities_Correlation.sql`](question_3_Qualities_Correlation.sql)

### Prompt

> Other than tags, what qualities on a post correlate with the highest rate of answer and approved answer?

### Technical Approach

The query explores two non-tag dimensions that may influence whether a question receives an accepted answer:

1. **Hour of day:** `EXTRACT(HOUR FROM creation_date)` captures the UTC hour when the question was posted, testing the hypothesis that posting time affects visibility and response quality.
2. **Title length:** Titles are bucketed into three categories (Short: <30 chars, Medium: 30-80 chars, Long: >80 chars) to test whether question specificity (as proxied by title length) correlates with answer success.
3. **Cross-tabulation:** By grouping on both dimensions simultaneously, the query reveals interaction effects between timing and title quality.

### Results Summary

The heatmap reveals clear patterns across **23,020,127 questions**:

- **Title length is the strongest signal:** Across every hour of the day, **short titles (<30 chars) consistently outperform** medium and long titles. Short titles achieve approval rates of 0.51-0.56, medium titles 0.48-0.54, and long titles (>80 chars) trail at 0.42-0.49.
- **Peak performance:** Hour 22-23 UTC + Short title = **0.56 approval rate** (64,144 posts). Late evening UTC (afternoon/evening in the Americas) combined with concise titles yields the best outcomes.
- **Lowest performance:** Hour 6 UTC + Long title = **0.42 approval rate** (100,667 posts). Early morning UTC with verbose titles produces the worst results.
- **Hour-of-day effect is secondary but consistent:** Approval rates are lowest between hours 4-10 UTC (overnight Americas / morning Europe) and highest during hours 15-23 UTC (business hours Americas). The spread across hours is ~5 percentage points within each title category.
- **Key insight:** Concise, well-scoped question titles matter more than posting time. A short title at the worst hour (0.51) still outperforms a long title at the best hour (0.49).

---

## Repository Structure

```
.
├── Readme.md                            # This file - results & technical approach
├── question_1_tags.sql                  # Q1: Tag analysis query
├── question_2_YoY_change.sql            # Q2: Python vs dbt YoY trends
├── question_3_Qualities_Correlation.sql # Q3: Post quality correlation analysis
├── presentation.pdf                     # Dashboard export (Looker Studio)
└── run_queries.py                       # Python script to run all queries
```

## How to Run

1. Authenticate with Google Cloud: `gcloud auth application-default login`
2. Open the BigQuery Console or use the `bq` CLI
3. Copy and execute each `.sql` file against the `bigquery-public-data.stackoverflow` dataset
4. Alternatively, use the Python runner script:
   ```bash
   pip install google-cloud-bigquery
   python run_queries.py        # Run all queries
   python run_queries.py 1      # Run only Question 1
   python run_queries.py 2 3    # Run Questions 2 and 3
   ```

## Cost Considerations

- All queries target a single table (`posts_questions`) to minimize data scanned.
- `SAFE_DIVIDE` is used instead of raw division to handle edge cases without errors.
- Dynamic year detection avoids hardcoded values, making queries reusable without modification.
- The `HAVING` clause in Question 1 reduces output volume by filtering statistically insignificant tags.
- Question 2 uses exact string matching (`tags = 'python'`) rather than `LIKE` or regex, which is more efficient for BigQuery's columnar storage.
