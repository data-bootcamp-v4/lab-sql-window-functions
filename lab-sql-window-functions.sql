Use sakila;

SELECT title, length,
RANK() OVER (ORDER BY length DESC) AS length_rank
FROM film
WHERE length IS NOT NULL AND length > 0;

SELECT title, length, rating,
RANK() OVER (PARTITION BY rating ORDER BY length DESC) AS rating_length
FROM film
WHERE length IS NOT NULL AND length > 0;

WITH actor_film_count AS (            
SELECT film_actor.actor_id, COUNT(film_id) AS film_count
FROM film_actor
GROUP BY actor_id
),

ranked_actors AS (                     
SELECT title, first_name, last_name, film_count,
RANK() OVER (PARTITION BY film.film_id ORDER BY film_count DESC) AS actor_rank
FROM film_actor
INNER JOIN film ON film.film_id = film_actor.film_id
INNER JOIN actor ON actor.actor_id = film_actor.actor_id
INNER JOIN actor_film_count ON actor_film_count.actor_id = film_actor.actor_id
)
SELECT title, first_name, last_name , film_count                  
FROM ranked_actors
WHERE actor_rank = 1;

SELECT DATE_FORMAT(rental.rental_date, '%Y-%m') AS monthly_renters,
COUNT(DISTINCT customer_id) AS unique_customers
FROM rental
GROUP BY monthly_renters;

WITH active_users AS (
SELECT DATE_FORMAT(rental.rental_date, '%Y-%m') AS monthly_renters,
COUNT(DISTINCT customer_id) AS unique_customers
FROM rental
GROUP BY monthly_renters
)
SELECT unique_customers, monthly_renters,
LAG(unique_customers) OVER (ORDER BY monthly_renters) AS previous_months_customers
FROM active_users;

SELECT unique_customers, monthly_renters,
LAG(unique_customers) OVER (ORDER BY monthly_renters) AS previous_months_customers,
(unique_customers - LAG(unique_customers) OVER (ORDER BY monthly_renters)) / 
LAG(unique_customers) OVER (ORDER BY monthly_renters) * 100 AS percentage_change
FROM active_users;

WITH customer_months AS (                       
SELECT DISTINCT customer_id,
YEAR(rental_date) * 12 + MONTH(rental_date) AS month_number
FROM rental
),
customer_history AS (                          
SELECT customer_id, month_number,
LAG(month_number) OVER (PARTITION BY customer_id ORDER BY month_number) AS previous_month_number
FROM customer_months
)
SELECT month_number, COUNT(customer_id) AS retained_customers   
FROM customer_history
WHERE previous_month_number = month_number - 1
GROUP BY month_number;



