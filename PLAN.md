# Planeación de Promofy

Lista de trabajo pendiente, en orden de prioridad aproximada. Se actualiza cuando algo se termina o se agrega.

## En curso

- **Blog: 36 guías nuevas** (6 por categoría, español e inglés, con portadas). Listas: marketing local, promociones y restaurantes (18). Faltan: fidelización, ahorro y guías de Promofy (18).
- **Contacto con negocios de CDMX**: lista de 300 negocios y borrador del mensaje de colaboración (primer año gratis) listos. Falta aprobar el texto y enviar por tandas.

## Siguiente: migrar el contenido a Payload CMS

Objetivo: editar el blog y los textos del sitio desde un CMS, sin cambiar el diseño ni las funciones actuales.

1. Instalar Payload 3 dentro del mismo proyecto Next.js (`web-dashboard/`), con el editor en `app.promofy.com.mx/cms`.
2. Base de datos: Postgres de Supabase con un esquema propio (`payload`), separado de las tablas de la app.
3. Colecciones:
   - Posts del blog (es/en, slug, título, descripción, cuerpo, portada, video, categoría, fecha, fecha de actualización, SEO).
   - Categorías del blog (es/en, slug, audiencia negocio/cliente).
   - Textos de la landing (es/en).
   - Páginas legales (privacidad, términos, eliminar cuenta, soporte).
   - Medios (portadas y videos), guardados en Supabase Storage o en `public/`.
4. Script de migración de los posts actuales (`src/lib/blog/posts/**`) a Payload, conservando todas las URLs.
5. El sitio público sigue como páginas estáticas en GitHub Pages: el build lee el contenido de Payload. Al publicar en el CMS se dispara un nuevo build (webhook a GitHub Actions).
6. Se mantienen: SEO (metadata, hreflang, JSON-LD, sitemap), AdSense, enlaces de afiliado y CTAs.
7. No se mueve a Payload: el panel de negocios, el super-admin ni la app móvil (siguen con Supabase: cuentas, promociones, cupones, QR, pedidos, citas, lealtad).

Lo que hace el dueño: poner `DATABASE_URI` y `PAYLOAD_SECRET` en el `.env` del VPS, y crear el primer usuario admin del CMS.

## Pendientes anteriores

- Ejecutar `supabase/apply_pending.sql` (migraciones 022 y 023: premios por nivel).
- Secretos de SMTP2GO en el VPS / GitHub Secrets.
- App (negocio): bandeja de pedidos y citas + ajustes.
- Push de pedidos y nueva build de la app.
- Ficha de Google Play: textos, capturas y gráfico destacado.
- Cartel con QR imprimible para negocios.
- SQL de limpieza de datos demo.
- Enlaces de redes sociales (`sameAs`) para el SEO de la organización.
- Correcciones de la revisión de diseño de la app: número invisible en "Validados hoy", descripción cortada en el detalle de la promo, botones principales en un solo color, promo repetida en el inicio, etiquetas cortadas en Estadísticas.
- AdSense: crear bloques de anuncios y pasar sus IDs para los espacios dentro del artículo.
- Enlaces de afiliado: pasar las URLs de los programas (terminal de pago, Canva, punto de venta, imprenta).
