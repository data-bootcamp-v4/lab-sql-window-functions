USE sakila;

SELECT
    title,
    length,
    RANK() OVER (ORDER BY length DESC) AS film_rank
FROM film
WHERE length IS NOT NULL
AND length > 0;

SELECT
    title,
    length,
    rating,
    RANK() OVER (
        PARTITION BY rating
        ORDER BY length DESC
    ) AS film_rank
FROM film
WHERE length IS NOT NULL
AND length > 0;

WITH actor_film_counts AS (
    SELECT
        actor_id,
        COUNT(film_id) AS total_films
    FROM film_actor
    GROUP BY actor_id
),
film_actor_rankings AS (
    SELECT
        f.title,
        CONCAT(a.first_name, ' ', a.last_name) AS actor_name,
        afc.total_films,
        RANK() OVER (
            PARTITION BY f.film_id
            ORDER BY afc.total_films DESC
        ) AS actor_rank
    FROM film f
    JOIN film_actor fa
        ON f.film_id = fa.film_id
    JOIN actor a
        ON fa.actor_id = a.actor_id
    JOIN actor_film_counts afc
        ON a.actor_id = afc.actor_id
)
SELECT
    title,
    actor_name,
    total_films
FROM film_actor_rankings
WHERE actor_rank = 1
ORDER BY title;

SELECT
    DATE_FORMAT(rental_date, '%Y-%m') AS rental_month,
    COUNT(DISTINCT customer_id) AS active_customers
FROM rental
GROUP BY rental_month
ORDER BY rental_month;

WITH monthly_active_customers AS (
    SELECT
        DATE_FORMAT(rental_date, '%Y-%m') AS rental_month,
        COUNT(DISTINCT customer_id) AS active_customers
    FROM rental
    GROUP BY rental_month
)

SELECT
    rental_month,
    active_customers,
    LAG(active_customers) OVER (
        ORDER BY rental_month
    ) AS previous_month_customers
FROM monthly_active_customers
ORDER BY rental_month;

WITH monthly_active_customers AS (
    SELECT
        DATE_FORMAT(rental_date, '%Y-%m') AS rental_month,
        COUNT(DISTINCT customer_id) AS active_customers
    FROM rental
    GROUP BY rental_month
),
previous_month_data AS (
    SELECT
        rental_month,
        active_customers,
        LAG(active_customers) OVER (
            ORDER BY rental_month
        ) AS previous_month_customers
    FROM monthly_active_customers
)

SELECT
    rental_month,
    active_customers,
    previous_month_customers,
    ROUND(
        (active_customers - previous_month_customers)
        / NULLIF(previous_month_customers, 0) * 100,
        2
    ) AS percentage_change
FROM previous_month_data
ORDER BY rental_month;

WITH monthly_customer_activity AS (
    SELECT DISTINCT
        customer_id,
        DATE_FORMAT(rental_date, '%Y-%m') AS rental_month
    FROM rental
)

SELECT
    current_month.rental_month,
    COUNT(current_month.customer_id) AS retained_customers
FROM monthly_customer_activity current_month
JOIN monthly_customer_activity previous_month
    ON current_month.customer_id = previous_month.customer_id
    AND STR_TO_DATE(
        CONCAT(current_month.rental_month, '-01'),
        '%Y-%m-%d'
    ) = DATE_ADD(
        STR_TO_DATE(
            CONCAT(previous_month.rental_month, '-01'),
            '%Y-%m-%d'
        ),
        INTERVAL 1 MONTH
    )
GROUP BY current_month.rental_month
ORDER BY current_month.rental_month;