SELECT round(sum(kg), 0)                          AS kilos,
         round(sum(kg * precio_kg), 2)             AS ingreso,
         round(sum(kg * (precio_kg - costo_kg)), 2) AS margen
FROM venta_detalle;