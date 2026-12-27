import type { Post } from "../../types";

const date = "2026-12-27";

export const RESTAURANTES_2: Post[] = [
  {
    id: "rs-costo-platillo",
    category: "restaurantes",
    image: "como-calcular-el-costo-de-un-platillo",
    date,
    es: {
      slug: "como-calcular-el-costo-de-un-platillo",
      title: "Cómo calcular el costo de un platillo y ponerle precio (food cost paso a paso)",
      description:
        "Aprende a calcular el costo real de cada platillo con receta estándar, merma y food cost. Ejemplo completo con tacos, tabla de cálculo y cómo fijar el precio de venta.",
      imageAlt: "Portada: cómo calcular el costo de un platillo, con la pantalla del menú en Promofy",
      body: `
Muchos restaurantes ponen precios "a ojo" o copiando al de enfrente. El problema es que, sin saber cuánto cuesta cada platillo, **no sabes cuáles te dejan dinero y cuáles te lo quitan**. Calcular el costo es más sencillo de lo que parece y lo haces una vez por platillo.

## Qué es el food cost

El **food cost** (costo de alimentos) es el porcentaje del precio de venta que se va en ingredientes.

**Food cost % = costo de ingredientes del platillo ÷ precio de venta × 100**

Si un platillo cuesta $30 en ingredientes y lo vendes en $100, tu food cost es del 30%.

Como referencia general, muchos restaurantes buscan un food cost de entre **25% y 35%**, pero depende del tipo de negocio:

| Tipo de negocio | Food cost habitual |
|---|---|
| Cafetería (bebidas) | 15% a 25% |
| Taquería, comida rápida | 25% a 35% |
| Restaurante casual | 28% a 35% |
| Mariscos, cortes | 35% a 45% |
| Bar (bebidas preparadas) | 18% a 25% |

## Paso 1: escribe la receta estándar

Cada platillo necesita una receta con **cantidades exactas por porción**. Sin esto, cada cocinero sirve distinto y el costo cambia todos los días.

Ejemplo: **orden de 4 tacos al pastor**

| Ingrediente | Cantidad por orden |
|---|---|
| Carne al pastor (cruda, marinada) | 160 g |
| Tortillas de maíz | 4 piezas |
| Piña | 20 g |
| Cebolla y cilantro | 25 g |
| Salsa | 30 ml |
| Limón | ½ pieza |

## Paso 2: calcula el costo por unidad de cada ingrediente

Toma el precio de compra y divídelo entre la unidad que usas.

- Carne: compras 1 kg a $160 → $0.16 por gramo.
- Tortillas: kilo de $24 con unas 30 piezas → $0.80 por pieza.
- Piña: pieza de $40 con 1 kg aprovechable → $0.04 por gramo.

## Paso 3: considera la merma

La **merma** es lo que se pierde al limpiar, cocinar o cortar. La carne al pastor pierde peso al cocinarse; la piña tiene cáscara y corazón.

**Costo real = costo por unidad ÷ (1 − % de merma)**

Si la carne pierde un 30% al cocinarse y quieres servir 160 g cocidos, necesitas unos 229 g crudos. Mide tu merma real pesando antes y después durante una semana.

## Paso 4: suma el costo total del platillo

| Ingrediente | Cantidad | Costo unitario | Costo |
|---|---|---|---|
| Carne (con merma) | 229 g | $0.16/g | $36.60 |
| Tortillas | 4 | $0.80 | $3.20 |
| Piña | 20 g | $0.04/g | $0.80 |
| Cebolla y cilantro | 25 g | $0.03/g | $0.75 |
| Salsa | 30 ml | $0.05/ml | $1.50 |
| Limón | ½ | $1.00 | $0.50 |
| **Total ingredientes** | | | **$43.35** |

Agrega un 3% a 5% para lo que no mides exacto (aceite, sal, servilletas): **unos $45**.

## Paso 5: fija el precio de venta

**Precio = costo del platillo ÷ food cost objetivo**

Con un food cost objetivo del 30%: $45 ÷ 0.30 = **$150**.

Si en tu zona la orden se vende en $120, tu food cost sería del 37.5%. Tienes tres caminos:

1. **Ajustar la porción** (4 tacos con 140 g en lugar de 160 g).
2. **Negociar con proveedores** o comprar por volumen.
3. **Compensar** con bebidas y extras que tienen margen alto.

## El margen de contribución: lo que de verdad importa

El porcentaje no lo es todo. Lo que paga la renta son **pesos**.

| Platillo | Costo | Precio | Food cost | Margen en pesos |
|---|---|---|---|---|
| Agua fresca | $5 | $30 | 17% | $25 |
| Tacos al pastor | $45 | $130 | 35% | $85 |
| Quesadilla | $18 | $60 | 30% | $42 |
| Orden de costilla | $95 | $220 | 43% | $125 |

La costilla tiene el food cost más alto, pero deja más pesos por venta. Por eso conviene revisar **food cost y margen en pesos** juntos. Con esta tabla puedes hacer la ingeniería de menú que explicamos en [cómo diseñar un menú que venda](post:menu).

## Revisa los costos cada mes

Los precios de proveedores cambian. Una vez al mes:

1. Actualiza el precio de los 10 ingredientes que más compras.
2. Recalcula los platillos más vendidos.
3. Si un costo subió más de 10%, ajusta porción, receta o precio.

## Cómo te ayuda esto con las promociones

Cuando sabes cuánto cuesta cada platillo, puedes armar promociones sin perder dinero: un 2x1 en quesadillas (margen $42) es muy distinto a un 2x1 en costillas. Calcula siempre antes con [cómo saber si una promoción es rentable](post:rentable) y publica en [Promofy](post:primera) las que sí te convienen.

## Preguntas frecuentes

### ¿El food cost incluye el gas, la luz y el personal?

No. El food cost sólo incluye ingredientes. Gas, luz, renta y sueldos son costos aparte que debes cubrir con el margen que queda.

### ¿Qué hago si mi food cost es muy alto?

Revisa porciones, merma, proveedores y precios, en ese orden. Muchas veces el problema está en porciones que no se respetan.

### ¿Cada cuánto actualizo los costos?

Una vez al mes, y siempre que un proveedor te avise de un aumento importante.
`,
    },
    en: {
      slug: "how-to-cost-a-menu-item",
      title: "How to Cost a Menu Item and Price It (Food Cost Step by Step)",
      description:
        "Learn to calculate the real cost of each dish with a standard recipe, waste and food cost. A full taco example, a costing table and how to set the selling price.",
      imageAlt: "Cover: how to cost a menu item, with the menu screen in Promofy",
      body: `
Many restaurants set prices by eye or by copying the place across the street. The problem is that without knowing what each dish costs, **you don't know which ones make you money and which ones lose it**. Costing is simpler than it looks, and you only do it once per dish.

## What food cost is

**Food cost** is the share of the selling price that goes on ingredients.

**Food cost % = ingredient cost of the dish ÷ selling price × 100**

If a dish costs $30 in ingredients and sells for $100, your food cost is 30%.

As a general reference, many restaurants aim for **25% to 35%**, but it depends on the type of business:

| Type of business | Typical food cost |
|---|---|
| Coffee shop (drinks) | 15% to 25% |
| Taco shop, fast food | 25% to 35% |
| Casual restaurant | 28% to 35% |
| Seafood, steaks | 35% to 45% |
| Bar (mixed drinks) | 18% to 25% |

## Step 1: write the standard recipe

Each dish needs a recipe with **exact quantities per portion**. Without it, every cook serves differently and the cost changes daily.

Example: **order of 4 al pastor tacos**

| Ingredient | Quantity per order |
|---|---|
| Al pastor pork (raw, marinated) | 160 g |
| Corn tortillas | 4 |
| Pineapple | 20 g |
| Onion and coriander | 25 g |
| Salsa | 30 ml |
| Lime | ½ |

## Step 2: work out each ingredient's unit cost

Take the purchase price and divide by the unit you use.

- Pork: 1 kg at $160 → $0.16 per gram.
- Tortillas: $24 a kilo with about 30 pieces → $0.80 each.
- Pineapple: $40 each with 1 kg usable → $0.04 per gram.

## Step 3: account for waste

**Waste** (or yield loss) is what's lost when trimming, cooking or cutting. Al pastor pork loses weight when cooked; pineapple has skin and core.

**Real cost = unit cost ÷ (1 − waste %)**

If the pork loses 30% when cooked and you want to serve 160 g cooked, you need about 229 g raw. Measure your real waste by weighing before and after for a week.

## Step 4: add up the dish's total cost

| Ingredient | Quantity | Unit cost | Cost |
|---|---|---|---|
| Pork (with waste) | 229 g | $0.16/g | $36.60 |
| Tortillas | 4 | $0.80 | $3.20 |
| Pineapple | 20 g | $0.04/g | $0.80 |
| Onion and coriander | 25 g | $0.03/g | $0.75 |
| Salsa | 30 ml | $0.05/ml | $1.50 |
| Lime | ½ | $1.00 | $0.50 |
| **Total ingredients** | | | **$43.35** |

Add 3% to 5% for what you don't measure exactly (oil, salt, napkins): **about $45**.

## Step 5: set the selling price

**Price = dish cost ÷ target food cost**

With a 30% target: $45 ÷ 0.30 = **$150**.

If the order sells for $120 in your area, your food cost would be 37.5%. You have three options:

1. **Adjust the portion** (4 tacos with 140 g instead of 160 g).
2. **Negotiate with suppliers** or buy in bulk.
3. **Make it up** with drinks and extras that have a high margin.

## Contribution margin: what really matters

The percentage isn't everything. What pays the rent is **money**.

| Dish | Cost | Price | Food cost | Margin |
|---|---|---|---|---|
| Agua fresca | $5 | $30 | 17% | $25 |
| Al pastor tacos | $45 | $130 | 35% | $85 |
| Quesadilla | $18 | $60 | 30% | $42 |
| Ribs | $95 | $220 | 43% | $125 |

The ribs have the highest food cost but leave the most money per sale. That's why you look at **food cost and margin** together. With this table you can do the menu engineering we explain in [how to design a menu that sells](post:menu).

## Review costs every month

Supplier prices change. Once a month:

1. Update the price of the 10 ingredients you buy most.
2. Recalculate your best sellers.
3. If a cost rose more than 10%, adjust portion, recipe or price.

## How this helps with promotions

When you know what each dish costs, you can build deals without losing money: a 2-for-1 on quesadillas ($42 margin) is very different from a 2-for-1 on ribs. Always check first with [how to tell if a promotion is profitable](post:rentable) and post the ones that work on [Promofy](post:primera).

## Frequently asked questions

### Does food cost include gas, electricity and staff?

No. Food cost covers ingredients only. Gas, power, rent and wages are separate costs you cover with the remaining margin.

### What if my food cost is too high?

Check portions, waste, suppliers and prices, in that order. The problem is often portions that aren't followed.

### How often should I update costs?

Once a month, and whenever a supplier announces a significant increase.
`,
    },
  },
  {
    id: "rs-delivery",
    category: "restaurantes",
    image: "delivery-propio-o-apps-de-delivery",
    date,
    es: {
      slug: "delivery-propio-o-apps-de-delivery",
      title: "Delivery propio o apps de delivery: cuál le conviene a tu restaurante",
      description:
        "Compara las apps de delivery con el reparto propio y los pedidos para recoger: comisiones, costos, control del cliente y un ejemplo con números para decidir.",
      imageAlt: "Portada: delivery propio o apps de delivery, con la pantalla de pedidos de Promofy",
      body: `
Las apps de delivery traen pedidos, pero cobran una comisión alta por cada uno. El reparto propio te da control, pero cuesta organizarlo. Y hay una tercera opción que muchos olvidan: **pedidos para recoger**. Aquí comparamos las tres con números para que decidas.

## Las tres opciones

| | Apps de delivery | Delivery propio | Para recoger |
|---|---|---|---|
| Comisión por pedido | Alta (suele ir del 20% al 35% según el plan) | Ninguna | Ninguna |
| Costo de reparto | Incluido en la comisión | Repartidor, gasolina, moto | Ninguno |
| Alcance | Muchos usuarios de la app | Sólo tus clientes | Gente cercana |
| Datos del cliente | Los guarda la app | Son tuyos | Son tuyos |
| Control de la experiencia | Bajo | Alto | Alto |
| Arranque | Rápido | Requiere organizar | Muy rápido |

> Las comisiones cambian según la app, la ciudad y el plan contratado. Revisa siempre tu contrato vigente.

## Ejemplo con números: un pedido de $300

Platillos con un costo de ingredientes de $95 (food cost del 32%).

| Concepto | App (comisión 30%) | Delivery propio | Para recoger |
|---|---|---|---|
| Venta | $300 | $300 + $35 envío | $300 |
| Comisión | −$90 | $0 | $0 |
| Ingredientes | −$95 | −$95 | −$95 |
| Empaque | −$12 | −$12 | −$12 |
| Costo del reparto | $0 | −$45 | $0 |
| **Margen** | **$103** | **$183** | **$193** |

El mismo pedido deja **$90 más** si el cliente lo recoge en tu local que si llega por app.

## Cuándo conviene cada una

### Apps de delivery

- Para **darte a conocer** al inicio.
- Si tu zona tiene mucha demanda y tu cocina tiene capacidad libre.
- Con **precios ajustados** en la app para cubrir la comisión (cuida las reglas de cada plataforma).

### Delivery propio

- Si tienes **volumen constante** (más de 15 o 20 pedidos diarios en un radio corto).
- Si tu zona es compacta: 2 a 3 km.
- Si quieres conocer y fidelizar a tus clientes.

### Para recoger

- Para oficinas y vecinos a pocas cuadras.
- Para **horas pico**, cuando no hay repartidores.
- Como **promoción**: "10% si pasas por tu pedido".

## La estrategia mixta (la más común)

1. **Usa las apps para captar** clientes nuevos.
2. **Mete un volante en cada pedido** con un cupón para pedir directo o pasar a recoger. Lee [marketing offline que sí funciona](post:ml-offline).
3. **Ofrece un beneficio** por pedir directo: envío gratis, postre o descuento.
4. **Recibe pedidos directos** por WhatsApp Business (ver la [guía de WhatsApp Business](post:whatsapp)) o en Promofy, donde los clientes pueden pedir para recoger o a domicilio sin comisión por pedido.

## Cómo organizar tu propio delivery

- **Zona de reparto** de 2 a 4 km para entregar en menos de 30 minutos.
- **Costo de envío** fijo o por distancia. Muchos cobran entre $25 y $45.
- **Pedido mínimo** para que el envío sea rentable.
- **Repartidor propio** (sueldo + gasolina) o por pedido.
- **Empaque** que mantenga la temperatura y no se derrame.
- **Horario** de reparto claro, quizá sólo en horas pico.

## Errores comunes

- Subir precios en la app sin revisar las reglas de la plataforma.
- No calcular la comisión real por pedido (más promociones pagadas dentro de la app).
- Depender 100% de una app: si cambia sus condiciones, tu negocio sufre.
- No guardar datos de clientes que piden directo.

## Preguntas frecuentes

### ¿Las apps de delivery valen la pena?

Para darte a conocer, sí. Para la mayoría de los pedidos, conviene llevar a esos clientes a pedir directo o a recoger, donde el margen es mucho mayor.

### ¿Cuánto cobrar por envío propio?

Lo suficiente para cubrir el costo del reparto. Si te cuesta $45 llevar un pedido, cobra $30 a $35 de envío y fija un pedido mínimo que cubra el resto con margen.

### ¿Cómo convenzo a los clientes de pedir directo?

Con un beneficio claro: precio más bajo, envío gratis en pedidos grandes, postre de regalo o puntos de lealtad. Lee [cómo fidelizar clientes](post:fidelizar).
`,
    },
    en: {
      slug: "own-delivery-or-delivery-apps",
      title: "Own Delivery or Delivery Apps: Which Is Right for Your Restaurant",
      description:
        "Compare delivery apps with your own delivery and pickup orders: commissions, costs, customer ownership and a worked example to help you decide.",
      imageAlt: "Cover: own delivery or delivery apps, with Promofy's orders screen",
      body: `
Delivery apps bring orders, but charge a high commission on each one. Your own delivery gives you control but takes organising. And there's a third option many forget: **pickup orders**. Here we compare all three with numbers so you can decide.

## The three options

| | Delivery apps | Own delivery | Pickup |
|---|---|---|---|
| Commission per order | High (often 20% to 35% depending on plan) | None | None |
| Delivery cost | Included in commission | Driver, fuel, bike | None |
| Reach | Many app users | Your customers only | People nearby |
| Customer data | Kept by the app | Yours | Yours |
| Control of experience | Low | High | High |
| Setup | Fast | Takes organising | Very fast |

> Commissions vary by app, city and plan. Always check your current contract.

## Worked example: a $300 order

Dishes with $95 in ingredients (32% food cost).

| Item | App (30% commission) | Own delivery | Pickup |
|---|---|---|---|
| Sale | $300 | $300 + $35 delivery | $300 |
| Commission | −$90 | $0 | $0 |
| Ingredients | −$95 | −$95 | −$95 |
| Packaging | −$12 | −$12 | −$12 |
| Delivery cost | $0 | −$45 | $0 |
| **Margin** | **$103** | **$183** | **$193** |

The same order leaves **$90 more** if the customer picks it up than if it comes through an app.

## When each one makes sense

### Delivery apps

- To **get known** at the start.
- If your area has high demand and your kitchen has spare capacity.
- With **adjusted prices** in the app to cover the commission (check each platform's rules).

### Own delivery

- If you have **steady volume** (more than 15 or 20 orders a day in a short radius).
- If your area is compact: 2 to 3 km.
- If you want to know and keep your customers.

### Pickup

- For offices and neighbours a few blocks away.
- For **peak hours**, when there are no drivers.
- As a **promotion**: "10% off if you pick up your order".

## The mixed strategy (the most common)

1. **Use apps to acquire** new customers.
2. **Put a flyer in every order** with a coupon to order direct or pick up. Read [offline marketing that works](post:ml-offline).
3. **Offer a benefit** for ordering direct: free delivery, dessert or a discount.
4. **Take direct orders** on WhatsApp Business (see the [WhatsApp Business guide](post:whatsapp)) or on Promofy, where customers can order for pickup or delivery with no per-order commission.

## How to run your own delivery

- **Delivery zone** of 2 to 4 km to deliver in under 30 minutes.
- **Delivery fee**, flat or by distance. Many charge the equivalent of $1.50 to $2.50.
- **Minimum order** so delivery pays off.
- **Your own driver** (wage + fuel) or per-order.
- **Packaging** that keeps temperature and doesn't spill.
- **Clear delivery hours**, perhaps only at peak times.

## Common mistakes

- Raising app prices without checking the platform's rules.
- Not working out the real commission per order (plus paid in-app promotions).
- Relying 100% on one app: if it changes terms, your business suffers.
- Not keeping data from customers who order direct.

## Frequently asked questions

### Are delivery apps worth it?

For getting known, yes. For most orders, it pays to move those customers to ordering direct or picking up, where the margin is much higher.

### How much should I charge for my own delivery?

Enough to cover the delivery cost. If delivering an order costs you $45, charge $30 to $35 and set a minimum order that covers the rest with margin.

### How do I get customers to order direct?

With a clear benefit: a lower price, free delivery on big orders, a free dessert or loyalty points. Read [how to build customer loyalty](post:fidelizar).
`,
    },
  },
  {
    id: "rs-merma",
    category: "restaurantes",
    image: "como-reducir-la-merma-en-tu-restaurante",
    date,
    es: {
      slug: "como-reducir-la-merma-en-tu-restaurante",
      title: "Cómo reducir la merma y el desperdicio en tu restaurante: 14 prácticas",
      description:
        "Prácticas para reducir la merma en restaurantes, cafeterías y panaderías: inventario PEPS, compras, porciones, aprovechamiento, ofertas de fin de día y cómo medirla.",
      imageAlt: "Portada: cómo reducir la merma en tu restaurante, con una oferta de pan del día en Promofy",
      body: `
La **merma** es todo lo que compras y no vendes: lo que se echa a perder, lo que se tira al limpiar, lo que sobra al final del día y lo que se sirve de más. En muchos restaurantes pequeños se va una parte importante de las compras en merma sin que nadie lo note. Reducirla es dinero directo a tu bolsillo, sin vender un plato más.

## Tipos de merma

| Tipo | Ejemplos | Cómo se controla |
|---|---|---|
| Por caducidad | Verdura que se marchita, lácteos vencidos | Compras e inventario |
| Por preparación | Cáscaras, huesos, recortes | Aprovechamiento y técnica |
| Por sobreproducción | Arroz, frijoles o pan que sobran | Planeación por demanda |
| Por porción | Platos servidos con más de lo debido | Receta estándar |
| Por error | Pedidos mal tomados, platos que se queman | Procesos y capacitación |
| Por devolución | El cliente deja el plato | Calidad y tamaño de porción |

## Paso 1: mide tu merma

No puedes reducir lo que no mides. Durante 2 semanas:

1. Pon una **libreta o una hoja junto al bote de basura** de cocina.
2. Anota qué se tira, cuánto (peso o piezas) y por qué.
3. Al final, ponle precio a cada cosa.

Con esto sabrás cuáles son tus 5 productos con más merma. Ahí empiezas.

## 14 prácticas para reducir la merma

### Compras e inventario

1. **Compra por demanda, no por oferta del proveedor.** Un bulto barato que se echa a perder sale caro.
2. **PEPS (primeras entradas, primeras salidas):** lo que llegó primero se usa primero. Etiqueta con fecha.
3. **Inventario semanal** de los productos más caros y perecederos.
4. **Temperaturas correctas:** revisa refrigerador y congelador cada día.
5. **Almacena bien:** recipientes cerrados, verduras sin humedad, carnes en la parte baja.

### Producción

6. **Produce según las ventas** del mismo día de la semana anterior, no "por si acaso".
7. **Prepara en tandas** en lugar de todo a primera hora.
8. **Receta estándar con porciones exactas.** Usa básculas, cucharones medidores y fotos del emplatado. Te lo explicamos en [cómo calcular el costo de un platillo](post:rs-costo-platillo).

### Aprovechamiento

9. **Recortes a caldo, salsas o rellenos.** Huesos y recortes de verdura dan caldos; la fruta madura, aguas frescas o postres.
10. **Platillo del día** con lo que hay que mover.
11. **Pan de ayer** para chilaquiles, budín o pan francés.

### Venta

12. **Ofertas de fin de día:** "Pan del día al 50% después de las 7". Publícala en Promofy para que la vea la gente que está cerca justo a esa hora. Ideas en [ofertas relámpago](post:pr-flash).
13. **Ajusta el tamaño de porción** si los clientes dejan comida con frecuencia.
14. **Menú más corto:** menos platillos significa menos ingredientes distintos que se echan a perder. Lee [cómo diseñar un menú que venda](post:menu).

## Ejemplo: cuánto dinero se puede recuperar

Una cafetería con panadería compra $40,000 al mes en insumos. Mide y encuentra un 9% de merma: **$3,600 al mes**.

| Acción | Merma recuperada al mes |
|---|---|
| Pan del día al 50% en las últimas 2 horas | $900 |
| Producir pan en dos tandas | $700 |
| Leche y lácteos con PEPS | $400 |
| Fruta madura para smoothies | $300 |
| **Total** | **$2,300** |

Son **$27,600 al año** sin vender más. Y la oferta de fin de día trae clientes nuevos.

## Involucra al equipo

- Explica por qué importa: lo que se tira es dinero que no llega a sueldos ni a mejoras.
- Pon una meta semanal y compártela.
- Reconoce las buenas ideas de aprovechamiento.

## Preguntas frecuentes

### ¿Qué porcentaje de merma es normal?

Depende del tipo de cocina. Lo importante es medir la tuya y bajarla mes con mes. Una cocina bien organizada suele mantenerla baja y estable.

### ¿Puedo donar la comida que sobra?

Sí, hay bancos de alimentos y organizaciones que reciben comida en buen estado. Revisa sus requisitos de manejo y transporte.

### ¿Vender con descuento al final del día afecta mi imagen?

No si lo comunicas bien: "Pan del día a mitad de precio para no desperdiciar" se percibe como responsable, y atrae a quien no te conocía.
`,
    },
    en: {
      slug: "how-to-reduce-food-waste-in-your-restaurant",
      title: "How to Reduce Food Waste in Your Restaurant: 14 Practices",
      description:
        "Practices to cut waste in restaurants, coffee shops and bakeries: FIFO stock, purchasing, portions, using trimmings, end-of-day deals and how to measure it.",
      imageAlt: "Cover: how to reduce food waste in your restaurant, with a today's-bread deal on Promofy",
      body: `
**Waste** is everything you buy and don't sell: what spoils, what's thrown away while prepping, what's left at the end of the day and what's over-served. In many small restaurants a big share of purchases goes to waste without anyone noticing. Cutting it is money straight back in your pocket, without selling one more dish.

## Types of waste

| Type | Examples | How to control it |
|---|---|---|
| Spoilage | Wilting veg, expired dairy | Purchasing and stock |
| Prep | Peels, bones, trimmings | Using trimmings and technique |
| Overproduction | Leftover rice, beans or bread | Planning by demand |
| Portion | Plates served with too much | Standard recipe |
| Error | Wrong orders, burnt dishes | Processes and training |
| Returns | The customer leaves the plate | Quality and portion size |

## Step 1: measure your waste

You can't cut what you don't measure. For 2 weeks:

1. Put a **notebook or sheet next to the kitchen bin**.
2. Write down what's thrown away, how much (weight or pieces) and why.
3. At the end, put a price on each item.

You'll know your top 5 waste items. Start there.

## 14 practices to reduce waste

### Purchasing and stock

1. **Buy by demand, not by the supplier's offer.** A cheap sack that spoils is expensive.
2. **FIFO (first in, first out):** what arrived first gets used first. Label with dates.
3. **Weekly stock count** of the most expensive and perishable items.
4. **Correct temperatures:** check the fridge and freezer daily.
5. **Store properly:** closed containers, dry vegetables, meat on the bottom shelf.

### Production

6. **Produce by sales** from the same weekday last week, not "just in case".
7. **Prep in batches** instead of everything first thing.
8. **Standard recipe with exact portions.** Use scales, measuring ladles and plating photos. See [how to cost a menu item](post:rs-costo-platillo).

### Using everything

9. **Trimmings into stock, salsas or fillings.** Bones and veg trimmings make stock; ripe fruit makes aguas frescas or desserts.
10. **Dish of the day** with what needs to move.
11. **Yesterday's bread** for chilaquiles, bread pudding or French toast.

### Selling

12. **End-of-day deals:** "Today's bread 50% off after 7". Post it on Promofy so people nearby see it right then. Ideas in [flash deals](post:pr-flash).
13. **Adjust portion size** if customers often leave food.
14. **A shorter menu:** fewer dishes means fewer different ingredients to spoil. Read [how to design a menu that sells](post:menu).

## Example: how much money you can recover

A coffee shop with a bakery buys $40,000 a month in supplies. It measures and finds 9% waste: **$3,600 a month**.

| Action | Waste recovered per month |
|---|---|
| Today's bread 50% off in the last 2 hours | $900 |
| Baking in two batches | $700 |
| Milk and dairy on FIFO | $400 |
| Ripe fruit into smoothies | $300 |
| **Total** | **$2,300** |

That's **$27,600 a year** without selling more. And the end-of-day deal brings new customers.

## Involve the team

- Explain why it matters: what's thrown away is money that doesn't reach wages or improvements.
- Set a weekly goal and share it.
- Recognise good ideas for using leftovers.

## Frequently asked questions

### What waste percentage is normal?

It depends on the kitchen. What matters is measuring yours and lowering it month by month. A well-run kitchen usually keeps it low and steady.

### Can I donate leftover food?

Yes, food banks and organisations accept food in good condition. Check their handling and transport requirements.

### Does discounting at the end of the day hurt my image?

Not if you communicate it well: "Today's bread half price so nothing goes to waste" comes across as responsible, and brings in people who didn't know you.
`,
    },
  },
  {
    id: "rs-fotos",
    category: "restaurantes",
    image: "fotos-de-comida-con-el-celular",
    date,
    es: {
      slug: "fotos-de-comida-con-el-celular",
      title: "Fotos de comida con el celular: guía para que tus platillos vendan más",
      description:
        "Cómo tomar fotos de comida que abran el apetito con tu celular: luz, ángulos, fondos, emplatado, edición y dónde usarlas (menú, Google, redes y promociones).",
      imageAlt: "Portada: fotos de comida con el celular, con la foto de una promoción de café en Promofy",
      body: `
La gente **come primero con los ojos**. Una buena foto en tu menú, tu perfil de Google o tu promoción hace que alguien decida venir a ti y no al de al lado. No necesitas un fotógrafo profesional: con un celular reciente y estas técnicas puedes lograr fotos muy buenas.

## Lo más importante: la luz

La luz es el 80% de una buena foto de comida.

- **Luz natural de ventana**, de lado. Es la mejor y es gratis.
- **Evita el sol directo:** crea sombras duras. Si entra sol, pon una cortina blanca o una hoja de papel delante.
- **Apaga las luces del techo** si se mezclan con la luz de la ventana (dan tonos amarillos o verdes).
- **Nunca uses el flash** del celular: aplana la comida y la hace ver grasosa.
- **Rebota la luz** con una cartulina blanca del lado contrario a la ventana para aclarar las sombras.

> **El mejor horario:** a media mañana o media tarde, cuando la luz es suave.

## Los 3 ángulos que funcionan

| Ángulo | Para qué platillos | Por qué |
|---|---|---|
| **Desde arriba (90°)** | Pizzas, tacos, bowls, mesas completas | Muestra todo y se ve ordenado |
| **A 45°** | Platos con volumen: hamburguesas, pasteles | Como lo ve el cliente al sentarse |
| **De frente (0°)** | Bebidas, hamburguesas altas, capas | Muestra la altura y las capas |

Prueba los tres y quédate con el que mejor muestre lo especial de tu platillo.

## Emplatado y estilo

- **Platillo recién servido:** el vapor, el queso derretido y la salsa brillante duran poco.
- **Limpia los bordes** del plato con una servilleta.
- **Agrega un toque fresco:** cilantro, un chorrito de salsa, una rodaja de limón.
- **Muestra el interior:** corta la torta, abre el pan, levanta un taco.
- **Manos en la foto:** alguien sirviendo, tomando o partiendo da vida y escala.
- **Fondos sencillos:** madera, mantel liso, mesa de tu local. Evita fondos con mucho ruido.
- **Elementos de contexto:** una bebida, cubiertos, ingredientes crudos alrededor.

## Configura bien tu celular

1. **Limpia la lente.** Parece obvio, pero es la causa número uno de fotos borrosas.
2. Usa la **cámara principal** (1x), no el zoom digital.
3. **Toca la pantalla** sobre la comida para enfocar y baja un poco la exposición si se ve muy clara.
4. Activa la **cuadrícula** para alinear y aplicar la regla de los tercios.
5. Usa el **modo retrato** con cuidado: a veces difumina mal los bordes de la comida.

## Edición rápida (2 minutos por foto)

Con el editor del celular o una app gratuita:

- **Brillo y exposición:** un poco más claro.
- **Contraste:** un poco más.
- **Saturación:** poco. Si se pasa, la comida se ve falsa.
- **Calidez:** un toque cálido abre el apetito; demasiado amarillo la hace ver vieja.
- **Recorta** para quitar distracciones.

Lo más importante: **que se vea como llega al cliente.** Una foto que promete más de lo que sirves genera malas reseñas.

## Dónde usar tus fotos

| Lugar | Recomendación |
|---|---|
| Perfil de Google | Sube 10 a 15 fotos y agrega nuevas cada mes. Lee la [guía del Perfil de Negocio](post:google-perfil) |
| Menú | Foto de los platillos estrella, no de todos. Ver [cómo diseñar un menú que venda](post:menu) |
| Instagram y TikTok | Fotos y videos cortos del proceso. Ideas en [TikTok para negocios locales](post:ml-tiktok) |
| Promociones en Promofy | Una foto real del producto de la oferta hace que más personas guarden el cupón |
| WhatsApp Business | Catálogo con fotos y precios |

## Checklist antes de tomar la foto

- Luz de ventana, sin flash.
- Lente limpia.
- Platillo recién servido y bordes limpios.
- Fondo sencillo.
- Probaste arriba, 45° y de frente.
- Al editar, se ve como el platillo real.

## Preguntas frecuentes

### ¿Vale la pena contratar un fotógrafo?

Para la carta y la portada de tus perfiles, si puedes, sí: una sesión profesional dura años. Para redes y promociones diarias, con el celular es suficiente.

### ¿Puedo usar fotos de internet?

No. Pueden tener derechos de autor y, además, el cliente espera ver tu comida real. Usa siempre fotos propias.

### ¿Cuántas fotos debo tener?

Al menos una buena de cada platillo estrella, de la fachada, del interior y del equipo. Renueva las de promociones y redes cada semana.
`,
    },
    en: {
      slug: "food-photos-with-your-phone",
      title: "Food Photos with Your Phone: A Guide to Making Your Dishes Sell More",
      description:
        "How to take appetising food photos on your phone: light, angles, backgrounds, plating, editing and where to use them (menu, Google, social media and deals).",
      imageAlt: "Cover: food photos with your phone, with a coffee deal photo in Promofy",
      body: `
People **eat with their eyes first**. A good photo on your menu, Google profile or deal makes someone choose you over the place next door. You don't need a professional photographer: with a recent phone and these techniques you can get very good photos.

## The most important thing: light

Light is 80% of a good food photo.

- **Natural window light**, from the side. It's the best and it's free.
- **Avoid direct sun:** it makes harsh shadows. If sun comes in, put a white curtain or a sheet of paper in front.
- **Turn off ceiling lights** if they mix with window light (they add yellow or green tints).
- **Never use the phone's flash:** it flattens food and makes it look greasy.
- **Bounce the light** with white card on the side opposite the window to soften shadows.

> **Best time:** mid-morning or mid-afternoon, when light is soft.

## The 3 angles that work

| Angle | For which dishes | Why |
|---|---|---|
| **Overhead (90°)** | Pizzas, tacos, bowls, full tables | Shows everything and looks tidy |
| **45°** | Dishes with height: burgers, cakes | How the customer sees it when seated |
| **Straight on (0°)** | Drinks, tall burgers, layers | Shows height and layers |

Try all three and keep the one that best shows what's special about the dish.

## Plating and styling

- **Freshly served dish:** steam, melted cheese and glossy sauce don't last.
- **Wipe the plate's rim** with a napkin.
- **Add a fresh touch:** coriander, a drizzle of salsa, a slice of lime.
- **Show the inside:** cut the sandwich, open the bun, lift a taco.
- **Hands in shot:** someone serving, holding or breaking adds life and scale.
- **Simple backgrounds:** wood, a plain tablecloth, your own table. Avoid busy backgrounds.
- **Context props:** a drink, cutlery, raw ingredients around it.

## Set up your phone properly

1. **Clean the lens.** Obvious, but it's the number one cause of blurry photos.
2. Use the **main camera** (1x), not digital zoom.
3. **Tap the screen** on the food to focus and lower exposure a little if it looks too bright.
4. Turn on the **grid** to line up and use the rule of thirds.
5. Use **portrait mode** carefully: it sometimes blurs food edges badly.

## Quick editing (2 minutes per photo)

With the phone's editor or a free app:

- **Brightness and exposure:** a little brighter.
- **Contrast:** a little more.
- **Saturation:** a touch. Too much and food looks fake.
- **Warmth:** a hint of warmth is appetising; too yellow looks stale.
- **Crop** to remove distractions.

Most important: **it should look like what the customer gets.** A photo that promises more than you serve leads to bad reviews.

## Where to use your photos

| Place | Recommendation |
|---|---|
| Google profile | Upload 10 to 15 photos and add new ones monthly. Read the [Business Profile guide](post:google-perfil) |
| Menu | Photos of star dishes, not all of them. See [how to design a menu that sells](post:menu) |
| Instagram and TikTok | Photos and short process videos. Ideas in [TikTok for local businesses](post:ml-tiktok) |
| Deals on Promofy | A real photo of the deal's product gets more people to save the coupon |
| WhatsApp Business | A catalogue with photos and prices |

## Checklist before shooting

- Window light, no flash.
- Clean lens.
- Freshly served dish and clean rim.
- Simple background.
- Tried overhead, 45° and straight on.
- After editing, it looks like the real dish.

## Frequently asked questions

### Is it worth hiring a photographer?

For the menu and your profile covers, if you can, yes: a professional shoot lasts years. For daily social posts and deals, a phone is enough.

### Can I use photos from the internet?

No. They may be copyrighted, and customers expect to see your real food. Always use your own photos.

### How many photos do I need?

At least one good one of each star dish, the storefront, the interior and the team. Refresh deal and social photos every week.
`,
    },
  },
  {
    id: "rs-no-shows",
    category: "restaurantes",
    image: "reservas-y-no-shows-en-restaurantes",
    date,
    es: {
      slug: "reservas-y-no-shows-en-restaurantes",
      title: "Reservas y no-shows: cómo evitar mesas vacías en tu restaurante",
      description:
        "Cómo reducir las reservas que no llegan (no-shows): confirmación por WhatsApp, anticipos, políticas claras, lista de espera y qué hacer con la mesa que se libera.",
      imageAlt: "Portada: reservas y no-shows en restaurantes, con la pantalla de citas de Promofy",
      body: `
Un **no-show** es una reserva que no llega y no avisa. Es una mesa que no vendiste y que podrías haber dado a otra persona. En noches de mucha demanda (viernes, sábado, fechas especiales) cada mesa vacía es dinero perdido y, a veces, clientes que se fueron porque "estaba lleno".

## Cuánto te cuesta un no-show

| Concepto | Valor |
|---|---|
| Ticket promedio por persona | $350 |
| Personas por reserva | 4 |
| Venta perdida por mesa | $1,400 |
| Margen perdido (aprox. 60%) | $840 |
| 3 no-shows por fin de semana | $2,520 de margen por fin de semana |
| Al mes (4 fines de semana) | **$10,080** |

## 9 formas de reducir los no-shows

### 1. Pide datos de contacto reales

Nombre, teléfono con WhatsApp y número de personas. Sin teléfono, no hay reserva.

### 2. Confirma por WhatsApp

Un mensaje el día de la reserva, de 3 a 5 horas antes:

> "Hola, Ana. Te esperamos hoy a las 8:30 pm, mesa para 4, en Café Aurora. ¿Nos confirmas con un 👍? Si cambian tus planes, avísanos para liberar la mesa."

Si no responde en 2 horas, llama. Si sigue sin respuesta, la reserva queda en espera. Más ideas en la [guía de WhatsApp Business](post:whatsapp).

### 3. Pide anticipo en fechas especiales

Para San Valentín, Día de las Madres, Navidad o grupos grandes, pide un anticipo que se descuenta de la cuenta. Explica la política al reservar y por escrito.

### 4. Política de tolerancia clara

"Respetamos tu mesa 15 minutos. Después, la liberamos." Comunícala al reservar.

### 5. Facilita cancelar

Parece contradictorio, pero cuanto más fácil es avisar, más gente avisa. Un mensaje de "si no puedes venir, contesta CANCELAR" funciona.

### 6. Lista de espera

Ten una lista de personas que querían mesa a esa hora. Cuando alguien cancela o no llega, ofrécela de inmediato.

### 7. Sobreventa calculada

Si sabes que, en promedio, 1 de cada 10 reservas no llega, puedes aceptar un poco más de reservas en noches fuertes. Hazlo con cuidado y sólo con historial.

### 8. Clientes frecuentes primero

Quien siempre llega merece prioridad. Quien no llega dos veces, puede reservar sólo con anticipo.

### 9. Turnos con horario

Dos turnos (por ejemplo, 7:00 y 9:30) hacen que una mesa libre se pueda reasignar en el siguiente turno.

## Qué hacer con la mesa que se liberó

Una mesa libre a las 8:45 un sábado todavía puede venderse:

- **Lista de espera** o clientes en la puerta.
- **Oferta relámpago** para la gente que está cerca: "Se liberó una mesa para 4: postre de cortesía si llegan antes de las 9:15". En Promofy la ven las personas cercanas en ese momento. Lee [ofertas relámpago](post:pr-flash).
- **Historia de Instagram:** "Mesa disponible ahora mismo".

## Reservas para servicios con cita

Lo mismo aplica para estéticas, barberías, spas y consultorios. En Promofy los clientes pueden **agendar cita** desde la app y tú ves la agenda en tu panel. Confirma igual por WhatsApp y llena los huecos con promociones de último minuto.

## Plantilla de política de reservas

> - Respetamos tu reserva 15 minutos.
> - Para grupos de 8 o más y fechas especiales pedimos un anticipo que se descuenta de tu cuenta.
> - Puedes cancelar sin costo hasta 4 horas antes.
> - Te enviaremos un mensaje de confirmación el día de tu reserva.

## Preguntas frecuentes

### ¿Es legal cobrar anticipo por una reserva?

Sí, siempre que lo informes con claridad antes de reservar, expliques las condiciones de cancelación y lo descuentes de la cuenta. Ponlo por escrito.

### ¿Cuánto debe ser el anticipo?

Una referencia común es entre el 20% y el 50% del consumo estimado, o un monto fijo por persona en fechas especiales.

### ¿Qué hago con un cliente que no llega varias veces?

Pídele anticipo para sus siguientes reservas. Explícalo con amabilidad: es una regla para todos.
`,
    },
    en: {
      slug: "restaurant-bookings-and-no-shows",
      title: "Bookings and No-Shows: How to Avoid Empty Tables in Your Restaurant",
      description:
        "How to cut bookings that never show up: WhatsApp confirmation, deposits, clear policies, a waiting list and what to do with a table that frees up.",
      imageAlt: "Cover: restaurant bookings and no-shows, with Promofy's appointments screen",
      body: `
A **no-show** is a booking that doesn't arrive and doesn't call. It's a table you didn't sell and could have given to someone else. On busy nights (Friday, Saturday, special dates) every empty table is lost money and, sometimes, customers who left because "it was full".

## What a no-show costs you

| Item | Value |
|---|---|
| Average ticket per person | $350 |
| People per booking | 4 |
| Lost sales per table | $1,400 |
| Lost margin (about 60%) | $840 |
| 3 no-shows per weekend | $2,520 margin per weekend |
| Per month (4 weekends) | **$10,080** |

## 9 ways to cut no-shows

### 1. Take real contact details

Name, a WhatsApp number and party size. No phone, no booking.

### 2. Confirm on WhatsApp

A message on the day, 3 to 5 hours before:

> "Hi Ana. We're expecting you today at 8:30 pm, table for 4, at Café Aurora. Can you confirm with a 👍? If your plans change, let us know so we can free the table."

If there's no reply within 2 hours, call. Still nothing, the booking goes on hold. More ideas in the [WhatsApp Business guide](post:whatsapp).

### 3. Ask for a deposit on special dates

For Valentine's, Mother's Day, Christmas or large groups, ask for a deposit deducted from the bill. Explain the policy when booking and in writing.

### 4. A clear grace period

"We hold your table for 15 minutes. After that, we release it." Say so when booking.

### 5. Make cancelling easy

It sounds backwards, but the easier it is to let you know, the more people do. A "reply CANCEL if you can't make it" message works.

### 6. Waiting list

Keep a list of people who wanted a table at that time. When someone cancels or doesn't show, offer it straight away.

### 7. Calculated overbooking

If on average 1 in 10 bookings doesn't show, you can accept slightly more bookings on busy nights. Do it carefully and only with history.

### 8. Regulars first

People who always show up deserve priority. Someone who no-shows twice can book only with a deposit.

### 9. Timed sittings

Two sittings (say 7:00 and 9:30) mean a free table can be reassigned to the next sitting.

## What to do with a table that frees up

A free table at 8:45 on a Saturday can still be sold:

- **Waiting list** or customers at the door.
- **Flash deal** for people nearby: "A table for 4 just opened: dessert on us if you arrive before 9:15". On Promofy people nearby see it right then. Read [flash deals](post:pr-flash).
- **Instagram Story:** "Table available right now".

## Bookings for appointment-based services

The same applies to salons, barbers, spas and clinics. On Promofy customers can **book an appointment** from the app and you see the schedule in your dashboard. Still confirm on WhatsApp, and fill gaps with last-minute deals.

## Booking policy template

> - We hold your booking for 15 minutes.
> - For groups of 8 or more and special dates we ask for a deposit deducted from your bill.
> - You can cancel free of charge up to 4 hours before.
> - We'll send you a confirmation message on the day of your booking.

## Frequently asked questions

### Is it legal to charge a booking deposit?

Generally yes, as long as you state it clearly before booking, explain the cancellation terms and deduct it from the bill. Put it in writing.

### How big should the deposit be?

A common reference is 20% to 50% of the estimated spend, or a fixed amount per person on special dates.

### What about a customer who no-shows repeatedly?

Ask for a deposit on their next bookings. Explain it kindly: it's a rule for everyone.
`,
    },
  },
  {
    id: "rs-taqueria",
    category: "restaurantes",
    image: "como-promocionar-una-taqueria",
    date,
    es: {
      slug: "como-promocionar-una-taqueria",
      title: "Cómo promocionar una taquería: 18 ideas para llenar tu negocio de tacos",
      description:
        "Ideas de marketing y promociones para taquerías: martes de tacos, combos, horario nocturno, Google Maps, redes, alianzas, lealtad y cómo medir qué funciona.",
      imageAlt: "Portada: cómo promocionar una taquería, con el mapa de ofertas cercanas de Promofy",
      body: `
En México hay una taquería en casi cada esquina. Por eso la gente elige por **cercanía, sabor, precio y costumbre**. La buena noticia: si te conocen y te prueban, regresan. Estas ideas están pensadas para que más gente de tu zona te descubra y te vuelva parte de su rutina.

## Conoce a tus clientes y tus horarios

Antes de promocionar, responde:

- **¿Quién te compra?** Oficinistas a mediodía, familias el fin de semana, gente que sale de fiesta en la madrugada.
- **¿Cuáles son tus horas flojas?** Muchas taquerías venden poco de 4 a 7 pm entre semana.
- **¿Qué te distingue?** Tu salsa, tu trompo, tus tortillas hechas a mano, tu consomé.

## Promociones que funcionan en taquerías

1. **Martes de tacos:** precio especial por taco todo el martes. Crea costumbre.
2. **Combo comida:** "5 tacos + agua $99" de 1 a 4 pm para oficinistas.
3. **2x1 en hora floja:** de 5 a 7 pm en tu taco de pastor. Lee [cómo llenar tu local en horas flojas](post:horas-flojas-video).
4. **Taco gratis al llegar a 10:** tarjeta de sellos, física o digital. Compara en [tarjeta de sellos o app de lealtad](post:lealtad).
5. **Paquete familiar del domingo:** 1 kg de carne + tortillas + salsas + cebollitas.
6. **Promo de madrugada:** consomé gratis con tu orden después de la 1 am los viernes y sábados.
7. **Taco del mes:** un taco especial por tiempo limitado (cochinita en temporada, de pescado en Cuaresma).
8. **Cumpleañero come gratis** su orden si viene con 3 amigos. Ideas en [promociones de cumpleaños](post:cumpleanos).
9. **Agua fresca gratis** en días de calor: "Si hace más de 30 °C, tu agua va por la casa".

## Que te encuentren

10. **Google Maps:** perfil completo, fotos del trompo y de los tacos, horario real (sobre todo si abres de noche) y respuesta a todas las reseñas. Sigue la guía de [SEO local](post:ml-seo-local).
11. **Pide reseñas:** un QR en el mostrador con "¿Te gustaron? Déjanos tu reseña". Más en [cómo conseguir más reseñas](post:resenas).
12. **Promofy:** publica tu 2x1 o tu combo y la gente que está cerca recibe el aviso justo cuando tiene hambre. Publicar es gratis.

## Redes sociales para taquerías

13. **Video del trompo:** el corte, la piña cayendo, el taco armándose. Es el contenido que más se comparte. Ideas en [TikTok para negocios locales](post:ml-tiktok).
14. **El taquero como protagonista:** la gente quiere conocer a quien prepara sus tacos.
15. **Reto de salsas:** "¿Aguantas nuestra salsa de habanero?".
16. **Fotos con buena luz:** ver [fotos de comida con el celular](post:rs-fotos).

## Comunidad y alianzas

17. **Alianza con la paletería, la cervecería o la tienda de al lado:** descuento cruzado presentando el ticket. Lee [alianzas entre negocios locales](post:ml-alianzas).
18. **Patrocina al equipo de fut de la colonia:** tacos para el equipo después del partido, tu nombre en la playera.

## Ejemplo con números: martes de tacos

Una taquería vende 250 tacos un martes normal a $22 (costo por taco $8). Lanza "Martes de tacos a $16".

| Concepto | Martes normal | Martes de tacos |
|---|---|---|
| Tacos vendidos | 250 | 520 |
| Precio | $22 | $16 |
| Venta en tacos | $5,500 | $8,320 |
| Costo | $2,000 | $4,160 |
| Margen en tacos | $3,500 | $4,160 |
| Refrescos y aguas extra (margen) | $600 | $1,250 |
| **Margen total** | **$4,100** | **$5,410** |

El margen sube unos $1,300 y, sobre todo, mucha gente nueva prueba tus tacos. Calcula siempre con tus costos reales usando la guía [cómo calcular el costo de un platillo](post:rs-costo-platillo).

## Errores que debes evitar

- Bajar la calidad o el tamaño en la promoción.
- No tener carne suficiente: si se acaba a las 9, la promo genera malas reseñas.
- Horarios en Google que no coinciden con los reales.
- No cobrar con tarjeta ni transferencia.

## Preguntas frecuentes

### ¿Qué día conviene para la promoción de tacos?

El día más flojo de tu semana. Para muchas taquerías es lunes o martes.

### ¿Funcionan las apps de delivery para taquerías?

Pueden traer pedidos, pero las comisiones son altas para un ticket bajo. Compara en [delivery propio o apps de delivery](post:rs-delivery).

### ¿Cómo sé qué promoción funcionó?

Cuenta tacos vendidos y clientes en el horario de la promo, y compáralo con la misma franja la semana anterior. En Promofy ves cuántos cupones se canjearon.
`,
    },
    en: {
      slug: "how-to-promote-a-taco-shop",
      title: "How to Promote a Taco Shop: 18 Ideas to Fill Your Taqueria",
      description:
        "Marketing and promotion ideas for taco shops: taco Tuesday, bundles, late-night hours, Google Maps, social media, partnerships, loyalty and how to measure what works.",
      imageAlt: "Cover: how to promote a taco shop, with Promofy's map of nearby deals",
      body: `
In Mexico there's a taco shop on almost every corner. So people choose by **proximity, taste, price and habit**. The good news: once people know and try you, they come back. These ideas help more people in your area discover you and make you part of their routine.

## Know your customers and your hours

Before promoting, answer:

- **Who buys from you?** Office workers at lunch, families at weekends, people coming home from a night out.
- **What are your slow hours?** Many taco shops sell little from 4 to 7 pm on weekdays.
- **What sets you apart?** Your salsa, your spit, your handmade tortillas, your consommé.

## Promotions that work for taco shops

1. **Taco Tuesday:** a special price per taco all Tuesday. It builds a habit.
2. **Lunch bundle:** "5 tacos + agua fresca $99", 1 to 4 pm, for office workers.
3. **2-for-1 in slow hours:** 5 to 7 pm on your al pastor. Read [how to fill your business during slow hours](post:horas-flojas-video).
4. **Free taco when you reach 10:** a stamp card, paper or digital. Compare in [stamp card or loyalty app](post:lealtad).
5. **Sunday family pack:** 1 kg of meat + tortillas + salsas + grilled onions.
6. **Late-night deal:** free consommé with your order after 1 am on Fridays and Saturdays.
7. **Taco of the month:** a limited special (cochinita in season, fish during Lent).
8. **Birthday person eats free** if they come with 3 friends. Ideas in [birthday promotions](post:cumpleanos).
9. **Free agua fresca** on hot days: "Over 30 °C, your drink's on us".

## Get found

10. **Google Maps:** a complete profile, photos of the spit and the tacos, real hours (especially if you open late) and replies to every review. Follow the [local SEO](post:ml-seo-local) guide.
11. **Ask for reviews:** a QR at the counter saying "Enjoyed it? Leave us a review". More in [how to get more reviews](post:resenas).
12. **Promofy:** post your 2-for-1 or bundle and people nearby get the notification right when they're hungry. Posting is free.

## Social media for taco shops

13. **Spit video:** the carving, the pineapple dropping, the taco being built. It's the most-shared content. Ideas in [TikTok for local businesses](post:ml-tiktok).
14. **The taquero as the star:** people want to meet whoever makes their tacos.
15. **Salsa challenge:** "Can you handle our habanero salsa?".
16. **Photos in good light:** see [food photos with your phone](post:rs-fotos).

## Community and partnerships

17. **Partner with the ice-lolly shop, brewery or shop next door:** a cross discount with the receipt. Read [partnerships between local businesses](post:ml-alianzas).
18. **Sponsor the neighbourhood football team:** tacos for the team after the match, your name on the shirt.

## Worked example: taco Tuesday

A taco shop sells 250 tacos on a normal Tuesday at $22 (cost per taco $8). It launches "Taco Tuesday at $16".

| Item | Normal Tuesday | Taco Tuesday |
|---|---|---|
| Tacos sold | 250 | 520 |
| Price | $22 | $16 |
| Taco sales | $5,500 | $8,320 |
| Cost | $2,000 | $4,160 |
| Taco margin | $3,500 | $4,160 |
| Extra drinks (margin) | $600 | $1,250 |
| **Total margin** | **$4,100** | **$5,410** |

Margin rises by about $1,300 and, above all, lots of new people try your tacos. Always calculate with your real costs using [how to cost a menu item](post:rs-costo-platillo).

## Mistakes to avoid

- Cutting quality or size during the deal.
- Not having enough meat: if it runs out at 9, the deal earns bad reviews.
- Google hours that don't match your real hours.
- Not taking cards or transfers.

## Frequently asked questions

### Which day is best for a taco deal?

Your slowest day of the week. For many taco shops that's Monday or Tuesday.

### Do delivery apps work for taco shops?

They can bring orders, but commissions are high for a low ticket. Compare in [own delivery or delivery apps](post:rs-delivery).

### How do I know which deal worked?

Count tacos sold and customers in the deal's time slot and compare with the same slot the week before. On Promofy you see how many coupons were redeemed.
`,
    },
  },
];
