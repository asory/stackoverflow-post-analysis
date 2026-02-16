/* Question 1: 
What tags on a Stack Overflow question lead to the most answers and the highest rate
of approved answers for the current year?
  Goal: Identify individual tags with the most answers and highest approval rates.
  
  Technical Approach: 
  - Identify the latest year dynamically.
  - Parse the tags string into an array.
  - Flatten the array for individual tag aggregation.
*/

WITH latest_year_info AS (
    -- Get the most recent year with data to ensure the query returns results
    SELECT EXTRACT(YEAR FROM MAX(creation_date)) as max_yr
    FROM `bigquery-public-data.stackoverflow.posts_questions`
),

processed_posts AS (
    -- Filter posts from the latest year and clean tags
    SELECT 
        id,
        accepted_answer_id,
        answer_count,
        -- Tags are stored as <tag1><tag2>, we split them into an array
        -- Optimization: TRIM is generally faster than REGEXP_REPLACE for simple character removal
        SPLIT(TRIM(tags, '<>'), '><') as tag_array
    FROM `bigquery-public-data.stackoverflow.posts_questions`
    WHERE EXTRACT(YEAR FROM creation_date) = (SELECT max_yr FROM latest_year_info)
),

flattened_tags AS (
    -- Explode the array into individual rows per tag
    SELECT 
        t as tag,
        id,
        accepted_answer_id,
        answer_count
    FROM processed_posts, UNNEST(tag_array) as t
    WHERE t IS NOT NULL AND t != '' -- Ensure no empty tags are processed
)

-- Final aggregation and metrics
SELECT 
    tag,
    COUNT(id) as total_questions,
    SUM(answer_count) as total_answers,
    SAFE_DIVIDE(COUNT(accepted_answer_id), COUNT(id)) as approval_rate
FROM flattened_tags
GROUP BY tag
HAVING total_questions > 100 -- Focus on statistically significant tags
ORDER BY total_answers DESC
LIMIT 20;