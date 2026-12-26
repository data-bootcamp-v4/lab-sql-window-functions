USE sakila;
-- Challenge 1: Ranking using RANK()
SELECT
    title,
    length,
    RANK() OVER (ORDER BY length ASC) AS film_rank
FROM film
WHERE length IS NOT NULL
  AND length > 0;
  -- Exercise 2. Rank films within rating categories
  SELECT
    title,
    length,
    rating,
    RANK() OVER (
        PARTITION BY rating
        ORDER BY length ASC
    ) AS film_rank
FROM film
WHERE length IS NOT NULL
  AND length > 0;
 -- Exercise 3. Find the actor who has appeared in the greatest number of films
 WITH actor_film_count AS (
    SELECT
        a.actor_id,
        a.first_name,
        a.last_name,
        COUNT(fa.film_id) AS total_films
    FROM actor a
    JOIN film_actor fa
        ON a.actor_id = fa.actor_id
    GROUP BY
        a.actor_id,
        a.first_name,
        a.last_name
),

actor_ranking AS (
    SELECT
        first_name,
        last_name,
        total_films,
        RANK() OVER (
            ORDER BY total_films DESC
        ) AS actor_rank
    FROM actor_film_count
)

SELECT
    first_name,
    last_name,
    total_films
FROM actor_ranking
WHERE actor_rank = 1;
-- Challenge 2: Customer Activity and Retention Analysis
-- Step 1. Retrieve monthly active customers
SELECT
    DATE_FORMAT(rental_date, '%Y-%m') AS rental_month,
    COUNT(DISTINCT customer_id) AS active_customers
FROM rental
GROUP BY
    DATE_FORMAT(rental_date, '%Y-%m')
ORDER BY rental_month;
-- Step 2. Retrieve active customers in the previous month
WITH monthly_customers AS (
    SELECT
        DATE_FORMAT(rental_date, '%Y-%m') AS rental_month,
        COUNT(DISTINCT customer_id) AS active_customers
    FROM rental
    GROUP BY
        DATE_FORMAT(rental_date, '%Y-%m')
)

SELECT
    rental_month,
    active_customers,
    LAG(active_customers) OVER (
        ORDER BY rental_month
    ) AS previous_month_customers
FROM monthly_customers;
-- Step 3. Calculate monthly percentage change
WITH monthly_customers AS (
    SELECT
        DATE_FORMAT(rental_date, '%Y-%m') AS rental_month,
        COUNT(DISTINCT customer_id) AS active_customers
    FROM rental
    GROUP BY
        DATE_FORMAT(rental_date, '%Y-%m')
),

customer_changes AS (
    SELECT
        rental_month,
        active_customers,
        LAG(active_customers) OVER (
            ORDER BY rental_month
        ) AS previous_month_customers
    FROM monthly_customers
)

SELECT
    rental_month,
    active_customers,
    previous_month_customers,
    ROUND(
        (
            (active_customers - previous_month_customers)
            / NULLIF(previous_month_customers, 0)
        ) * 100,
        2
    ) AS percentage_change
FROM customer_changes;
-- Step 4. Calculate monthly retained customers
WITH monthly_activity AS (
    SELECT DISTINCT
        customer_id,
        DATE_FORMAT(rental_date, '%Y-%m') AS rental_month
    FROM rental
),

customer_retention AS (
    SELECT
        current_month.rental_month,
        COUNT(DISTINCT current_month.customer_id)
            AS retained_customers
    FROM monthly_activity current_month
    JOIN monthly_activity previous_month
        ON current_month.customer_id =
           previous_month.customer_id
       AND previous_month.rental_month =
           DATE_FORMAT(
               STR_TO_DATE(current_month.rental_month, '%Y-%m')
               - INTERVAL 1 MONTH,
               '%Y-%m'
           )
    GROUP BY current_month.rental_month
)

SELECT
    rental_month,
    retained_customers
FROM customer_retention
ORDER BY rental_month;
