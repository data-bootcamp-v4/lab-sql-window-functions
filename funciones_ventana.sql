USE sakila;

-- 1.1. Ordeno de mayor a menor duración. Si dos películas duran lo mismo, comparten puesto.
SELECT title, length, RANK() OVER (ORDER BY length DESC) AS `rank`
FROM film
WHERE length > 0
ORDER BY length DESC, title, film_id;

-- 1.2. Reinicio el ranking dentro de cada clasificación de edad.
SELECT title, length, rating,
       RANK() OVER (PARTITION BY rating ORDER BY length DESC) AS `rank`
FROM film
WHERE length > 0
ORDER BY rating, length DESC, title, film_id;

-- 1.3. Primero cuento la filmografía completa. Después comparo solo a los miembros de cada reparto.
WITH filmografia AS (
    SELECT actor_id, COUNT(*) AS peliculas
    FROM film_actor
    GROUP BY actor_id
), reparto AS (
    SELECT fa.film_id, fa.actor_id, f.peliculas,
           RANK() OVER (PARTITION BY fa.film_id ORDER BY f.peliculas DESC) AS puesto
    FROM film_actor AS fa
    JOIN filmografia AS f ON f.actor_id = fa.actor_id
)
SELECT f.film_id, f.title, a.actor_id, CONCAT(a.first_name, ' ', a.last_name) AS actor,
       r.peliculas AS total_peliculas
FROM film AS f
LEFT JOIN reparto AS r ON r.film_id = f.film_id AND r.puesto = 1
LEFT JOIN actor AS a ON a.actor_id = r.actor_id
ORDER BY f.film_id, a.actor_id;

-- 2. Actividad y retención. Agrupo por año y mes y cuento una vez a cada cliente.
-- Incluyo los meses sin alquileres para que LAG siempre mire al mes natural anterior.
WITH RECURSIVE actividad AS (
    SELECT DISTINCT CAST(DATE_FORMAT(rental_date, '%Y-%m-01') AS DATE) AS mes, customer_id
    FROM rental
), limites AS (
    SELECT MIN(mes) AS primero, MAX(mes) AS ultimo FROM actividad
), calendario AS (
    SELECT primero AS mes FROM limites WHERE primero IS NOT NULL
    UNION ALL
    SELECT DATE_ADD(c.mes, INTERVAL 1 MONTH)
    FROM calendario AS c CROSS JOIN limites AS l
    WHERE c.mes < l.ultimo
), mensual AS (
    SELECT c.mes,
           COUNT(a.customer_id) AS activos,       -- Paso 1
           COUNT(prev.customer_id) AS retenidos   -- Paso 4: el mismo cliente en ambos meses.
    FROM calendario AS c
    LEFT JOIN actividad AS a ON a.mes = c.mes
    LEFT JOIN actividad AS prev ON prev.customer_id = a.customer_id
                               AND prev.mes = DATE_SUB(c.mes, INTERVAL 1 MONTH)
    GROUP BY c.mes
), comparacion AS (
    SELECT mes, activos, retenidos,
           LAG(activos) OVER (ORDER BY mes) AS activos_anteriores  -- Paso 2
    FROM mensual
)
SELECT mes, activos, activos_anteriores,
       ROUND(100.0 * (activos - activos_anteriores) / NULLIF(activos_anteriores, 0), 2)
           AS variacion_porcentual,  -- Paso 3: sin base de comparación, devuelvo NULL.
       CASE WHEN activos_anteriores IS NOT NULL THEN retenidos END AS retenidos
FROM comparacion
ORDER BY mes;
