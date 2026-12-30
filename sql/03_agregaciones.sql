-- ¿Cuánto vendió y ganó el negocio?

SELECT round(sum(kg), 0)                          AS kilos,
         round(sum(kg * precio_kg), 2)             AS ingreso,
         round(sum(kg * (precio_kg - costo_kg)), 2) AS margen
FROM venta_detalle;

--  ¿Cómo paga la gente?
SELECT metodo_pago,
       count(*) AS tickets,
       round(100.0 * count(*) / (SELECT count(*) FROM ventas), 1) AS pct
FROM ventas
GROUP BY metodo_pago
ORDER BY tickets DESC;




-- ¿Cuántos tickets hay por día de la semana? Lunes es 1 y domingo es 7.

SELECT extract(isodow FROM fecha)  as dia, 
       count(*) as tickets
FROM ventas
GROUP BY dia
ORDER BY dia;

-- ¿Qué día obtuvieron 65 tickets o más?

SELECT fecha::date AS dia,
       count(*) AS tickets
FROM ventas
GROUP BY dia
HAVING count(*) >= 65
ORDER BY tickets DESC, dia;



--tickets en efectivo, con tarjeta y sin cliente registrado.
SELECT count(*) FILTER (WHERE metodo_pago = 'efectivo') AS efectivo,
       count(*) FILTER (WHERE metodo_pago = 'tarjeta')  AS tarjeta,
       count(*) FILTER (WHERE cliente_id IS NULL)       AS sin_cliente
FROM ventas;