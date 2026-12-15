# Importación inicial desde PRECIOS DE COMPRA BCLEAN.xlsx

El proceso genera tres CSV en `scripts/`:
- `proveedores_iniciales.csv`: las diez pestañas del libro como proveedores.
- `productos_iniciales.csv`: productos únicos provisionales por combinación de clave + descripción.
- `cotizaciones_iniciales.csv`: una fila por producto/proveedor, conservando la hoja y fila de origen.

## Reglas de importación
1. El comparador utiliza `PRECIO SIN IVA` como precio base.
2. `PRECIO NETO` se conserva como dato original auxiliar; no se usa para sustituir el precio sin IVA.
3. Si posteriormente se captura un importe con IVA en la app, el trigger SQL calcula `precio_sin_iva = precio_original / 1.16`.
4. Las claves con descripciones diferentes requieren revisión humana antes de consolidarse.
5. Filas sin precio numérico se conservan y requieren completar el precio.
6. Los registros repetidos no se eliminan del CSV de cotizaciones: pueden representar observaciones históricas o capturas repetidas.

## Carga
Primero crea las tablas ejecutando `supabase/schema.sql`.
Carga proveedores y productos mediante Supabase Table Editor (CSV).
Después carga cotizaciones relacionando los IDs de producto y proveedor. Para una carga masiva automatizada, se recomienda ejecutar el script de importación administrativa con credenciales de servidor fuera del navegador; nunca poner la `service_role` key en la app pública.
