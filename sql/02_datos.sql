-- 02_datos.sql · Datos ficticios de 2025. Siempre genera lo mismo.
TRUNCATE merma, venta_detalle, ventas, clientes, productos, categorias RESTART IDENTITY;

-- "Azar" repetible: la misma clave siempre da el mismo número entre 0 y 1
CREATE OR REPLACE FUNCTION azar(clave text) RETURNS double precision
LANGUAGE sql IMMUTABLE AS $$
  SELECT ('x' || substr(md5(clave), 1, 8))::bit(32)::bigint / 4294967296.0
$$;

INSERT INTO categorias VALUES
  (1,'Res'), (2,'Cerdo'), (3,'Pollo'), (4,'Embutidos'), (5,'Preparados');

INSERT INTO productos VALUES
  (1,'Molida de res',1,178,124),      (2,'Pechuga de pollo',3,139,98),
  (3,'Bistec de res',1,215,152),      (4,'Chuleta de cerdo',2,128,89),
  (5,'Pierna y muslo',3,79,55),       (6,'Chorizo',4,132,74),
  (7,'Arrachera',1,329,228),          (8,'Costilla de cerdo',2,142,101),
  (9,'Milanesa preparada',5,198,121), (10,'Longaniza',4,126,71),
  (11,'Chambarete',1,169,121),        (12,'Carne al pastor',5,168,97),
  (13,'Lomo de cerdo',2,149,108),     (14,'Alitas',3,109,74),
  (15,'Jamón de pierna',4,186,117),   (16,'Diezmillo',1,199,143),
  (17,'Hamburguesa casera',5,184,108),(18,'Tocino',4,212,139),
  (19,'Rib eye',1,489,352),           (20,'Pierna de cordero',1,365,270);

INSERT INTO clientes
SELECT i,
       (ARRAY['Ana','Luis','Rosa','Jorge','Elena','Raúl','Carmen','Pablo'])[1 + (i - 1) % 8] || ' ' ||
       (ARRAY['Ramos','Vega','Soto','Luna','Campos','Rojas'])[1 + (i - 1) / 8],
       'menudeo',
       date '2025-01-01' + floor(azar('alta' || i) * 300)::int
FROM generate_series(1, 48) AS i;

INSERT INTO clientes
SELECT 48 + n, nombre, 'restaurante', date '2025-01-01' + floor(azar('rest' || n) * 150)::int
FROM unnest(ARRAY['Tacos El Güero','Fonda Lupita','La Parrilla 23','Birriería Don Chuy',
                  'Cocina Mary','El Asador Norteño','Tortas La Esquina','Antojitos Meche',
                  'Burger Barrio','Mesón del Valle','Pozolería Tere','Carnitas Beto'])
     WITH ORDINALITY AS t(nombre, n);

-- Tickets: más en fin de semana y en diciembre; cerrado 1 de enero y 25 de diciembre
INSERT INTO ventas (fecha, cliente_id, metodo_pago)
SELECT t.fecha, c.cliente_id,
       CASE WHEN azar('pago' || t.k) < 0.52 THEN 'efectivo'
            WHEN azar('pago' || t.k) < 0.88 THEN 'tarjeta'
            ELSE 'transferencia' END
FROM (
  SELECT d::date || '-' || n AS k,
         d + interval '8 hours' + floor(azar('hora' || d::date || '-' || n) * 660) * interval '1 minute' AS fecha
  FROM generate_series(timestamp '2025-01-02', timestamp '2025-12-31', interval '1 day') AS d
  CROSS JOIN LATERAL generate_series(1, (
      28 + floor(azar('dia' || d::date) * 10)
         + CASE WHEN extract(isodow FROM d) >= 6 THEN 18 ELSE 0 END
         + CASE WHEN extract(month  FROM d) = 12 THEN 12 ELSE 0 END)::int) AS n
  WHERE d::date <> date '2025-12-25'
) AS t
LEFT JOIN clientes AS c
       ON azar('conocido' || t.k) < 0.45
      AND c.cliente_id = 1 + floor(azar('cliente' || t.k) * 57)::int   -- 58, 59 y 60 nunca compran
      AND c.fecha_alta <= t.fecha::date
      AND (azar('baja' || c.cliente_id) > 0.4                          -- 40% deja de venir
           OR t.fecha::date < c.fecha_alta + 30 + floor(azar('vida' || c.cliente_id) * 120)::int)
ORDER BY t.fecha, t.k;

-- Renglones: de 1 a 4 productos; restaurantes compran más kilos;
-- antes de julio el precio era 6% menor
INSERT INTO venta_detalle
SELECT v.venta_id, p.producto_id,
       round((0.3 + azar('kg' || v.venta_id || '-' || r) * 1.7)::numeric
             * CASE WHEN c.tipo = 'restaurante' THEN 6 ELSE 1 END, 3),
       CASE WHEN v.fecha < '2025-07-01' THEN round(p.precio_kg * 0.94, 2) ELSE p.precio_kg END,
       p.costo_kg
FROM ventas AS v
LEFT JOIN clientes AS c USING (cliente_id)
CROSS JOIN LATERAL generate_series(1, 1 + floor(azar('lineas' || v.venta_id) * 4)::int) AS r
JOIN productos AS p
  ON p.producto_id = 1 + floor(power(azar('prod' || v.venta_id || '-' || r), 1.5) * 19)::int
ORDER BY v.venta_id, r
ON CONFLICT DO NOTHING;                            -- si se repite el producto, se ignora

INSERT INTO merma
SELECT m::date, p.producto_id, round((azar('merma' || m::date || p.producto_id) * 9)::numeric, 3)
FROM generate_series(timestamp '2025-01-01', timestamp '2025-12-01', interval '1 month') AS m
CROSS JOIN productos AS p;

ANALYZE;