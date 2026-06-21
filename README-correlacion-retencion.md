# ¿El uso del producto predice la retención del cliente?
### Caso de análisis de correlación en SQL — Fabian Vergel Ojeda

## El contexto
Un banco con operación en Francia, España y Alemania quiere entender si la forma en que sus clientes **usan** sus productos bancarios (cuántos productos tienen, si están activos, cuánto saldo manejan, cuánto tiempo llevan) tiene relación con que **cancelen** su relación con el banco. Dataset de 10.000 clientes, ampliamente usado en formación profesional de analítica de datos.

## La pregunta de negocio
> Si quisiéramos predecir qué clientes están en riesgo de irse, ¿basta con mirar cuánto usan el producto?

## Lo que dice la correlación (y lo que no dice)
Calculé la correlación de Pearson entre cada métrica de uso y la cancelación, directamente en SQL (sin funciones estadísticas preconstruidas — la fórmula está escrita a mano en el archivo `.sql`):

| Métrica | Correlación con cancelación | Lectura de negocio |
|---|---|---|
| Cliente activo (usa el producto regularmente) | **-0.156** | A mayor actividad, menor cancelación. La más útil de las cuatro. |
| Saldo en cuenta | **+0.119** | Contraintuitivo: los clientes con *más* saldo cancelan un poco más. Son los que más le duele perder al banco. |
| Número de productos | **-0.048** | Prácticamente nula en línea recta — **pero esto es una trampa.** |
| Antigüedad (años como cliente) | **-0.014** | Irrelevante por sí sola. |

## El hallazgo real estaba escondido en la segmentación
La correlación de "número de productos" salió casi en cero, lo cual normalmente se leería como "no importa cuántos productos tenga el cliente". Pero la correlación solo detecta relaciones en línea recta — y aquí la relación real es muy fuerte, solo que no es lineal:

| Productos contratados | Clientes | % que cancela |
|---|---|---|
| 1 producto | 5.084 | 27.7% |
| **2 productos** | 4.590 | **7.6%** ← punto óptimo |
| 3 productos | 266 | 82.7% ← foco de riesgo |
| 4 productos | 60 | 100% ← foco de riesgo |

**Conclusión para el negocio:** el objetivo comercial correcto no es "vender más productos", es **llevar a cada cliente exactamente a dos productos**. El salto de 2 a 3 productos no es venta cruzada exitosa — es una señal de alarma (clientes que probablemente están en una situación financiera complicada, o que fueron forzados a contratar productos que no necesitaban). Ese grupo, aunque pequeño (326 clientes), merece una intervención de retención inmediata y dirigida.

Además, los clientes **activos** cancelan casi a la mitad de la tasa que los inactivos (14.3% vs. 26.9%) — la actividad real del cliente es una mejor señal de alerta temprana que cualquier conteo de productos.

## Por qué esto importa para una Cámara de Comercio o cualquier negocio basado en membresías
El mismo patrón aplica a cualquier modelo de suscripción o membresía: la correlación simple puede ocultar relaciones en forma de "U" o "campana" que solo aparecen al segmentar. Antes de concluir que una variable "no influye", vale la pena mirar el detalle por grupos.

## Archivo técnico
El análisis completo, con cada consulta SQL comentada y la fórmula de Pearson escrita manualmente, está en [`analisis-correlacion-retencion.sql`](./analisis-correlacion-retencion.sql).
