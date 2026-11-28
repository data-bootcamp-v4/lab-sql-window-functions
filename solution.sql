USE sakila;

-- =========================================
-- CHALLENGE 1
-- =========================================

-- Ejercicio 1
-- ranking de pelis por duracion, de la mas larga a la mas corta
-- uso RANK para que las que duran lo mismo tengan el mismo puesto
SELECT
    title,
    length,
    RANK() OVER (ORDER BY length DESC) AS ranking
FROM film
WHERE length IS NOT NULL AND length > 0;


-- Ejercicio 2
-- lo mismo pero el ranking empieza de nuevo en cada rating (G, PG, PG-13, R, NC-17)
-- para eso meto PARTITION BY rating
SELECT
    title,
    length,
    rating,
    RANK() OVER (PARTITION BY rating ORDER BY length DESC) AS ranking
FROM film
WHERE length IS NOT NULL AND length > 0;


-- Ejercicio 3
-- para cada peli, el actor de su reparto que mas pelis ha hecho en total
-- primero una vista con cuantas pelis tiene cada actor
CREATE OR REPLACE VIEW actor_num_pelis AS
SELECT
    actor_id,
    COUNT(film_id) AS num_pelis
FROM film_actor
GROUP BY actor_id;

-- luego con una CTE junto cada peli con sus actores y los ordeno por num_pelis dentro de cada peli
-- me quedo con el puesto 1 (si hay empate salen los dos, por eso hay pelis repetidas)
-- salen 997 pelis porque 3 pelis no tienen actores en film_actor
WITH ranking_actores AS (
    SELECT
        f.title,
        CONCAT(a.first_name, ' ', a.last_name) AS actor,
        anp.num_pelis,
        RANK() OVER (PARTITION BY f.film_id ORDER BY anp.num_pelis DESC) AS puesto
    FROM film f
    JOIN film_actor fa ON f.film_id = fa.film_id
    JOIN actor a ON fa.actor_id = a.actor_id
    JOIN actor_num_pelis anp ON a.actor_id = anp.actor_id
)
SELECT title, actor, num_pelis
FROM ranking_actores
WHERE puesto = 1
ORDER BY title;


-- =========================================
-- CHALLENGE 2
-- =========================================

-- Paso 1
-- clientes activos por mes (clientes distintos que alquilaron algo ese mes)
-- guardo cada mes como el dia 1 de ese mes para poder ordenarlo y restar meses luego
CREATE OR REPLACE VIEW clientes_activos_mes AS
SELECT
    DATE(DATE_FORMAT(rental_date, '%Y-%m-01')) AS mes,
    COUNT(DISTINCT customer_id) AS clientes_activos
FROM rental
GROUP BY mes;

SELECT * FROM clientes_activos_mes ORDER BY mes;


-- Paso 2
-- los clientes activos del mes anterior, con LAG
-- ojo: en sakila no hay datos de sep-2005 a ene-2006, asi que para feb-2006 el "anterior" que coge LAG es ago-2005
SELECT
    mes,
    clientes_activos,
    LAG(clientes_activos) OVER (ORDER BY mes) AS clientes_mes_anterior
FROM clientes_activos_mes;


-- Paso 3
-- % de cambio respecto al mes anterior
-- uso una CTE para no repetir el LAG dos veces
WITH activos AS (
    SELECT
        mes,
        clientes_activos,
        LAG(clientes_activos) OVER (ORDER BY mes) AS clientes_mes_anterior
    FROM clientes_activos_mes
)
SELECT
    mes,
    clientes_activos,
    clientes_mes_anterior,
    ROUND((clientes_activos - clientes_mes_anterior) / clientes_mes_anterior * 100, 2) AS cambio_pct
FROM activos;


-- Paso 4
-- clientes retenidos: los que alquilaron este mes Y tambien el mes anterior
-- primero una vista con cada cliente y los meses en los que alquilo (sin repetir)
CREATE OR REPLACE VIEW cliente_mes AS
SELECT DISTINCT
    customer_id,
    DATE(DATE_FORMAT(rental_date, '%Y-%m-01')) AS mes
FROM rental;

-- uno la vista consigo misma: mismo cliente, y el mes anterior es justo un mes antes
-- aqui si comparo con el mes de calendario anterior, por eso feb-2006 da 0 (no hubo alquileres en ene-2006)
SELECT
    actual.mes,
    COUNT(anterior.customer_id) AS clientes_retenidos
FROM cliente_mes actual
LEFT JOIN cliente_mes anterior
    ON actual.customer_id = anterior.customer_id
    AND anterior.mes = DATE_SUB(actual.mes, INTERVAL 1 MONTH)
GROUP BY actual.mes
ORDER BY actual.mes;
