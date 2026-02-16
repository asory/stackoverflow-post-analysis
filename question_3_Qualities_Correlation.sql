/* Question 3: Correlation between Hour of Day, Title Length, and Success.
*/

SELECT 
    EXTRACT(HOUR FROM creation_date) as hour_of_day,
    CASE 
        WHEN LENGTH(title) < 30 THEN 'Short'
        WHEN LENGTH(title) BETWEEN 30 AND 80 THEN 'Medium'
        ELSE 'Long'
    END as title_category,
    COUNT(*) as total_posts,
    SAFE_DIVIDE(COUNT(accepted_answer_id), COUNT(*)) as approval_rate
FROM `bigquery-public-data.stackoverflow.posts_questions`
GROUP BY 1, 2
ORDER BY 1 ASC, 4 DESC;