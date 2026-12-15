# BCLEAN | Centro de Compras

Starter de aplicación web para comparar cotizaciones y generar listas/órdenes de compra.

## Decisiones implementadas
- Base de datos independiente en Supabase (PostgreSQL).
- Comparación usando exclusivamente precios sin IVA.
- Si una cotización se captura como precio con IVA, el trigger calcula el equivalente sin IVA usando la tasa registrada (por defecto 16%).
- El precio original se conserva en `precio_original`.
- Productos y proveedores son catálogos administrables; se pueden agregar relaciones producto-proveedor.
- Historial de cotizaciones: cada actualización se registra como una fila nueva.
- Lista de compra manual, con proveedor elegido por renglón.
- Esquema para separar órdenes por proveedor y detalle de órdenes.

## Estructura
- `index.html`, `src/`: interfaz web.
- `supabase/schema.sql`: tablas, relaciones, trigger de IVA, vista comparativa y políticas RLS iniciales.
- `scripts/*.csv`: datos iniciales derivados del Excel `PRECIOS DE COMPRA BCLEAN.xlsx`.
- `IMPORTACION.md`: pasos para cargar el catálogo y cotizaciones.

## Ejecutar localmente
Requiere Node.js 20+.

```bash
npm install
cp .env.example .env
npm run dev
```

Configura `VITE_SUPABASE_URL` y `VITE_SUPABASE_ANON_KEY` en `.env`.
No coloques nunca la `service_role` key en el navegador.

## Publicar
Sube el contenido del proyecto a un repositorio GitHub y conecta el repositorio a Vercel o Netlify.
Configura las variables de entorno en el proveedor de hosting.
Ejecuta primero `supabase/schema.sql` en el SQL Editor del proyecto Supabase.

## Importación
Consulta `IMPORTACION.md`. Los CSV preservan la hoja y fila de origen. Los registros sin precio numérico se conservan como cotizaciones sin precio y requieren completar el dato. Las claves conflictivas no deben fusionarse automáticamente.
