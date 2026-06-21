/* ============================================================
   CASO: ¿El uso del producto predice la retención del cliente?
   ------------------------------------------------------------
   Banco multinacional con operación en Francia, España y Alemania.
   10,000 clientes. Dataset profesional usado en formación de
   analítica de datos (linaje SuperDataScience / Kaggle), con
   variables reales de comportamiento bancario.

   Pregunta de negocio:
   ¿Qué tan fuerte es la relación entre el uso del producto
   (número de productos, actividad de la cuenta, saldo, antigüedad)
   y la probabilidad de que un cliente cancele su relación con el banco?

   Autor: Fabian Vergel Ojeda
   ============================================================ */


/* ------------------------------------------------------------
   0. ESTRUCTURA DE LA TABLA
   (Datos importados desde el CSV fuente a esta tabla)
   ------------------------------------------------------------ */
CREATE TABLE IF NOT EXISTS customers (
    customer_id        INTEGER PRIMARY KEY,
    credit_score        INTEGER,
    geography            TEXT,
    gender               TEXT,
    age                  INTEGER,
    tenure               INTEGER,   -- años como cliente del banco
    balance              REAL,      -- saldo en cuenta
    num_of_products      INTEGER,   -- productos bancarios contratados (1 a 4)
    has_credit_card      INTEGER,   -- 1 = tiene tarjeta de crédito
    is_active_member     INTEGER,   -- 1 = cliente activo (usa el producto regularmente)
    estimated_salary     REAL,
    exited               INTEGER    -- 1 = canceló su relación con el banco
);


/* ------------------------------------------------------------
   1. PANORAMA GENERAL: ¿cuántos clientes retenemos?
   ------------------------------------------------------------ */
SELECT
    COUNT(*)                                                   AS total_clientes,
    SUM(CASE WHEN exited = 0 THEN 1 ELSE 0 END)                AS clientes_retenidos,
    SUM(CASE WHEN exited = 1 THEN 1 ELSE 0 END)                AS clientes_cancelados,
    ROUND(100.0 * SUM(CASE WHEN exited = 0 THEN 1 ELSE 0 END)
          / COUNT(*), 1)                                       AS pct_retencion
FROM customers;
-- Resultado real: 79.6% de retención (7,963 de 10,000 clientes)


/* ------------------------------------------------------------
   2. USO PROMEDIO DEL PRODUCTO: clientes retenidos vs. cancelados
   ------------------------------------------------------------ */
SELECT
    exited,
    ROUND(AVG(num_of_products), 2)            AS productos_promedio,
    ROUND(100.0 * AVG(is_active_member), 1)   AS pct_clientes_activos,
    ROUND(AVG(balance), 0)                    AS saldo_promedio,
    ROUND(AVG(tenure), 2)                     AS antiguedad_promedio_anios,
    ROUND(AVG(credit_score), 0)               AS score_crediticio_promedio
FROM customers
GROUP BY exited;


/* ------------------------------------------------------------
   3. CORRELACIÓN DE PEARSON (fórmula manual en SQL puro)
   ------------------------------------------------------------
   SQLite no tiene una función CORR() nativa, así que la
   calculamos directamente con la fórmula estadística:

       r = (n·Σxy − Σx·Σy) / √[(n·Σx² − (Σx)²)·(n·Σy² − (Σy)²)]

   Aquí "y" siempre es la cancelación (exited).
   ------------------------------------------------------------ */
SELECT
    ROUND((
        COUNT(*) * SUM(num_of_products * 1.0 * exited)
        - SUM(num_of_products * 1.0) * SUM(exited * 1.0)
    ) / SQRT(
        (COUNT(*) * SUM(num_of_products * 1.0 * num_of_products) - SUM(num_of_products * 1.0) * SUM(num_of_products * 1.0))
        * (COUNT(*) * SUM(exited * 1.0 * exited) - SUM(exited * 1.0) * SUM(exited * 1.0))
    ), 4) AS correlacion_num_productos,

    ROUND((
        COUNT(*) * SUM(is_active_member * 1.0 * exited)
        - SUM(is_active_member * 1.0) * SUM(exited * 1.0)
    ) / SQRT(
        (COUNT(*) * SUM(is_active_member * 1.0 * is_active_member) - SUM(is_active_member * 1.0) * SUM(is_active_member * 1.0))
        * (COUNT(*) * SUM(exited * 1.0 * exited) - SUM(exited * 1.0) * SUM(exited * 1.0))
    ), 4) AS correlacion_miembro_activo,

    ROUND((
        COUNT(*) * SUM(balance * 1.0 * exited)
        - SUM(balance * 1.0) * SUM(exited * 1.0)
    ) / SQRT(
        (COUNT(*) * SUM(balance * 1.0 * balance) - SUM(balance * 1.0) * SUM(balance * 1.0))
        * (COUNT(*) * SUM(exited * 1.0 * exited) - SUM(exited * 1.0) * SUM(exited * 1.0))
    ), 4) AS correlacion_saldo,

    ROUND((
        COUNT(*) * SUM(tenure * 1.0 * exited)
        - SUM(tenure * 1.0) * SUM(exited * 1.0)
    ) / SQRT(
        (COUNT(*) * SUM(tenure * 1.0 * tenure) - SUM(tenure * 1.0) * SUM(tenure * 1.0))
        * (COUNT(*) * SUM(exited * 1.0 * exited) - SUM(exited * 1.0) * SUM(exited * 1.0))
    ), 4) AS correlacion_antiguedad

FROM customers;
-- Resultado real:
--   num_of_products      ->  -0.0478   (prácticamente nula en línea recta)
--   is_active_member      ->  -0.1561   (débil-moderada: a más actividad, menos cancelación)
--   balance                ->   0.1185   (débil, pero contraintuitiva: a más saldo, más cancelación)
--   tenure                  ->  -0.0140   (irrelevante)


/* ------------------------------------------------------------
   4. POR QUÉ "NÚMERO DE PRODUCTOS" SALE CASI EN CERO
   ------------------------------------------------------------
   La correlación lineal esconde una relación real pero NO lineal.
   Esta segmentación la destapa.
   ------------------------------------------------------------ */
SELECT
    num_of_products,
    COUNT(*)                                            AS clientes,
    ROUND(100.0 * SUM(exited) / COUNT(*), 1)            AS pct_cancelacion
FROM customers
GROUP BY num_of_products
ORDER BY num_of_products;
-- Resultado real:
--   1 producto   -> 27.7% de cancelación   (5,084 clientes)
--   2 productos  ->  7.6% de cancelación   (4,590 clientes)  <- punto óptimo
--   3 productos  -> 82.7% de cancelación   (  266 clientes)  <- foco de riesgo
--   4 productos  -> 100%  de cancelación   (   60 clientes)  <- foco de riesgo


/* ------------------------------------------------------------
   5. ACTIVIDAD REAL DEL CLIENTE (uso) vs. CANCELACIÓN
   ------------------------------------------------------------ */
SELECT
    is_active_member,
    COUNT(*)                                  AS clientes,
    ROUND(100.0 * SUM(exited) / COUNT(*), 1)  AS pct_cancelacion
FROM customers
GROUP BY is_active_member;
-- Resultado real:
--   Inactivo  -> 26.9% de cancelación
--   Activo    -> 14.3% de cancelación  (casi la mitad)
