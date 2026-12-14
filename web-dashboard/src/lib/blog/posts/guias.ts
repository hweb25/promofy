import type { Post } from "../types";

const date = "2026-12-13";

export const GUIAS: Post[] = [
  {
    id: "que-es",
    category: "guias",
    image: "que-es-promofy-y-como-funciona",
    date,
    es: {
      slug: "que-es-promofy-y-como-funciona",
      title: "Qué es Promofy y cómo funciona (para negocios y clientes)",
      description:
        "Promofy muestra las ofertas de los negocios locales a la gente que está cerca. Así funciona para negocios (panel y QR) y para clientes (app y cupones).",
      imageAlt: "Panel web de Promofy junto a un celular con la app mostrando ofertas cercanas",
      body: `
**Promofy** conecta a los negocios de barrio con la gente que está cerca. El negocio publica una promoción desde su panel; la gente que está en la zona la ve en la app, pide su cupón y lo canjea en caja con un código QR. Así de sencillo. En esta guía te explicamos cómo funciona por los dos lados.

## Para negocios

### 1. Crea tu cuenta y da de alta tu negocio

Te registras gratis en el panel, agregas los datos de tu negocio (nombre, categoría, dirección, logo) y envías tu solicitud con tus datos fiscales y documentos. Mientras la revisamos, ya puedes subir tu menú y preparar promociones en borrador. Te explicamos el proceso en [cómo dar de alta tu negocio](post:solicitud).

### 2. Publica una promoción

Desde **Promociones** creas una oferta en minutos: puedes empezar con una plantilla o desde tu menú, elegir el tipo (porcentaje, monto, 2x1, 3x2, producto gratis o cumpleaños), subir una foto, definir días y horario y poner límites de cupones. Ves una vista previa de cómo se verá en la app antes de publicar. Paso a paso en [cómo crear tu primera promoción](post:primera).

### 3. La gente cercana la recibe

Promofy muestra tu promoción a la gente que está dentro de tu alcance: en la app, en el mapa y en notificaciones con la foto de tu oferta. El alcance depende de tu plan, desde 2 km hasta todo tu estado. Lo vemos en [planes de Promofy y su alcance](post:planes).

### 4. Validas el cupón en caja

El cliente te muestra su cupón. Lo escaneas con la cámara desde el panel (**Validar códigos**) o desde la app del negocio, o escribes su código de 8 caracteres. Ves su nombre y su foto y confirmas. Más en [cómo validar cupones con código QR](post:qr).

### 5. Mides los resultados

En **Estadísticas** ves alcance, aperturas, vistas, cupones canjeados, usos en tienda y conversión, por día y en rangos de 7, 30 o 90 días, y puedes exportarlo a CSV. Te explicamos cada número en [cómo leer tus estadísticas](post:estadisticas).

## Para clientes

### 1. Descarga la app y elige tus intereses

Al empezar eliges tu ciudad y lo que te interesa: comida, café, postres, belleza, bienestar y más. La app de Android ya está disponible y la de iPhone viene pronto.

### 2. Descubre ofertas cerca de ti

En el inicio ves lo que tienes **cerquita de ti**. Puedes recorrer las ofertas como tarjetas: **"¡Me late!"** la guarda en tus favoritos y **"Otro día"** la salta. También tienes un mapa con filtros por categoría y la opción **"Buscar en esta zona"** para ver otras partes de la ciudad.

### 3. Pide tu cupón

Tocas **"¡Quiero mi cupón!"** y la app genera un cupón con tu nombre y un código QR. Se guarda en **"Mis cupones"**, funciona sin internet y lo puedes guardar como imagen.

### 4. Canjéalo en el negocio

Muestras el QR en caja, el negocio lo escanea y listo: se aplica tu promoción. Más trucos en [cómo aprovechar las apps de descuentos](post:apps).

## Preguntas frecuentes

### ¿Cuánto cuesta para un negocio?

Hay un plan gratis (Local, hasta 2 km y una promoción activa) y planes de pago con más alcance y más promociones. Durante el lanzamiento, todos los planes se pueden elegir sin costo; revisa la sección de [precios](/#precios) para ver la oferta vigente.

### ¿Y para los clientes?

La app es gratis para los clientes.

### ¿Cuánto dura un cupón?

Un cupón vale hasta que termina la promoción o 30 días después de pedirlo, lo que pase primero.

> **Empieza hoy:** si tienes un negocio, [crea tu cuenta gratis](signup). Si buscas ofertas, descarga la app y elige tu ciudad.
`,
    },
    en: {
      slug: "what-is-promofy-and-how-it-works",
      title: "What Is Promofy and How Does It Work?",
      description:
        "Promofy shows local businesses' offers to people nearby. Here's how it works for businesses (dashboard and QR codes) and for customers (app and coupons).",
      imageAlt: "Promofy web dashboard next to a phone with the app showing nearby offers",
      body: `
**Promofy** connects neighbourhood businesses with the people around them. A business posts a promotion from its dashboard; people in the area see it in the app, claim the coupon and redeem it at the counter with a QR code. That's it. This guide explains how it works from both sides.

## For businesses

### 1. Create your account and register your business

You sign up for free on the dashboard, add your business details (name, category, address, logo) and send your application with your tax details and documents. While we review it, you can already upload your menu and prepare draft promotions. We explain the process in [how to register your business](post:solicitud).

### 2. Post a promotion

Under **Promotions** you create an offer in minutes: start from a template or from your menu, choose the type (percentage, amount, 2-for-1, 3-for-2, free item or birthday), upload a photo, set days and hours and cap the number of coupons. You see a preview of how it will look in the app before publishing. Step by step in [how to create your first promotion](post:primera).

### 3. People nearby get it

Promofy shows your promotion to people within your reach: in the app, on the map and in notifications with your offer's photo. Reach depends on your plan, from 2 km up to your whole state. See [Promofy plans and reach](post:planes).

### 4. You validate the coupon at the counter

The customer shows their coupon. You scan it with the camera from the dashboard (**Redeem codes**) or from the business app, or type their 8-character code. You see their name and photo and confirm. More in [how to validate coupons with a QR code](post:qr).

### 5. You measure the results

Under **Analytics** you see reach, opens, views, claimed coupons, in-store redemptions and conversion, per day and over 7, 30 or 90 days, and you can export it to CSV. We explain every number in [how to read your analytics](post:estadisticas).

## For customers

### 1. Download the app and choose your interests

When you start, you choose your city and what interests you: food, coffee, desserts, beauty, wellness and more. The Android app is available now and the iPhone app is coming soon. The app is currently in Spanish.

### 2. Discover offers near you

The home screen shows what's **close to you**. You can swipe through offers like cards: **"¡Me late!"** (I like it) saves it to your favourites and **"Otro día"** (another day) skips it. There's also a map with category filters and a **"Buscar en esta zona"** (search this area) button to explore other parts of the city.

### 3. Claim your coupon

Tap **"¡Quiero mi cupón!"** (I want my coupon) and the app creates a coupon in your name with a QR code. It's saved under **"Mis cupones"** (My coupons), works offline and can be saved as an image.

### 4. Redeem it at the business

Show the QR code at the counter, the business scans it and that's it: your promotion is applied. More tips in [how to get the most from deal apps](post:apps).

## Frequently asked questions

### How much does it cost a business?

There's a free plan (Local, up to 2 km and one live promotion) and paid plans with more reach and more promotions. During launch, every plan can be chosen at no cost; check the [pricing](/#precios) section for the current offer.

### And for customers?

The app is free for customers.

### How long does a coupon last?

A coupon is valid until the promotion ends or 30 days after it was claimed, whichever comes first.

> **Start today:** if you run a business, [create your free account](signup). If you're looking for deals, download the app and choose your city.
`,
    },
  },
  {
    id: "primera",
    category: "guias",
    image: "como-crear-tu-primera-promocion",
    date,
    es: {
      slug: "como-crear-tu-primera-promocion",
      title: "Cómo crear tu primera promoción en Promofy, paso a paso",
      description:
        "Guía paso a paso para publicar tu primera promoción en Promofy: plantilla o menú, tipo de oferta, foto, horario, límites de cupones y vista previa.",
      imageAlt: "Pantalla de promociones del panel de Promofy con el editor de una nueva oferta",
      body: `
Publicar tu primera promoción en Promofy toma unos minutos. En esta guía te llevamos paso a paso, con consejos para que tu oferta llame la atención y no te cueste de más.

## Antes de empezar

Necesitas:

- Tu cuenta de Promofy con tu negocio registrado. Si aún no la tienes, [crea tu cuenta gratis](signup) y revisa [cómo dar de alta tu negocio](post:solicitud).
- Una idea de oferta. Si no sabes cuál, revisa [25 ideas de promociones](post:ideas).
- Una foto real y bien iluminada del producto (máximo 5 MB).

## Paso 1: abre el editor

En tu panel entra a **Promociones** y toca **Nueva promoción**. Verás el editor a la izquierda y, a la derecha, la **vista previa en la app**: así se verá tu oferta en el celular de tus clientes mientras la editas.

## Paso 2: empieza con una plantilla o desde tu menú

Tienes dos atajos:

- **Empieza con una plantilla:** ejemplos listos (como un happy hour 2x1 o un postre gratis) que puedes ajustar.
- **Desde tu menú:** si ya subiste tu menú en **Menú y precios**, eliges un platillo y la promoción se llena con su nombre, foto y precio.

También puedes empezar desde cero.

## Paso 3: elige el tipo de oferta

- **% de descuento:** por ejemplo, 20% en tu desayuno.
- **$ de descuento:** un monto fijo.
- **2x1** y **3x2.**
- **Producto gratis.**
- **Cumpleaños:** tus clientes la pueden usar desde 7 días antes hasta 7 días después de su cumpleaños, una vez al año.

¿No sabes cuál conviene? Lee [2x1, descuento o regalo](post:tipos).

## Paso 4: título, descripción, foto y precio

- **Título:** corto y claro. "2x1 en cafés fríos" funciona mejor que "¡Promoción increíble!".
- **Descripción:** qué incluye y cualquier condición importante.
- **Imagen:** una foto real de tu producto. Evita imágenes con texto encima.
- **Precio normal (opcional):** ayuda a que el cliente vea cuánto ahorra.

## Paso 5: define el horario

En **Horario** eliges:

- **Empieza** y **Termina:** las fechas de la promoción.
- **Días activos:** por ejemplo, de lunes a jueves.
- **Diario desde / Diario hasta (opcional):** por ejemplo, de 4 a 7 pm.

Si quieres llenar tus horas flojas, éste es el paso clave. Más ideas en [cómo llenar tu restaurante entre semana](post:entre-semana).

## Paso 6: pon límites

En **Límites** defines:

- **Canjes totales:** cuántos cupones darás en total, o **Sin límite**. Cuando se acaban, la oferta aparece como agotada.
- **Por cliente:** cuántas veces la puede usar una misma persona (normalmente una).

Los límites protegen tu margen. Haz las cuentas con [cómo calcular si una promoción es rentable](post:rentable).

## Paso 7: revisa la vista previa y publica

Revisa que el título se lea bien, que la foto se vea antojable y que las condiciones sean claras. Después:

- **Publicar** para que salga en vivo, o
- **Guardar borrador** para terminarla después.

El número de promociones activas al mismo tiempo depende de tu plan: el plan Local permite una, el plan Zona hasta tres, y los planes Ciudad y Estado no tienen límite. Lo explicamos en [planes de Promofy y su alcance](post:planes).

## Paso 8: prepara a tu equipo

Antes de que lleguen los primeros clientes, enséñale a tu equipo a validar los cupones: [cómo validar cupones con código QR](post:qr).

## Después de publicar

- **Compártela** en tus redes y en tu pizarrón.
- **Revisa tus estadísticas** a los pocos días: alcance, vistas, cupones canjeados y usos en tienda. Te explicamos [cómo leer tus estadísticas](post:estadisticas).
- **Ajusta:** si casi nadie la pide, mejora la foto o la oferta; si la piden pero no la usan, revisa el horario o las condiciones.

> **Consejo:** desde la lista de promociones puedes pausar, editar o duplicar una promoción. Duplicar es la forma más rápida de crear una variante y comparar cuál funciona mejor.
`,
    },
    en: {
      slug: "how-to-create-your-first-promotion",
      title: "How to Create Your First Promotion on Promofy, Step by Step",
      description:
        "A step-by-step guide to publishing your first Promofy promotion: template or menu, offer type, photo, schedule, coupon limits and live preview.",
      imageAlt: "Promofy dashboard promotions screen with the editor for a new offer",
      body: `
Publishing your first promotion on Promofy takes a few minutes. This guide walks you through it step by step, with tips so your offer stands out without costing you too much.

## Before you start

You'll need:

- Your Promofy account with your business registered. If you don't have one yet, [create your free account](signup) and see [how to register your business](post:solicitud).
- An offer idea. If you're unsure, check [25 promotion ideas](post:ideas).
- A real, well-lit photo of the product (5 MB max).

## Step 1: open the editor

In your dashboard, go to **Promotions** and tap **New promotion**. You'll see the editor on the left and, on the right, the **live preview in the app**: how your offer will look on customers' phones as you edit.

## Step 2: start from a template or from your menu

You have two shortcuts:

- **Start from a template:** ready-made examples (like a 2-for-1 happy hour or a free dessert) you can adjust.
- **From your menu:** if you've uploaded your menu under **Menu & prices**, pick a dish and the promotion fills in with its name, photo and price.

You can also start from scratch.

## Step 3: choose the offer type

- **% off:** for example, 20% off your breakfast.
- **$ off:** a fixed amount.
- **2-for-1** and **3-for-2.**
- **Free item.**
- **Birthday:** customers can use it from 7 days before to 7 days after their birthday, once a year.

Not sure which one? Read [BOGO, discount or freebie](post:tipos).

## Step 4: title, description, photo and price

- **Title:** short and clear. "2-for-1 iced coffees" beats "Amazing deal!".
- **Description:** what's included and any important conditions.
- **Image:** a real photo of your product. Avoid images with text on top.
- **Regular price (optional):** helps customers see how much they save.

## Step 5: set the schedule

Under **Schedule** you choose:

- **Starts** and **Ends:** the promotion's dates.
- **Active days:** for example, Monday to Thursday.
- **Daily from / Daily until (optional):** for example, 4 to 7 pm.

If you want to fill slow hours, this is the key step. More ideas in [how to fill your restaurant on weekdays](post:entre-semana).

## Step 6: set limits

Under **Limits** you set:

- **Total redemptions:** how many coupons you'll give in total, or **Unlimited**. When they run out, the offer shows as sold out.
- **Per customer:** how many times the same person can use it (usually once).

Limits protect your margin. Run the numbers with [how to tell if a promotion is profitable](post:rentable).

## Step 7: check the preview and publish

Make sure the title reads well, the photo looks tempting and the conditions are clear. Then:

- **Publish** to go live, or
- **Save draft** to finish it later.

How many promotions can be live at once depends on your plan: Local allows one, Zone up to three, and City and State have no limit. We explain it in [Promofy plans and reach](post:planes).

## Step 8: brief your team

Before the first customers arrive, show your team how to validate coupons: [how to validate coupons with a QR code](post:qr).

## After publishing

- **Share it** on social media and your chalkboard.
- **Check your analytics** after a few days: reach, views, claimed coupons and in-store redemptions. Here's [how to read your analytics](post:estadisticas).
- **Adjust:** if hardly anyone claims it, improve the photo or the offer; if people claim it but don't use it, review the hours or conditions.

> **Tip:** from the promotions list you can pause, edit or duplicate a promotion. Duplicating is the fastest way to create a variant and compare which works better.
`,
    },
  },
  {
    id: "qr",
    category: "guias",
    image: "como-validar-cupones-con-codigo-qr",
    date,
    es: {
      slug: "como-validar-cupones-con-codigo-qr",
      title: "Cómo validar cupones con código QR en tu negocio",
      description:
        "Cómo canjear los cupones de Promofy en caja: escanear el QR desde el panel o la app del negocio, escribir el código de 8 caracteres y qué hacer si algo falla.",
      imageAlt: "Celular con un cupón QR junto a la pantalla del negocio que confirma el código válido",
      body: `
Validar un cupón de Promofy toma unos segundos. Esta guía es para ti y para tu equipo: cómo escanear el código, qué ves en pantalla y qué hacer si algo no sale como esperabas.

## Qué trae el cliente

El cliente llega con un cupón en su celular, dentro de la app de Promofy (en **"Mis cupones"**) o guardado como imagen. El cupón tiene:

- El nombre de la promoción y de tu negocio.
- Un **código QR**.
- Un **código de 8 caracteres** (letras y números, sin 0, O, 1 ni I para evitar confusiones).
- El nombre del cliente.

El cupón funciona aunque el cliente no tenga internet en ese momento.

## Opción 1: escanear desde el panel web

1. Entra a tu panel y abre **Validar códigos**.
2. Toca **Empezar a escanear** y permite el uso de la cámara.
3. Apunta al código QR del cliente.
4. Verás el resultado: el nombre y la foto del cliente y la promoción.
5. Confirma para aplicar la promoción.

En la misma pantalla aparecen los **códigos recientes**, para que veas lo que se ha canjeado.

## Opción 2: escanear desde la app del negocio

Si atiendes desde el celular, abre la app en modo negocio, entra al escáner, apunta al QR y toca **"Aplicar promoción"**. Es útil en mostradores pequeños o si no tienes computadora en caja.

## Opción 3: escribir el código

Si la cámara no funciona o el QR no se lee bien (pantalla rota, brillo bajo), escribe el **código de 8 caracteres** que aparece debajo del QR y revisa el código. El resultado es el mismo.

## Qué revisar antes de confirmar

- **Que sea la persona:** compara el nombre y la foto que ves en pantalla.
- **Que la promoción sea la correcta** y aplique en este día y horario.
- **Que el cliente pida lo que incluye la promoción.**

Si es una oferta de cumpleaños, al escanear verás la fecha del cliente.

## Qué hacer si algo falla

| Situación | Qué hacer |
|---|---|
| El código ya fue usado | Se muestra cuándo se canjeó. No se puede usar dos veces. |
| El cupón venció | Un cupón vale hasta que termina la promoción o 30 días después de pedirlo. |
| El código no se encuentra | Revisa que sea de tu negocio y que esté bien escrito. |
| No hay cámara | Escribe el código de 8 caracteres. |

Si tienes varias sucursales, puedes validar desde cualquiera de las tiendas de tu cuenta.

## Capacita a tu equipo en 5 minutos

1. Muestra dónde está **Validar códigos** en el panel o el escáner en la app.
2. Haz una prueba con un cupón tuyo.
3. Explica qué revisar antes de confirmar.
4. Acuerden qué decir si un cupón no aplica: con amabilidad y explicando por qué.

Una buena experiencia en caja es parte de que el cliente regrese; lee [atención al cliente en negocios pequeños](post:atencion).

## Después de validar

Cada cupón validado cuenta en tus estadísticas como **usado en tienda**. Así sabes exactamente cuántas personas llegaron por cada promoción. Te explicamos [cómo leer tus estadísticas](post:estadisticas) y, si quieres entender el sistema completo, [cupones digitales: cómo funcionan](post:cupones).
`,
    },
    en: {
      slug: "how-to-validate-coupons-with-a-qr-code",
      title: "How to Validate Coupons With a QR Code at Your Business",
      description:
        "How to redeem Promofy coupons at the counter: scan the QR code from the dashboard or business app, type the 8-character code and what to do if something fails.",
      imageAlt: "Phone with a QR coupon next to the business screen confirming a valid code",
      body: `
Validating a Promofy coupon takes a few seconds. This guide is for you and your team: how to scan the code, what you see on screen and what to do if something doesn't go as expected.

## What the customer brings

The customer arrives with a coupon on their phone, inside the Promofy app (under **"Mis cupones"**, My coupons) or saved as an image. The coupon shows:

- The name of the promotion and your business.
- A **QR code**.
- An **8-character code** (letters and numbers, without 0, O, 1 or I to avoid mix-ups).
- The customer's name.

The coupon works even if the customer has no internet at that moment.

## Option 1: scan from the web dashboard

1. Open your dashboard and go to **Redeem codes**.
2. Tap **Start scanning** and allow camera access.
3. Point at the customer's QR code.
4. You'll see the result: the customer's name and photo and the promotion.
5. Confirm to apply the promotion.

The same screen lists **recent codes**, so you can see what's been redeemed.

## Option 2: scan from the business app

If you work from your phone, open the app in business mode, go to the scanner, point at the QR code and tap **"Aplicar promoción"** (apply promotion). Handy for small counters or if there's no computer at the till.

## Option 3: type the code

If the camera doesn't work or the QR code won't read (cracked screen, low brightness), type the **8-character code** shown under the QR code and check it. The result is the same.

## What to check before confirming

- **That it's the right person:** compare the name and photo on screen.
- **That it's the right promotion** and it applies on this day and at this time.
- **That the customer is ordering what the promotion includes.**

For a birthday offer, you'll see the customer's birthday when you scan.

## What to do if something fails

| Situation | What to do |
|---|---|
| The code was already used | It shows when it was redeemed. It can't be used twice. |
| The coupon expired | A coupon is valid until the promotion ends or 30 days after claiming. |
| The code isn't found | Check that it's for your business and typed correctly. |
| No camera | Type the 8-character code. |

If you have several branches, you can validate from any of the stores on your account.

## Train your team in 5 minutes

1. Show them where **Redeem codes** is on the dashboard, or the scanner in the app.
2. Run a test with a coupon of your own.
3. Explain what to check before confirming.
4. Agree on what to say when a coupon doesn't apply: kindly, and explaining why.

A good experience at the till is part of what brings customers back; read [customer service for small businesses](post:atencion).

## After validating

Every validated coupon counts in your analytics as **redeemed in store**. That way you know exactly how many people came because of each promotion. Here's [how to read your analytics](post:estadisticas), and to understand the whole system, [digital coupons: how they work](post:cupones).
`,
    },
  },
  {
    id: "planes",
    category: "guias",
    image: "planes-de-promofy-alcance",
    date,
    es: {
      slug: "planes-de-promofy-alcance",
      title: "Planes de Promofy: qué alcance necesita tu negocio",
      description:
        "Comparamos los planes de Promofy (Local, Zona, Ciudad y Estado): alcance de las notificaciones, promociones activas y cómo elegir el plan correcto.",
      imageAlt: "Círculos de alcance de 2 km, 5 km, ciudad y estado junto a un celular con una oferta",
      body: `
En Promofy, tu plan define **hasta dónde llegan tus ofertas** y **cuántas promociones puedes tener activas al mismo tiempo**. Elegir bien depende de qué vendes y de qué tan lejos viene la gente por ti. Aquí te explicamos cada plan.

## Los cuatro planes

| Plan | Alcance | Promociones activas | Precio |
|---|---|---|---|
| Local | 2 km | 1 | Gratis |
| Zona | 5 km | Hasta 3 | $19 USD al mes |
| Ciudad | Toda tu ciudad | Sin límite | $49 USD al mes |
| Estado | Todo tu estado | Sin límite | $99 USD al mes |

> **Oferta de lanzamiento:** durante el lanzamiento, todos los planes se pueden elegir sin costo. Revisa la sección de [precios](/#precios) para ver si la oferta sigue vigente.

## Qué significa el alcance

El alcance es la distancia alrededor de tu negocio en la que Promofy avisa de tus ofertas a la gente que está cerca. Con el plan Local, por ejemplo, las notificaciones llegan a quien está a unos 2 km.

### Plan Local (2 km)

Para negocios a los que la gente llega caminando o en pocos minutos: cafeterías, panaderías, taquerías, tiendas de barrio. Incluye una promoción activa, estadísticas básicas y validación con código QR. Es ideal para empezar.

### Plan Zona (5 km)

Para restaurantes, bares, estéticas y negocios que atraen gente de las colonias vecinas. Llegas a más gente y puedes tener hasta tres promociones activas, por ejemplo una para la mañana, otra para la tarde y una de cumpleaños.

### Plan Ciudad

Para negocios de destino, por los que la gente cruza la ciudad: un spa, un restaurante especial, una experiencia, una tienda única. Promociones sin límite y estadísticas completas.

### Plan Estado

Para marcas con varias sucursales o que quieren llegar a todo el estado. Promociones sin límite y el mayor alcance.

## Cómo elegir tu plan

Hazte tres preguntas:

1. **¿Desde dónde vienen mis clientes?** Si casi todos son de tu colonia, el plan Local o Zona basta. Revisa [qué es el marketing de proximidad](post:proximidad).
2. **¿Cuántas promociones quiero al mismo tiempo?** Si quieres separar horarios o probar ofertas, necesitarás más de una.
3. **¿Tengo varias sucursales?** En Promofy puedes manejar varias tiendas desde la misma cuenta.

Consejo: empieza con el plan que te parezca natural, mide durante unas semanas y ajusta. Te explicamos qué números mirar en [cómo leer tus estadísticas](post:estadisticas).

## Preguntas frecuentes

### ¿Puedo cambiar de plan?

Sí, desde **Suscripción** en tu panel.

### ¿Los precios están en dólares?

Sí, los planes de pago se cobran en dólares estadounidenses (USD) cada mes.

### ¿Qué pasa si quiero más promociones activas que las de mi plan?

El panel no te dejará activar más de las que permite tu plan. Puedes pausar una para activar otra, guardar las demás como borrador o subir de plan.

## Empieza gratis

El plan Local es gratis: una promoción activa a 2 km, suficiente para probar Promofy en tu negocio. [Crea tu cuenta](signup) y publica tu primera oferta siguiendo [cómo crear tu primera promoción](post:primera).
`,
    },
    en: {
      slug: "promofy-plans-and-reach",
      title: "Promofy Plans: How Much Reach Does Your Business Need?",
      description:
        "We compare Promofy's plans (Local, Zone, City and State): notification reach, live promotions and how to choose the right plan for your business.",
      imageAlt: "Reach circles for 2 km, 5 km, city and state next to a phone showing an offer",
      body: `
On Promofy, your plan sets **how far your offers reach** and **how many promotions you can have live at once**. Choosing well depends on what you sell and how far people will travel for it. Here's each plan explained.

## The four plans

| Plan | Reach | Live promotions | Price |
|---|---|---|---|
| Local | 2 km | 1 | Free |
| Zone | 5 km | Up to 3 | $19 USD a month |
| City | Your whole city | Unlimited | $49 USD a month |
| State | Your whole state | Unlimited | $99 USD a month |

> **Launch offer:** during launch, every plan can be chosen at no cost. Check the [pricing](/#precios) section to see whether the offer is still on.

## What reach means

Reach is the distance around your business within which Promofy alerts nearby people to your offers. With the Local plan, for example, notifications go to people about 2 km away.

### Local plan (2 km)

For businesses people walk to or reach in a few minutes: coffee shops, bakeries, taco stands, corner shops. Includes one live promotion, basic analytics and QR code redemption. Ideal to get started.

### Zone plan (5 km)

For restaurants, bars, salons and businesses that draw people from neighbouring areas. You reach more people and can have up to three live promotions, for example one for mornings, one for afternoons and a birthday offer.

### City plan

For destination businesses people cross town for: a spa, a special restaurant, an experience, a unique shop. Unlimited promotions and full analytics.

### State plan

For brands with several branches or that want to reach the whole state. Unlimited promotions and the widest reach.

## How to choose your plan

Ask yourself three questions:

1. **Where do my customers come from?** If nearly all of them live nearby, Local or Zone is enough. See our [proximity marketing guide](post:proximidad).
2. **How many promotions do I want at once?** If you want to split time slots or test offers, you'll need more than one.
3. **Do I have several branches?** On Promofy you can manage several stores from one account.

Tip: start with the plan that feels natural, measure for a few weeks and adjust. We explain which numbers to watch in [how to read your analytics](post:estadisticas).

## Frequently asked questions

### Can I change plans?

Yes, from **Subscription** in your dashboard.

### Are prices in dollars?

Yes, paid plans are billed monthly in US dollars (USD).

### What if I want more live promotions than my plan allows?

The dashboard won't let you go live with more than your plan allows. You can pause one to activate another, keep the rest as drafts or upgrade your plan.

## Start for free

The Local plan is free: one live promotion within 2 km, enough to try Promofy at your business. [Create your account](signup) and post your first offer with [how to create your first promotion](post:primera).
`,
    },
  },
  {
    id: "estadisticas",
    category: "guias",
    image: "como-leer-tus-estadisticas",
    date,
    es: {
      slug: "como-leer-tus-estadisticas",
      title: "Cómo leer tus estadísticas en Promofy y mejorar tus ofertas",
      description:
        "Qué significa cada número de tus estadísticas (alcance, aperturas, vistas, canjes, usos en tienda y conversión) y qué hacer cuando uno está bajo.",
      imageAlt: "Pantalla de estadísticas del panel de Promofy con gráficas de alcance y canjes",
      body: `
Publicar una promoción es la mitad del trabajo. La otra mitad es saber **qué pasó**: cuánta gente la vio, cuántos la quisieron y cuántos llegaron. En la sección **Estadísticas** de tu panel tienes todo eso. Aquí te explicamos cómo leerlo y qué hacer con cada número.

## El recorrido de una oferta

Piensa en tu promoción como un embudo. En cada paso, algunas personas avanzan y otras se quedan:

1. **Alcance:** a cuántas personas les llegó la notificación de tu oferta.
2. **Abiertas:** cuántas abrieron la notificación. La **tasa de apertura** es abiertas ÷ alcance.
3. **Vistas:** cuántas veces se vio tu promoción en la app.
4. **Canjeadas:** cuántas personas pidieron su cupón.
5. **Usadas en tienda:** cuántos cupones se validaron en tu negocio.
6. **Conversión:** qué parte de quienes vieron tu oferta terminó usándola en tienda.

En el panel ves este **embudo de conversión** para cada promoción.

## Elige el periodo

Puedes ver los últimos **7, 30 o 90 días**. Para una promoción nueva, revisa a los 7 días; para comparar ofertas, usa 30 o 90.

## Qué hacer cuando un número está bajo

| Si está bajo… | Probablemente… | Prueba… |
|---|---|---|
| Alcance | Poca gente en tu radio o en tu horario | Revisar días y horario, o un plan con más alcance |
| Tasa de apertura | El título o la foto no llaman | Un título más concreto y una foto más antojable |
| Vistas → canjeadas | La oferta no convence | Una oferta más clara o más atractiva |
| Canjeadas → usadas en tienda | Algo frena la visita | Revisar horario, vigencia y condiciones |

Ideas para mejorar la oferta en [2x1, descuento o regalo](post:tipos) y [25 ideas de promociones](post:ideas).

## Rendimiento en el tiempo

La gráfica de **rendimiento en el tiempo** muestra cada número día por día. Úsala para:

- Ver qué días funciona mejor tu oferta.
- Detectar el efecto de compartirla en redes.
- Comparar antes y después de un cambio (foto, título, horario).

## Horas con más movimiento

Esta vista te dice a qué horas se mueve más tu promoción. Si casi todo pasa de 1 a 3 pm, quizá te conviene concentrar ahí tu oferta, o al contrario, crear otra para tus horas flojas. Lee [cómo llenar tu restaurante entre semana](post:entre-semana).

## Actividad en vivo

En Estadísticas también ves la actividad reciente: cupones pedidos y canjes conforme pasan. Es útil para saber, en pleno día, si tu oferta está funcionando.

## Exporta tus datos

Con **Exportar CSV** descargas tus números para analizarlos en una hoja de cálculo, compararlos con tus ventas o calcular tu [tasa de recompra](post:recompra).

## Compara con tus ventas

Las estadísticas te dicen cuántos llegaron por la promoción. Para saber si fue rentable, compáralas con lo que vendiste en ese horario y con el costo de la oferta. Te enseñamos en [cómo calcular si una promoción es rentable](post:rentable).

## Un hábito semanal

Diez minutos a la semana bastan:

1. Revisa el embudo de tu promoción activa.
2. Identifica el paso donde más gente se queda.
3. Cambia **una sola cosa** (foto, título, horario u oferta).
4. Compara la semana siguiente.

Pequeños ajustes constantes hacen una gran diferencia. Si aún no tienes promociones, empieza con [cómo crear tu primera promoción](post:primera).
`,
    },
    en: {
      slug: "how-to-read-your-analytics",
      title: "How to Read Your Promofy Analytics and Improve Your Offers",
      description:
        "What each number in your analytics means (reach, opens, views, claims, in-store redemptions and conversion) and what to do when one is low.",
      imageAlt: "Promofy dashboard analytics screen with reach and redemption charts",
      body: `
Publishing a promotion is half the job. The other half is knowing **what happened**: how many people saw it, how many wanted it and how many came in. The **Analytics** section of your dashboard has all of that. Here's how to read it and what to do with each number.

## An offer's journey

Think of your promotion as a funnel. At each step some people move on and others drop off:

1. **Reach:** how many people received your offer's notification.
2. **Opened:** how many opened the notification. The **open rate** is opened ÷ reach.
3. **Views:** how many times your promotion was seen in the app.
4. **Claimed:** how many people claimed the coupon.
5. **Redeemed in store:** how many coupons were validated at your business.
6. **Conversion:** what share of people who saw your offer ended up using it in store.

The dashboard shows this **conversion funnel** for each promotion.

## Pick the period

You can view the last **7, 30 or 90 days**. For a new promotion, check after 7 days; to compare offers, use 30 or 90.

## What to do when a number is low

| If it's low… | Probably… | Try… |
|---|---|---|
| Reach | Few people in your radius or time slot | Reviewing days and hours, or a plan with more reach |
| Open rate | The title or photo doesn't grab attention | A more specific title and a more tempting photo |
| Views → claimed | The offer doesn't convince | A clearer or more attractive offer |
| Claimed → redeemed in store | Something is stopping the visit | Reviewing hours, expiry and conditions |

Ideas to improve your offer in [BOGO, discount or freebie](post:tipos) and [25 promotion ideas](post:ideas).

## Performance over time

The **performance over time** chart shows each number day by day. Use it to:

- See which days your offer works best.
- Spot the effect of sharing it on social media.
- Compare before and after a change (photo, title, hours).

## Busiest hours

This view shows when your promotion gets the most activity. If almost everything happens from 1 to 3 pm, you might focus your offer there or, the other way round, create another one for your slow hours. Read [how to fill your restaurant on weekdays](post:entre-semana).

## Live activity

Analytics also shows recent activity: coupons claimed and redemptions as they happen. Useful to know, mid-day, whether your offer is working.

## Export your data

With **Export CSV** you download your numbers to analyse in a spreadsheet, compare with your sales or work out your [repeat purchase rate](post:recompra).

## Compare with your sales

Analytics tell you how many people came because of the promotion. To know if it was profitable, compare that with what you sold in that time slot and the cost of the offer. We show you how in [how to tell if a promotion is profitable](post:rentable).

## A weekly habit

Ten minutes a week is enough:

1. Check the funnel for your live promotion.
2. Find the step where most people drop off.
3. Change **one thing only** (photo, title, hours or offer).
4. Compare the following week.

Small, steady tweaks make a big difference. If you don't have promotions yet, start with [how to create your first promotion](post:primera).
`,
    },
  },
  {
    id: "solicitud",
    category: "guias",
    image: "como-dar-de-alta-tu-negocio",
    date,
    es: {
      slug: "como-dar-de-alta-tu-negocio",
      title: "Cómo dar de alta tu negocio en Promofy: requisitos y pasos",
      description:
        "Qué necesitas para registrar tu negocio en Promofy: datos fiscales de tu Constancia de Situación Fiscal, persona de contacto, documentos y cómo se revisa.",
      imageAlt: "Formulario de solicitud de alta de negocio con datos fiscales y documentos",
      body: `
Para que tus promociones lleguen a la gente, primero revisamos que tu negocio sea real y esté en regla. El proceso se hace completo desde tu panel, en **Solicitud y contrato**. Aquí te explicamos qué necesitas y cómo funciona.

## Antes de empezar: ten esto a la mano

- Tu **Constancia de Situación Fiscal** del SAT, actualizada.
- Una **identificación oficial** del titular o representante.
- Un **comprobante de domicilio** del negocio.
- Si eres persona moral: **acta constitutiva** o poder del representante.
- Una **foto de la fachada** de tu negocio.

Puedes subir los documentos en PDF o como foto.

## Paso 1: datos fiscales

Llénalos **exactamente como aparecen en tu Constancia de Situación Fiscal**:

- **Tipo de contribuyente:** persona física o persona moral.
- **Nombre o razón social** y **RFC**.
- **Código postal fiscal** (5 dígitos).
- **Régimen fiscal**, por ejemplo 612 (personas físicas con actividades empresariales), 626 (Régimen Simplificado de Confianza, RESICO) o 601 (general de ley personas morales), entre otros.
- **Uso del CFDI**, por ejemplo G03 (gastos en general).
- **Correo para facturas** (opcional).

> **Consejo:** copia los datos tal cual vienen en tu constancia, incluyendo acentos y abreviaturas. Si no coinciden, puede que te pidamos corregirlos.

## Paso 2: persona de contacto

Nombre completo, puesto, teléfono o WhatsApp y correo de la persona con la que podemos hablar sobre el negocio.

## Paso 3: documentos

Sube los documentos de la lista. Los marcados con asterisco son obligatorios; sin ellos no se puede enviar la solicitud.

## Paso 4: guarda y envía

Puedes **guardar el borrador** y terminar después. Cuando todo esté listo, toca **Enviar solicitud**.

## Mientras revisamos tu solicitud

No tienes que esperar con los brazos cruzados. Mientras está en revisión puedes:

- **Subir tu menú** en Menú y precios.
- **Preparar promociones** como borrador; mira [cómo crear tu primera promoción](post:primera).
- **Agregar tu logo** y completar el perfil de tu negocio.

## Los estados de tu solicitud

| Estado | Qué significa |
|---|---|
| En revisión | Estamos revisando tus datos y documentos. |
| Aprobada | ¡Listo! Sólo falta aceptar el contrato. |
| Cambios solicitados | Hay algo que corregir; te decimos qué y la vuelves a enviar. |
| No aprobada | No pudimos aprobarla; te explicamos el motivo. |

Te avisamos por correo cuando tu solicitud sea revisada.

## Paso 5: acepta el contrato y sal en vivo

Cuando tu solicitud es aprobada:

1. Descarga la **guía y el contrato** en PDF y léelos.
2. Acepta el contrato escribiendo tu nombre completo, que cuenta como tu firma.
3. Tu negocio queda activo y tus promociones pueden publicarse.

## ¿Tienes varias sucursales?

Puedes agregar varias tiendas a tu cuenta. Para cada sucursal puedes **copiar los datos fiscales de otra de tus tiendas** y sólo subir los documentos de esa sucursal.

## Preguntas frecuentes

### ¿Cuánto tarda la revisión?

Depende de cuántas solicitudes haya y de que los datos estén completos. Revisar que todo coincida con tu constancia ayuda a que sea más rápido.

### ¿Por qué piden datos fiscales?

Para confirmar que el negocio existe y está registrado, y para la facturación de los planes de pago.

### ¿Puedo empezar con el plan gratis?

Sí. Puedes elegir el plan Local, que es gratis; revisa [planes de Promofy y su alcance](post:planes).

> **¿Listo?** [Crea tu cuenta](signup) y empieza tu solicitud. Si quieres conocer todo el sistema antes, lee [qué es Promofy y cómo funciona](post:que-es).
`,
    },
    en: {
      slug: "how-to-register-your-business",
      title: "How to Register Your Business on Promofy: Requirements and Steps",
      description:
        "What you need to register a business in Mexico on Promofy: tax details from your SAT tax status certificate, a contact person, documents and how it's reviewed.",
      imageAlt: "Business application form with tax details and documents",
      body: `
Before your promotions reach people, we check that your business is real and in good standing. The whole process happens in your dashboard, under **Application & contract**. Here's what you need and how it works. (The application uses Mexican tax details from the SAT, Mexico's tax authority.)

## Before you start: have these ready

- Your up-to-date **Constancia de Situación Fiscal** (tax status certificate) from the SAT.
- An **official ID** of the owner or legal representative.
- A **proof of address** for the business.
- For companies (persona moral): the **articles of incorporation** or the representative's power of attorney.
- A **photo of your storefront**.

You can upload documents as PDFs or photos.

## Step 1: tax details

Fill them in **exactly as they appear on your Constancia de Situación Fiscal**:

- **Taxpayer type:** individual (persona física) or company (persona moral).
- **Name or legal name** and **RFC** (tax ID).
- **Tax postcode** (5 digits).
- **Tax regime**, for example 612 (individuals with business activities), 626 (RESICO, the simplified trust regime) or 601 (general regime for companies), among others.
- **CFDI use**, for example G03 (general expenses).
- **Invoice email** (optional).

> **Tip:** copy the details exactly as they appear on your certificate, including accents and abbreviations. If they don't match, we may ask you to correct them.

## Step 2: contact person

Full name, position, phone or WhatsApp and email of the person we can talk to about the business.

## Step 3: documents

Upload the documents on the list. Those marked with an asterisk are required; without them the application can't be sent.

## Step 4: save and send

You can **save a draft** and finish later. When everything is ready, tap **Send application**.

## While we review your application

No need to wait around. While it's in review you can:

- **Upload your menu** under Menu & prices.
- **Prepare promotions** as drafts; see [how to create your first promotion](post:primera).
- **Add your logo** and complete your business profile.

## Application statuses

| Status | What it means |
|---|---|
| In review | We're checking your details and documents. |
| Approved | Done! You just need to accept the contract. |
| Changes requested | Something needs fixing; we tell you what and you send it again. |
| Not approved | We couldn't approve it; we explain why. |

We email you when your application has been reviewed.

## Step 5: accept the contract and go live

Once your application is approved:

1. Download the **guide and contract** (PDF) and read them.
2. Accept the contract by typing your full name, which counts as your signature.
3. Your business goes live and your promotions can be published.

## Several branches?

You can add several stores to your account. For each branch you can **copy the tax details from another of your stores** and only upload that branch's documents.

## Frequently asked questions

### How long does the review take?

It depends on how many applications there are and whether the details are complete. Making sure everything matches your certificate helps speed it up.

### Why do you ask for tax details?

To confirm the business exists and is registered, and for invoicing paid plans.

### Can I start on the free plan?

Yes. You can choose the Local plan, which is free; see [Promofy plans and reach](post:planes).

> **Ready?** [Create your account](signup) and start your application. To understand the whole system first, read [what is Promofy and how it works](post:que-es).
`,
    },
  },
];
