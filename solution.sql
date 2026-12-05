USE sakila;

SELECT title, length,
       RANK() OVER (ORDER BY length DESC) AS ranking
FROM film
WHERE length IS NOT NULL AND length > 0;

SELECT title, length, rating,
       RANK() OVER (PARTITION BY rating ORDER BY length DESC) AS ranking
FROM film
WHERE length IS NOT NULL AND length > 0;

WITH actor_total AS (
    SELECT actor_id, COUNT(film_id) AS total_films
    FROM film_actor
    GROUP BY actor_id
),
ranking AS (
    SELECT fa.film_id, fa.actor_id, t.total_films,
           RANK() OVER (PARTITION BY fa.film_id ORDER BY t.total_films DESC) AS posicion
    FROM film_actor fa
    JOIN actor_total t ON fa.actor_id = t.actor_id
)
SELECT f.title, r.actor_id, r.total_films
FROM ranking r
JOIN film f ON r.film_id = f.film_id
WHERE r.posicion = 1;

SELECT DATE_FORMAT(rental_date, '%Y-%m') AS mes,
       COUNT(DISTINCT customer_id) AS clientes_activos
FROM rental
GROUP BY DATE_FORMAT(rental_date, '%Y-%m');

WITH activos AS (
    SELECT DATE_FORMAT(rental_date, '%Y-%m') AS mes,
           COUNT(DISTINCT customer_id) AS clientes_activos
    FROM rental
    GROUP BY DATE_FORMAT(rental_date, '%Y-%m')
)
SELECT mes,
       clientes_activos,
       LAG(clientes_activos) OVER (ORDER BY mes) AS mes_anterior
FROM activos;

WITH activos AS (
    SELECT DATE_FORMAT(rental_date, '%Y-%m') AS mes,
           COUNT(DISTINCT customer_id) AS clientes_activos
    FROM rental
    GROUP BY DATE_FORMAT(rental_date, '%Y-%m')
),
con_anterior AS (
    SELECT mes,
           clientes_activos,
           LAG(clientes_activos) OVER (ORDER BY mes) AS mes_anterior
    FROM activos
)
SELECT mes,
       clientes_activos,
       mes_anterior,
       ROUND((clientes_activos - mes_anterior) / mes_anterior * 100, 2) AS cambio_porcentual
FROM con_anterior;

WITH clientes_mes AS (
    SELECT DISTINCT customer_id,
           YEAR(rental_date) * 12 + MONTH(rental_date) AS mes_num
    FROM rental
)
SELECT actual.mes_num,
       COUNT(DISTINCT actual.customer_id) AS clientes_retenidos
FROM clientes_mes AS actual
JOIN clientes_mes AS anterior
  ON actual.customer_id = anterior.customer_id
 AND actual.mes_num = anterior.mes_num + 1
GROUP BY actual.mes_num
ORDER BY actual.mes_num;