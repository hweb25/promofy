import type { Post } from "../types";

const date = "2026-12-13";

export const PROMOCIONES: Post[] = [
  {
    id: "ideas",
    category: "promociones",
    image: "ideas-de-promociones-para-negocios",
    date,
    es: {
      slug: "ideas-de-promociones-para-negocios",
      title: "25 ideas de promociones para negocios pequeños",
      description:
        "Ideas de promociones listas para usar en cafeterías, restaurantes, tiendas, estéticas y servicios: para atraer clientes nuevos, llenar horas flojas y fidelizar.",
      imageAlt: "Mujer con varias bolsas de compras en las manos",
      body: `
Una buena promoción no es "regalar". Es darle a la gente un motivo concreto para venir **hoy**, probar algo nuevo o regresar. Aquí tienes 25 ideas organizadas por objetivo, para que elijas la que más le conviene a tu negocio.

## Para atraer clientes nuevos

1. **Primera visita con regalo:** "Tu primer café es gratis con cualquier pan".
2. **2x1 en un producto estrella**, para que te prueben dos personas a la vez.
3. **Descuento de bienvenida** de 10 a 20% en la primera compra.
4. **Muestra gratis** de un producto nuevo en el mostrador.
5. **Cupón para el vecino:** una oferta sólo para quien está cerca de tu negocio, enviada por una app de proximidad.

Antes de lanzar un 2x1 o un descuento, revisa [qué promoción conviene más](post:tipos).

## Para llenar horarios flojos

6. **Happy hour** de 4 a 7 pm. Te explicamos [cómo organizar un happy hour](post:happy-hour).
7. **Desayuno temprano:** precio especial antes de las 9.
8. **Martes de 2x1** (o el día que tengas más tranquilo).
9. **Combo de media tarde:** bebida + snack a precio fijo.
10. **Última hora del día:** descuento en pan o comida preparada antes de cerrar, para no desperdiciar.

Si tu problema son los días entre semana, mira [cómo llenar tu restaurante entre semana](post:entre-semana).

## Para subir el ticket promedio

11. **Combo:** platillo + bebida + postre por un precio menor a la suma.
12. **3x2** en productos que la gente compra en cantidad.
13. **Regalo a partir de cierto monto:** "En compras de $300, te llevas un postre".
14. **Mejora tu pedido:** "Por $20 más, hazlo grande".
15. **Producto complementario con descuento:** "El café va al 50% con tu rebanada de pastel".

Más ideas en [cómo aumentar el ticket promedio](post:ticket).

## Para que regresen

16. **Tarjeta de sellos:** el décimo café, gratis. Compara [tarjeta de sellos o app de lealtad](post:lealtad).
17. **Regalo de cumpleaños** en la semana del cumpleaños del cliente; aquí, [cómo hacer promociones de cumpleaños](post:cumpleanos).
18. **Cupón para la próxima visita** entregado con el ticket.
19. **Precio especial para clientes frecuentes** un día al mes.
20. **"Te extrañamos":** oferta para quien no ha venido en un tiempo; mira [cómo recuperar clientes perdidos](post:recuperar).

## De temporada y fechas especiales

21. **Día de las Madres:** un detalle para mamá o un postre de cortesía.
22. **Regreso a clases:** combos para estudiantes y maestros.
23. **Día de Muertos:** pan de muerto con chocolate a precio especial.
24. **Fiestas de fin de año:** paquetes para reuniones y regalos.
25. **Aniversario de tu negocio:** celebra con tus clientes.

Planea con tiempo con nuestro [calendario de promociones en México](post:calendario).

## Cómo elegir la promoción correcta

Antes de elegir, contesta tres preguntas:

- **¿Qué quiero lograr?** Clientes nuevos, llenar un horario, subir el ticket o que regresen.
- **¿Qué me cuesta?** Calcula el costo real; te enseñamos en [cómo saber si una promoción es rentable](post:rentable).
- **¿Cómo lo voy a medir?** Sin medir, no sabes si funcionó. Un cupón con código te dice exactamente cuántos llegaron.

## Reglas de oro para cualquier promoción

- **Una sola oferta clara** a la vez. Demasiadas confunden.
- **Fecha de fin** y, si aplica, horario.
- **Límites** para proteger tu margen: cuántos cupones en total y cuántos por persona.
- **Foto real** del producto.
- **Condiciones visibles**, sin letra chiquita sorpresa.

## Publícala donde la vea la gente cercana

Una promoción que nadie ve no sirve. Ponla en tu letrero, en tus redes y en una app que se la muestre a la gente que está cerca. En Promofy puedes crearla en minutos desde una plantilla o desde tu menú, elegir días y horario, poner un límite de cupones y ver cuántos se canjean. Te lo explicamos en [cómo crear tu primera promoción](post:primera).
`,
    },
    en: {
      slug: "promotion-ideas-for-small-businesses",
      title: "25 Promotion Ideas for Small Businesses",
      description:
        "Ready-to-use promotion ideas for coffee shops, restaurants, shops, salons and services: attract new customers, fill slow hours and build loyalty.",
      imageAlt: "Woman holding several shopping bags",
      body: `
A good promotion isn't "giving things away". It's giving people a concrete reason to come in **today**, try something new or come back. Here are 25 ideas grouped by goal, so you can pick the one that suits your business.

## To attract new customers

1. **A gift on the first visit:** "Your first coffee is free with any pastry".
2. **2-for-1 on a signature product**, so two people try you at once.
3. **A welcome discount** of 10 to 20% on the first purchase.
4. **A free sample** of a new product at the counter.
5. **A coupon for neighbours:** an offer only for people near your business, sent through a proximity app.

Before launching a 2-for-1 or a discount, read [which promotion works best](post:tipos).

## To fill slow hours

6. **Happy hour** from 4 to 7 pm. Here's [how to run a happy hour](post:happy-hour).
7. **Early breakfast:** a special price before 9 am.
8. **2-for-1 Tuesdays** (or whatever your quietest day is).
9. **An afternoon combo:** drink + snack at a fixed price.
10. **Last hour of the day:** a discount on bread or prepared food before closing, so nothing goes to waste.

If weekdays are your problem, see [how to fill your restaurant on weekdays](post:entre-semana).

## To raise the average check

11. **A combo:** dish + drink + dessert for less than the sum.
12. **3-for-2** on products people buy in quantity.
13. **A gift above a certain amount:** "Spend $300 and get a free dessert".
14. **Upgrade your order:** "Make it large for $20 more".
15. **A discounted add-on:** "Coffee is half price with your slice of cake".

More ideas in [how to increase the average check](post:ticket).

## To bring them back

16. **Stamp card:** the tenth coffee is free. Compare a [stamp card or a loyalty app](post:lealtad).
17. **A birthday gift** during the customer's birthday week; here's [how to run birthday promotions](post:cumpleanos).
18. **A next-visit coupon** handed out with the receipt.
19. **A special price for regulars** one day a month.
20. **"We miss you":** an offer for people who haven't been in for a while; see [how to win back lost customers](post:recuperar).

## Seasonal and special dates

21. **Mother's Day:** a treat for mum or a complimentary dessert.
22. **Back to school:** combos for students and teachers.
23. **Day of the Dead:** traditional sweet bread with hot chocolate at a special price.
24. **Year-end holidays:** packages for gatherings and gifts.
25. **Your business's anniversary:** celebrate with your customers.

Plan ahead with our [Mexico promotions calendar](post:calendario).

## How to choose the right promotion

Before choosing, answer three questions:

- **What do I want to achieve?** New customers, a fuller time slot, a bigger check or repeat visits.
- **What does it cost me?** Work out the real cost; we show you how in [how to tell if a promotion is profitable](post:rentable).
- **How will I measure it?** Without measuring, you don't know if it worked. A coupon with a code tells you exactly how many people came.

## Golden rules for any promotion

- **One clear offer** at a time. Too many confuse people.
- **An end date** and, where relevant, a time window.
- **Limits** to protect your margin: how many coupons in total and how many per person.
- **A real photo** of the product.
- **Visible conditions**, with no fine-print surprises.

## Post it where people nearby will see it

A promotion nobody sees is useless. Put it on your sign, on your social media and in an app that shows it to people nearby. On Promofy you can create it in minutes from a template or from your menu, choose days and hours, cap the number of coupons and see how many are redeemed. We explain it in [how to create your first promotion](post:primera).
`,
    },
  },
  {
    id: "tipos",
    category: "promociones",
    image: "2x1-descuento-o-regalo-que-promocion-conviene",
    date,
    es: {
      slug: "2x1-descuento-o-regalo-que-promocion-conviene",
      title: "2x1, descuento o regalo: ¿qué promoción le conviene a tu negocio?",
      description:
        "Comparamos el 2x1, el 3x2, el descuento en porcentaje, el descuento fijo, el producto gratis y la oferta de cumpleaños: cuándo usar cada uno y cuánto cuesta.",
      imageAlt: "Amigos brindando con copas de vino tinto",
      body: `
No todas las promociones hacen lo mismo. Un 2x1 trae gente en grupo, un descuento pequeño anima a decidir, un regalo hace que te prueben sin bajar tus precios. Elegir bien depende de **qué quieres lograr y cuánto te cuesta**. Aquí comparamos los tipos más comunes.

## Resumen rápido

| Tipo | Ideal para | Cuidado con |
|---|---|---|
| 2x1 | Traer gente nueva en pareja o grupo | Productos con margen bajo |
| 3x2 | Vender más unidades por cliente | Que se lleven sólo lo más barato |
| % de descuento | Animar a decidir, ofertas amplias | Acostumbrar a la gente a esperar descuentos |
| $ de descuento | Tickets altos, compras mínimas | Que el monto se note poco |
| Producto gratis | Que prueben algo nuevo | Elegir un regalo con costo bajo |
| Cumpleaños | Fidelizar y crear recuerdo | Pedir datos sin explicar para qué |

## 2x1: el imán de grupos

El 2x1 es la promoción más fácil de entender y una de las que más atrae. Funciona muy bien en comida, bebidas, entradas y servicios que se disfrutan acompañado.

**Cuándo usarlo:** para llenar un horario flojo, lanzar un producto o atraer clientes nuevos. Ojo: en un 2x1 regalas el 50% de lo que vendes en esa compra, así que úsalo en productos con buen margen. Te explicamos más en [qué es un 2x1 y cómo aprovecharlo](post:dos-por-uno).

## 3x2: más unidades por compra

El cliente paga dos y se lleva tres. El "descuento" equivale a un tercio, pero vendes más unidades. Ideal para panaderías, cervezas, tacos, piezas de pan o productos que se compran en cantidad.

**Consejo:** define que el producto de regalo sea el de menor precio, y escríbelo en las condiciones.

## Descuento en porcentaje

"20% en toda la carta" es claro y flexible. Sirve para fechas especiales o para animar a decidir a alguien que ya te estaba considerando.

**Cuidado:** si lo haces muy seguido, la gente aprende a esperar el descuento y deja de comprar a precio normal. Úsalo con fecha de fin clara.

## Descuento fijo en dinero

"$50 de descuento en compras de $300" funciona mejor en tickets altos: estéticas, spas, restaurantes con platillos más caros. Además, el monto mínimo ayuda a subir el ticket promedio.

## Producto gratis

"Postre de cortesía con tu comida" o "corte de cejas gratis con tu tinte". Es muy atractivo porque **no bajas tus precios** y el costo real del regalo suele ser bajo. Excelente para que prueben un producto nuevo.

## Oferta de cumpleaños

Un regalo o descuento en la semana del cumpleaños del cliente. Genera una emoción positiva muy fuerte y fideliza. En Promofy, la oferta de cumpleaños se puede usar desde 7 días antes hasta 7 días después del cumpleaños de la persona, una vez al año. Lee [promociones de cumpleaños para clientes](post:cumpleanos).

## Un ejemplo para comparar el costo

Supongamos un café que vende un capuchino en $60 y le cuesta $18 hacerlo (ingredientes y vaso). Números de ejemplo para ilustrar:

| Promoción | El cliente paga | Tu costo | Te queda |
|---|---|---|---|
| Precio normal (1 café) | $60 | $18 | $42 |
| 2x1 (2 cafés) | $60 | $36 | $24 |
| 20% de descuento (1 café) | $48 | $18 | $30 |
| Café + galleta gratis (costo $6) | $60 | $24 | $36 |

El 2x1 deja menos por compra, pero puede traer a dos personas nuevas. El regalo protege mejor el margen. Ninguna es "mejor": depende de tu objetivo. Para hacer estas cuentas con tus números, sigue [cómo calcular si una promoción es rentable](post:rentable).

## Cómo decidir

- **¿Quieres clientes nuevos?** 2x1 o producto gratis.
- **¿Quieres vender más por persona?** 3x2, combo o descuento con monto mínimo.
- **¿Quieres que regresen?** Cumpleaños, sellos o cupón para la próxima visita.
- **¿Quieres llenar un horario?** 2x1 o descuento sólo en ese horario.

En Promofy eliges el tipo (porcentaje, monto, 2x1, 3x2, producto gratis o cumpleaños), los días y el horario, y cuántos cupones dar en total y por persona. Si buscas más inspiración, revisa nuestras [25 ideas de promociones](post:ideas).
`,
    },
    en: {
      slug: "bogo-discount-or-freebie-which-promotion",
      title: "BOGO, Discount or Freebie: Which Promotion Is Right for You?",
      description:
        "We compare 2-for-1, 3-for-2, percentage off, money off, free items and birthday offers: when to use each one and what each really costs you.",
      imageAlt: "Friends toasting with glasses of red wine",
      body: `
Not all promotions do the same job. A 2-for-1 (buy one, get one free) brings people in groups, a small discount nudges a decision, and a freebie gets people to try you without cutting your prices. Choosing well depends on **what you want to achieve and what it costs you**. Here's how the most common types compare.

## Quick summary

| Type | Best for | Watch out for |
|---|---|---|
| 2-for-1 | Bringing in new people, in pairs or groups | Low-margin products |
| 3-for-2 | Selling more units per customer | People only taking the cheapest items |
| % off | Nudging decisions, broad offers | Training people to wait for discounts |
| $ off | Higher checks, minimum spend | An amount too small to notice |
| Free item | Getting people to try something new | Choosing a low-cost gift |
| Birthday | Loyalty and a lasting memory | Asking for data without saying why |

## 2-for-1: a magnet for groups

The 2-for-1 is the easiest promotion to understand and one of the most attractive. It works very well for food, drinks, tickets and services people enjoy with company.

**When to use it:** to fill a slow time slot, launch a product or attract new customers. Note: in a 2-for-1 you give away 50% of what you sell in that purchase, so use it on products with a good margin. More in [how 2-for-1 deals work](post:dos-por-uno).

## 3-for-2: more units per purchase

The customer pays for two and takes three. The "discount" is a third, but you sell more units. Ideal for bakeries, beers, tacos, pastries or anything bought in quantity.

**Tip:** make the free item the cheapest one, and say so in the conditions.

## Percentage off

"20% off the whole menu" is clear and flexible. It's useful for special dates or to tip someone who was already considering you.

**Careful:** do it too often and people learn to wait for the discount and stop buying at full price. Always give it a clear end date.

## Money off

"$50 off when you spend $300" works best with higher checks: salons, spas, restaurants with pricier dishes. The minimum spend also helps raise the average check.

## Free item

"Complimentary dessert with your meal" or "free brow shaping with your colour". Very attractive because **you don't lower your prices**, and the real cost of the gift is usually low. Great for getting people to try a new product.

## Birthday offer

A gift or discount during the customer's birthday week. It creates a strong positive emotion and builds loyalty. On Promofy, a birthday offer can be used from 7 days before to 7 days after the person's birthday, once a year. Read [birthday promotions for customers](post:cumpleanos).

## An example to compare the cost

Say a coffee shop sells a cappuccino for $60 and it costs $18 to make (ingredients and cup). Example numbers, just to illustrate:

| Promotion | Customer pays | Your cost | You keep |
|---|---|---|---|
| Full price (1 coffee) | $60 | $18 | $42 |
| 2-for-1 (2 coffees) | $60 | $36 | $24 |
| 20% off (1 coffee) | $48 | $18 | $30 |
| Coffee + free cookie (cost $6) | $60 | $24 | $36 |

The 2-for-1 leaves you less per purchase, but can bring in two new people. The free item protects your margin better. None is "the best": it depends on your goal. To run these numbers with your own figures, follow [how to tell if a promotion is profitable](post:rentable).

## How to decide

- **Want new customers?** 2-for-1 or a free item.
- **Want to sell more per person?** 3-for-2, a combo or money off with a minimum spend.
- **Want them to come back?** Birthday, stamps or a next-visit coupon.
- **Want to fill a time slot?** 2-for-1 or a discount only in that slot.

On Promofy you pick the type (percentage, amount, 2-for-1, 3-for-2, free item or birthday), the days and hours, and how many coupons to give in total and per person. For more inspiration, see our [25 promotion ideas](post:ideas).
`,
    },
  },
  {
    id: "rentable",
    category: "promociones",
    image: "como-calcular-si-una-promocion-es-rentable",
    date,
    es: {
      slug: "como-calcular-si-una-promocion-es-rentable",
      title: "Cómo calcular si una promoción es rentable (con ejemplos)",
      description:
        "Aprende a calcular el costo real de una promoción, cuántas ventas extra necesitas para no perder y cómo poner límites para proteger tu margen.",
      imageAlt: "Pan recién horneado junto a una tarjeta con el cálculo de costo y margen de una promoción",
      body: `
Una promoción puede llenar tu negocio y aun así hacerte perder dinero. O puede parecer cara y ser la mejor inversión del mes. La diferencia está en hacer **unas cuentas sencillas antes de lanzarla**. No necesitas ser contador: con tu precio, tu costo y una calculadora basta.

## Los tres números que necesitas

1. **Precio de venta** del producto.
2. **Costo variable**: lo que te cuesta hacer una unidad más (ingredientes, empaque, comisión de pago). No incluyas renta ni sueldos fijos, que pagas de todos modos.
3. **Margen por unidad** = precio − costo variable.

Ejemplo con números ilustrativos: una pizza mediana se vende en $180 y su costo variable es de $60. El margen por pizza es de $120.

## Calcula cuánto te cuesta la promoción

Con un 2x1 en esa pizza:

- El cliente paga $180.
- Tú pones dos pizzas: $120 de costo.
- Te quedan $60 de margen, en vez de $120.

Cada 2x1 te cuesta **$60 de margen** comparado con vender una pizza normal. Pero esa comparación sólo es justa si esa persona iba a venir de todos modos.

## La pregunta clave: ¿son ventas nuevas?

El costo real de una promoción depende de quién la usa:

- **Clientes que vendrían de todos modos:** con ellos pierdes margen.
- **Clientes nuevos o visitas extra:** con ellos ganas margen que no tenías.

Por eso las mejores promociones se enfocan en **horarios flojos**, en **gente que todavía no te conoce** o en **productos que suben el ticket**. Así la mayoría de quienes las usan son ventas que no habrías tenido.

## El punto de equilibrio

Para saber cuántas visitas nuevas necesitas para no perder, compara lo que pierdes con lo que ganas. Siguiendo el ejemplo:

- Si 20 clientes habituales usan el 2x1, pierdes 20 × $60 = $1,200 de margen.
- Cada cliente nuevo que usa el 2x1 te deja $60 de margen.
- Necesitas 20 clientes nuevos para quedar tablas… **sin contar lo que gastan además** (bebidas, postre) ni si regresan.

Y ahí está la clave: casi nadie pide sólo la pizza. Si cada cliente nuevo además pide una bebida con $25 de margen, cada visita nueva deja $85, y el equilibrio baja. Y si una parte regresa otro día a precio normal, la promoción se paga sola.

## Pon límites para proteger tu margen

Las promociones rentables casi siempre tienen límites:

- **Horario y días:** sólo de lunes a jueves de 4 a 7 pm.
- **Total de cupones:** por ejemplo, 50 en toda la promoción.
- **Por persona:** uno por cliente.
- **Fecha de fin:** que no se vuelva tu precio normal.
- **Producto específico:** el que tiene mejor margen.

En Promofy todo esto se configura al crear la promoción: días activos, horario, cupones totales (o ilimitados) y por cliente. Cuando se acaban los cupones, la oferta se agota sola.

## Mide el resultado real

Al terminar, compara:

| Pregunta | Dónde verlo |
|---|---|
| ¿Cuántos cupones se canjearon? | Tus estadísticas de canjes |
| ¿Subieron las ventas en ese horario? | Tu caja o punto de venta |
| ¿Cuánto gastaron además? | Tickets con cupón vs. sin cupón |
| ¿Cuántos regresaron? | Clientes nuevos que vuelven |

Te explicamos cada número en [cómo leer tus estadísticas](post:estadisticas) y cómo seguir a quienes regresan en [cómo medir la recompra](post:recompra).

## Plantilla rápida

Antes de lanzar, llena esto:

- Producto y precio:
- Costo variable:
- Margen normal:
- Margen con la promoción:
- Pérdida por cada cliente que vendría de todos modos:
- Ganancia por cada cliente nuevo (incluyendo lo que suele gastar además):
- Límites: días, horario, total de cupones, por persona.

> **Regla práctica:** si la promoción va en un horario en el que tu negocio está medio vacío, casi cualquier venta extra suma, porque la renta y los sueldos ya los estás pagando.

¿Ya tienes los números? Elige el formato en [2x1, descuento o regalo](post:tipos) y publícala en [Promofy gratis](signup).
`,
    },
    en: {
      slug: "how-to-tell-if-a-promotion-is-profitable",
      title: "How to Tell If a Promotion Is Profitable (With Examples)",
      description:
        "Learn to work out the real cost of a promotion, how many extra sales you need to break even and how to set limits that protect your margin.",
      imageAlt: "Freshly baked bread next to a card showing a promotion's cost and margin calculation",
      body: `
A promotion can pack your place and still lose you money. Or it can look expensive and turn out to be the best investment of the month. The difference is running **a few simple numbers before you launch it**. You don't need to be an accountant: your price, your cost and a calculator are enough.

## The three numbers you need

1. **Selling price** of the product.
2. **Variable cost**: what it costs to make one more unit (ingredients, packaging, card fees). Leave out rent and fixed salaries, which you pay anyway.
3. **Margin per unit** = price − variable cost.

An example with illustrative numbers: a medium pizza sells for $180 and its variable cost is $60. The margin per pizza is $120.

## Work out what the promotion costs

With a 2-for-1 on that pizza:

- The customer pays $180.
- You hand over two pizzas: $120 in cost.
- You keep $60 in margin, instead of $120.

Each 2-for-1 costs you **$60 in margin** compared with selling one pizza normally. But that comparison is only fair if that person would have come anyway.

## The key question: are these new sales?

The real cost of a promotion depends on who uses it:

- **Customers who would have come anyway:** you lose margin on them.
- **New customers or extra visits:** you gain margin you didn't have.

That's why the best promotions target **slow hours**, **people who don't know you yet** or **products that raise the check**. That way most people using them are sales you wouldn't otherwise have had.

## Break-even

To know how many new visits you need to avoid a loss, compare what you lose with what you gain. Continuing the example:

- If 20 regulars use the 2-for-1, you lose 20 × $60 = $1,200 in margin.
- Each new customer using the 2-for-1 leaves you $60 in margin.
- You need 20 new customers to break even… **not counting what they spend on top** (drinks, dessert) or whether they come back.

And that's the point: almost nobody orders just the pizza. If each new customer also orders a drink with a $25 margin, each new visit leaves $85, and break-even drops. If some of them come back another day at full price, the promotion pays for itself.

## Set limits to protect your margin

Profitable promotions almost always have limits:

- **Days and hours:** only Monday to Thursday, 4 to 7 pm.
- **Total coupons:** for example, 50 for the whole promotion.
- **Per person:** one per customer.
- **An end date:** so it doesn't become your normal price.
- **A specific product:** the one with the best margin.

On Promofy you set all of this when you create the promotion: active days, hours, total coupons (or unlimited) and per customer. When the coupons run out, the offer sells out on its own.

## Measure the real result

When it ends, compare:

| Question | Where to look |
|---|---|
| How many coupons were redeemed? | Your redemption analytics |
| Did sales rise in that time slot? | Your till or point of sale |
| How much did they spend on top? | Checks with a coupon vs. without |
| How many came back? | New customers who return |

We explain each number in [how to read your analytics](post:estadisticas) and how to track people who come back in [how to measure repeat customers](post:recompra).

## Quick template

Before launching, fill this in:

- Product and price:
- Variable cost:
- Normal margin:
- Margin with the promotion:
- Loss per customer who would have come anyway:
- Gain per new customer (including what they usually spend on top):
- Limits: days, hours, total coupons, per person.

> **Rule of thumb:** if the promotion runs when your place is half empty, almost any extra sale adds up, because you're already paying the rent and the wages.

Got your numbers? Pick the format in [BOGO, discount or freebie](post:tipos) and post it on [Promofy for free](signup).
`,
    },
  },
  {
    id: "happy-hour",
    category: "promociones",
    image: "happy-hour-como-organizarlo",
    date,
    es: {
      slug: "happy-hour-como-organizarlo",
      title: "Happy hour: cómo organizarlo para llenar tu negocio",
      description:
        "Cómo armar un happy hour que sí llene tu bar, restaurante o cafetería: elegir horario, productos y precios, comunicarlo bien y medir si funciona.",
      imageAlt: "Bartender sirviendo un coctel en una barra iluminada",
      body: `
El happy hour es una de las promociones más usadas para llenar las horas flojas, y con razón: convierte un horario en el que tu negocio está medio vacío en un momento con ambiente. Pero un happy hour mal planeado sólo regala producto. Aquí te decimos cómo hacerlo bien.

## Qué es un happy hour (y qué no)

Es un **horario fijo con precios especiales** en ciertos productos, normalmente a media tarde o al salir del trabajo. No tiene que ser sólo de bebidas con alcohol: una cafetería puede tener happy hour de cafés fríos y una panadería, de pan al final del día.

## Elige el horario correcto

El happy hour debe ir donde **más espacio vacío tienes**, no donde ya estás lleno. Revisa tus ventas por hora durante un par de semanas y busca el hueco. Horarios comunes:

- De 4 a 7 pm entre semana, al salir de trabajar o de la escuela.
- La primera hora después de abrir por la tarde.
- Para cafeterías: de 3 a 5 pm, después de la comida.

> **Consejo:** si quieres llenar días específicos, combina el happy hour con nuestra guía de [cómo llenar tu restaurante entre semana](post:entre-semana).

## Elige qué productos incluir

No pongas todo el menú. Elige productos que:

- **Tengan buen margen**, para que el descuento no te deje en números rojos.
- **Se preparen rápido**, porque en happy hour hay más pedidos al mismo tiempo.
- **Inviten a pedir algo más**: una botana, algo para compartir.

Una fórmula que funciona: bebidas seleccionadas en 2x1 o a precio especial, y botanas a precio normal o en combo.

## Pon precios que se entiendan

Ofertas claras se venden solas:

- "2x1 en cervezas nacionales de 5 a 7 pm"
- "Cocteles de la casa a $79 de lunes a jueves de 6 a 8"
- "Café frío + galleta a $65 de 3 a 5"

Antes de definir el precio, haz las cuentas con [cómo calcular si una promoción es rentable](post:rentable).

## Comunícalo bien

Un happy hour que nadie conoce no llena nada:

- **En el local:** pizarrón en la entrada, menú especial en las mesas.
- **En redes:** una historia diaria a la hora en que empieza.
- **A la gente cercana:** publícalo en una app de ofertas cercanas para que lo vea quien está en tu zona justo a esa hora. En Promofy puedes poner días activos y un horario diario, para que la oferta sólo se muestre durante el happy hour.

## Cuida la experiencia

- **Personal suficiente.** Si el happy hour funciona, vas a tener más pedidos de golpe.
- **Música y ambiente** desde el inicio.
- **Termina a tiempo** y avisa unos minutos antes: "Última ronda de happy hour".

## Responsabilidad con el alcohol

Si tu happy hour incluye alcohol:

- Revisa los reglamentos de tu municipio y estado sobre venta y promociones de bebidas alcohólicas.
- Sólo vende a mayores de edad y pide identificación cuando haya duda.
- No promuevas el consumo excesivo: evita mensajes tipo "barra libre" si no puedes controlarla.
- Ofrece opciones sin alcohol a buen precio, y promueve el regreso seguro a casa.

## Mide si funciona

Después de dos o tres semanas, revisa:

- ¿Subieron las ventas en ese horario?
- ¿La gente pide algo más además de lo que está en promoción?
- ¿Se quedan después de que termina?
- ¿Cuántos cupones de happy hour se canjearon?

Si las ventas suben pero el margen baja demasiado, ajusta productos o precios. Si nada cambia, mueve el horario o mejora la comunicación.

Más ideas para bares en [promociones para bares](post:bares) y para todo tipo de negocio en [25 ideas de promociones](post:ideas).
`,
    },
    en: {
      slug: "how-to-run-a-happy-hour",
      title: "How to Run a Happy Hour That Fills Your Place",
      description:
        "How to set up a happy hour that actually fills your bar, restaurant or coffee shop: choosing hours, products and prices, getting the word out and measuring it.",
      imageAlt: "Bartender pouring a cocktail at an illuminated bar",
      body: `
Happy hour is one of the most popular promotions for filling slow hours, and for good reason: it turns a time when your place is half empty into a lively moment. But a badly planned happy hour just gives product away. Here's how to do it right.

## What a happy hour is (and isn't)

It's a **fixed time slot with special prices** on certain products, usually mid-afternoon or after work. It doesn't have to be only alcoholic drinks: a coffee shop can run an iced-coffee happy hour, and a bakery can do one for bread at the end of the day.

## Pick the right time

Happy hour should go where you have **the most empty space**, not where you're already full. Look at your sales by hour for a couple of weeks and find the gap. Common slots:

- 4 to 7 pm on weekdays, when people leave work or school.
- The first hour after opening in the afternoon.
- For coffee shops: 3 to 5 pm, after lunch.

> **Tip:** if you want to fill specific days, combine happy hour with our guide on [how to fill your restaurant on weekdays](post:entre-semana).

## Choose which products to include

Don't discount the whole menu. Pick products that:

- **Have a good margin**, so the discount doesn't put you in the red.
- **Are quick to make**, because happy hour brings more orders at once.
- **Invite another order**: a snack, something to share.

A formula that works: selected drinks at 2-for-1 or a special price, and snacks at full price or in a combo.

## Use prices people understand

Clear offers sell themselves:

- "2-for-1 on domestic beers from 5 to 7 pm"
- "House cocktails at $79, Monday to Thursday, 6 to 8"
- "Iced coffee + cookie for $65, 3 to 5"

Before setting the price, run the numbers with [how to tell if a promotion is profitable](post:rentable).

## Get the word out

A happy hour nobody knows about fills nothing:

- **In the venue:** a chalkboard at the entrance, a special menu on the tables.
- **On social media:** a story every day when it starts.
- **To people nearby:** post it on a nearby-deals app so people in your area see it right at that time. On Promofy you can set active days and a daily time window, so the offer only shows during happy hour.

## Take care of the experience

- **Enough staff.** If happy hour works, orders arrive all at once.
- **Music and atmosphere** from the start.
- **End on time** and give a heads-up a few minutes before: "Last happy hour round".

## Be responsible with alcohol

If your happy hour includes alcohol:

- Check your local regulations on selling and promoting alcoholic drinks.
- Only serve adults and ask for ID when in doubt.
- Don't encourage excessive drinking: avoid "open bar" messages if you can't control it.
- Offer alcohol-free options at a good price, and encourage safe ways home.

## Measure whether it works

After two or three weeks, check:

- Did sales rise in that time slot?
- Do people order something beyond the promotion?
- Do they stay after it ends?
- How many happy hour coupons were redeemed?

If sales rise but the margin drops too much, adjust products or prices. If nothing changes, move the time slot or improve how you promote it.

More ideas for bars in [bar promotion ideas](post:bares), and for every kind of business in [25 promotion ideas](post:ideas).
`,
    },
  },
  {
    id: "calendario",
    updated: "2026-12-25",
    category: "promociones",
    image: "calendario-de-promociones-mexico",
    date,
    es: {
      slug: "calendario-de-promociones-mexico",
      title: "Calendario de promociones 2027 en México: fechas clave mes por mes",
      description:
        "Las fechas que más venden en México en 2027, mes por mes: Día del Amor, Semana Santa, Día de las Madres, Buen Fin y más, con ideas de promociones para cada una.",
      imageAlt: "Calendario anual con fechas de promociones marcadas para negocios en México",
      body: `
Las promociones que mejor funcionan se planean con tiempo. Este calendario junta las fechas que más mueven a los clientes en México, con ideas para cada una. Úsalo para planear tu año y para no enterarte de una fecha importante cuando ya pasó.

> **Antes de empezar:** algunas fechas cambian cada año (Semana Santa, Hot Sale, El Buen Fin). Revisa las fechas exactas del año en curso antes de planear.

## Fechas clave de 2027

| Fecha | Qué se celebra | Día |
|---|---|---|
| 1 de febrero | Puente por el Día de la Constitución | Lunes |
| 14 de febrero | Día del Amor y la Amistad | Domingo |
| 15 de marzo | Puente por el natalicio de Benito Juárez | Lunes |
| 21 al 28 de marzo | Semana Santa (Pascua el 28) | Domingo a domingo |
| 30 de abril | Día del Niño | Viernes |
| 10 de mayo | Día de las Madres | Lunes |
| 20 de junio | Día del Padre | Domingo |
| 15 y 16 de septiembre | Fiestas Patrias | Miércoles y jueves |
| 1 y 2 de noviembre | Día de Muertos | Lunes y martes |
| 15 de noviembre | Puente por la Revolución | Lunes |
| 12 de diciembre | Día de la Virgen de Guadalupe | Domingo |

Las fechas del Hot Sale y de El Buen Fin 2027 se anuncian durante el año.

## Enero

- **Día de Reyes (6 de enero):** rosca, chocolate caliente, regalos para niños. Ideal para panaderías y cafeterías: "Rosca + chocolate para 4".
- **Cuesta de enero:** la gente gasta menos. Funcionan combos económicos y promociones de valor.
- **Propósitos de año nuevo:** opciones saludables, paquetes en gimnasios y spas.

## Febrero

- **Día de la Candelaria (2 de febrero):** tamales y atole.
- **Día del Amor y la Amistad (14 de febrero):** cenas para dos, 2x1, paquetes de regalo, flores y postres.

## Marzo y abril

- **Cuaresma:** mariscos y platillos sin carne.
- **Semana Santa:** muchos viajan y otros se quedan. Si estás en zona turística, prepárate; si no, haz ofertas para los que se quedan.
- **Día del Niño (30 de abril):** menús infantiles, regalos, actividades en familia.

## Mayo

- **Día de las Madres (10 de mayo):** de los días más fuertes del año para restaurantes, florerías, estéticas y spas. Ofrece reservaciones con anticipación y algún detalle para mamá.
- **Día del Maestro (15 de mayo)** y **Día del Estudiante (23 de mayo):** descuentos con credencial.
- **Hot Sale (fin de mayo o inicio de junio, según el año):** temporada de ofertas en línea. Aunque vendas en tienda física, la gente está en modo ofertas.

## Junio y julio

- **Día del Padre (tercer domingo de junio):** cortes, parrillas, cerveza, barbería, regalos.
- **Vacaciones de verano:** actividades para niños, combos familiares, ofertas en horario de tarde.

## Agosto

- **Regreso a clases:** útiles, uniformes, cortes de cabello, desayunos rápidos para estudiantes y combos para papás.

## Septiembre

- **Fiestas Patrias (15 y 16 de septiembre):** pozole, chiles en nogada, antojitos, bebidas y decoración. Ideal para paquetes para reuniones.

## Octubre y noviembre

- **Halloween (31 de octubre)** y **Día de Muertos (1 y 2 de noviembre):** pan de muerto, chocolate, flor de cempasúchil, maquillaje y eventos temáticos.
- **El Buen Fin (noviembre, fechas variables):** el fin de semana de ofertas más esperado. Prepara tu oferta, tus límites de cupones y tu inventario con tiempo.
- **Revolución Mexicana (tercer lunes de noviembre, puente):** más gente sale a pasear y a comer.

## Diciembre

- **Guadalupe-Reyes (del 12 de diciembre al 6 de enero):** temporada de reuniones, posadas y fiestas.
- **Posadas (16 al 24 de diciembre):** paquetes para grupos, ponche, tamales, piñatas.
- **Navidad y Año Nuevo:** cenas, regalos, cortes de cabello, uñas y arreglos. Publica tu horario especial con tiempo.

## Cómo usar este calendario

1. **Marca tres a cinco fechas** que tengan más sentido para tu negocio. No tienes que hacer algo en todas.
2. **Empieza a preparar con 3 a 4 semanas** de anticipación: producto, inventario, personal, fotos.
3. **Publica la promoción una o dos semanas antes**, para que la gente la tenga en mente.
4. **Pon fecha de fin y límites.** Te explicamos por qué en [cómo calcular si una promoción es rentable](post:rentable).
5. **Mide y anota** qué funcionó para repetirlo el próximo año.

## Programa tus promociones

En Promofy puedes crear una promoción con fecha de inicio y de fin, días activos y horario diario. Así dejas lista, por ejemplo, tu oferta del Día de las Madres desde abril y se publica sola en la fecha. Te lo explicamos paso a paso en [cómo crear tu primera promoción](post:primera).

Si buscas ideas concretas, revisa [25 ideas de promociones para negocios pequeños](post:ideas) y [promociones de cumpleaños](post:cumpleanos), que funcionan todo el año.
`,
    },
    en: {
      slug: "mexico-promotions-calendar",
      title: "Mexico Promotions Calendar 2027: Key Dates Month by Month",
      description:
        "The dates that sell most in Mexico in 2027, month by month: Valentine's Day, Holy Week, Mother's Day, El Buen Fin and more, with promotion ideas for each.",
      imageAlt: "Year calendar with promotion dates marked for businesses in Mexico",
      body: `
The promotions that work best are planned ahead. This calendar gathers the dates that move customers most in Mexico, with ideas for each one. Use it to plan your year and to avoid discovering an important date after it's gone.

> **Before you start:** some dates change every year (Holy Week, Hot Sale, El Buen Fin). Check this year's exact dates before planning.

## Key dates in 2027

| Date | Occasion | Day |
|---|---|---|
| February 1 | Constitution Day long weekend | Monday |
| February 14 | Valentine's Day (Día del Amor y la Amistad) | Sunday |
| March 15 | Benito Juárez's birthday long weekend | Monday |
| March 21 to 28 | Holy Week (Easter on the 28th) | Sunday to Sunday |
| April 30 | Children's Day | Friday |
| May 10 | Mother's Day | Monday |
| June 20 | Father's Day | Sunday |
| September 15 and 16 | Independence celebrations | Wednesday and Thursday |
| November 1 and 2 | Day of the Dead | Monday and Tuesday |
| November 15 | Revolution Day long weekend | Monday |
| December 12 | Our Lady of Guadalupe | Sunday |

The 2027 dates for Hot Sale and El Buen Fin are announced during the year.

## January

- **Three Kings' Day (January 6):** rosca de reyes, hot chocolate, gifts for kids. Ideal for bakeries and coffee shops: "Rosca + hot chocolate for 4".
- **The January slump ("cuesta de enero"):** people spend less. Budget combos and value offers work well.
- **New Year's resolutions:** healthy options, gym and spa packages.

## February

- **Candlemas (February 2):** tamales and atole.
- **Valentine's Day / Love and Friendship Day (February 14):** dinners for two, 2-for-1s, gift packs, flowers and desserts.

## March and April

- **Lent:** seafood and meat-free dishes.
- **Holy Week:** many people travel and others stay home. In a tourist area, get ready; elsewhere, make offers for those who stay.
- **Children's Day (April 30):** kids' menus, gifts, family activities.

## May

- **Mother's Day (May 10):** one of the biggest days of the year for restaurants, florists, salons and spas. Take bookings early and add a little something for mum.
- **Teachers' Day (May 15)** and **Students' Day (May 23):** discounts with an ID card.
- **Hot Sale (late May or early June, depending on the year):** an online shopping season. Even if you sell in a physical shop, people are in deal mode.

## June and July

- **Father's Day (third Sunday of June):** steaks, grills, beer, barbershops, gifts.
- **Summer holidays:** activities for kids, family combos, afternoon offers.

## August

- **Back to school:** supplies, uniforms, haircuts, quick breakfasts for students and combos for parents.

## September

- **Independence celebrations (September 15 and 16):** pozole, chiles en nogada, street-food favourites, drinks and decorations. Ideal for party packages.

## October and November

- **Halloween (October 31)** and **Day of the Dead (November 1 and 2):** pan de muerto, hot chocolate, marigolds, face paint and themed events.
- **El Buen Fin (November, dates vary):** the most anticipated sales weekend. Prepare your offer, coupon limits and stock well ahead.
- **Revolution Day (third Monday of November, long weekend):** more people go out to stroll and eat.

## December

- **The Guadalupe–Reyes season (December 12 to January 6):** a run of gatherings, posadas and parties.
- **Posadas (December 16 to 24):** group packages, ponche, tamales, piñatas.
- **Christmas and New Year:** dinners, gifts, haircuts, nails and styling. Post your holiday hours early.

## How to use this calendar

1. **Pick three to five dates** that make the most sense for your business. You don't have to do something for all of them.
2. **Start preparing 3 to 4 weeks ahead**: product, stock, staff, photos.
3. **Publish the promotion one or two weeks before**, so people keep it in mind.
4. **Set an end date and limits.** We explain why in [how to tell if a promotion is profitable](post:rentable).
5. **Measure and take notes** on what worked, so you can repeat it next year.

## Schedule your promotions

On Promofy you can create a promotion with a start and end date, active days and daily hours. That way you can set up, say, your Mother's Day offer in April and it goes live on its own. We walk through it in [how to create your first promotion](post:primera).

For concrete ideas, see [25 promotion ideas for small businesses](post:ideas) and [birthday promotions](post:cumpleanos), which work all year round.
`,
    },
  },
  {
    id: "cupones",
    category: "promociones",
    image: "cupones-digitales-como-funcionan",
    date,
    es: {
      slug: "cupones-digitales-como-funcionan",
      title: "Cupones digitales: cómo funcionan y por qué convienen",
      description:
        "Qué son los cupones digitales, cómo se canjean con código QR, cómo evitar abusos con límites y vigencia, y qué ventajas tienen frente a los cupones impresos.",
      imageAlt: "Celular mostrando un cupón digital con código QR listo para canjear en caja",
      body: `
Los cupones de papel se pierden, se fotocopian y casi nunca se miden. Los **cupones digitales** resuelven esos tres problemas: viven en el celular del cliente, tienen un código único y te dicen exactamente cuántas personas los usaron. Así funcionan.

## Qué es un cupón digital

Es una oferta que el cliente guarda en su celular y que se canjea en tu negocio mostrando un **código QR** o un **código de texto**. Cada cupón está ligado a una promoción, tiene vigencia y, normalmente, es personal.

## Cómo funciona, paso a paso

Con Promofy, el recorrido es este:

1. **Tú creas la promoción** en tu panel: tipo de oferta, foto, días, horario y límites.
2. **La gente cercana la ve** en la app, en el mapa o en una notificación con la foto.
3. **El cliente toca "¡Quiero mi cupón!"** y la app genera un cupón con su nombre y un código QR.
4. **El cupón se guarda en "Mis cupones"**, y funciona aunque no haya internet en el momento de canjear.
5. **En caja, escaneas el QR** con la cámara (desde tu panel o desde la app del negocio) o escribes el código de 8 caracteres.
6. **Ves el nombre y la foto del cliente**, confirmas con "Aplicar promoción" y listo: el cupón queda como usado.

## Ventajas frente al cupón impreso

| | Cupón impreso | Cupón digital |
|---|---|---|
| Se pierde u olvida | Muy seguido | Vive en el celular |
| Se puede copiar | Fácil | Código único por persona |
| Sabes cuántos se usaron | Contando papelitos | En tiempo real |
| Llega a gente cercana | Sólo si lo entregas | Lo ve quien está en tu zona |
| Costo de impresión | Sí | No |

## Cómo evitar abusos

Los cupones digitales traen controles que en papel serían imposibles:

- **Un cupón por persona.** Por defecto, cada cliente puede pedir uno por promoción.
- **Límite total.** Por ejemplo, sólo 100 cupones; cuando se acaban, la oferta aparece como agotada.
- **Vigencia.** En Promofy un cupón vale hasta que termine la promoción o 30 días después de pedirlo, lo que pase primero.
- **Código único.** Cada código sólo se puede canjear una vez.
- **Nombre y foto del cliente** al validar, para que sepas que es la persona correcta.

## Qué medir

Un cupón digital deja rastro en cada paso, y eso te ayuda a mejorar:

- **Alcance:** cuántas personas recibieron la oferta.
- **Vistas:** cuántas la abrieron.
- **Cupones pedidos:** cuántas la quisieron.
- **Canjes en tienda:** cuántas vinieron.

Si mucha gente pide el cupón pero pocos lo usan, revisa la vigencia, el horario o las condiciones. Si pocos lo piden, mejora la foto o la oferta. Lo explicamos en [cómo leer tus estadísticas](post:estadisticas).

## Consejos para que tu cupón funcione

- **Una oferta clara**, que se entienda en el título: "2x1 en tacos al pastor".
- **Una foto real** del producto, bien iluminada.
- **Condiciones cortas y visibles.**
- **Un equipo que sepa canjearlo.** Enséñales a escanear el QR antes de lanzar; te dejamos la guía de [cómo validar cupones con código QR](post:qr).

## ¿Y para el cliente?

Para quien usa la app, el cupón digital es más cómodo: no imprime nada, lo tiene siempre en el celular, puede guardarlo como imagen y la app le avisa cuando hay ofertas cerca. Si te interesa ver el otro lado, lee [cómo aprovechar las apps de descuentos](post:apps).

¿Quieres probarlo? [Crea tu cuenta gratis](signup) y publica tu primer cupón hoy. Te guiamos en [cómo crear tu primera promoción](post:primera).
`,
    },
    en: {
      slug: "digital-coupons-how-they-work",
      title: "Digital Coupons: How They Work and Why They Pay Off",
      description:
        "What digital coupons are, how they're redeemed with a QR code, how to prevent abuse with limits and expiry, and why they beat paper coupons.",
      imageAlt: "Phone showing a digital coupon with a QR code ready to redeem at the counter",
      body: `
Paper coupons get lost, photocopied and are almost never measured. **Digital coupons** solve all three problems: they live on the customer's phone, carry a unique code and tell you exactly how many people used them. Here's how they work.

## What a digital coupon is

It's an offer the customer keeps on their phone and redeems at your business by showing a **QR code** or a **text code**. Each coupon is linked to a promotion, has an expiry and is usually personal.

## How it works, step by step

With Promofy, the journey looks like this:

1. **You create the promotion** in your dashboard: offer type, photo, days, hours and limits.
2. **People nearby see it** in the app, on the map or in a notification with the photo.
3. **The customer taps "¡Quiero mi cupón!" (I want my coupon)** and the app creates a coupon in their name with a QR code.
4. **The coupon is saved in "Mis cupones" (My coupons)**, and it works even without internet at the moment of redeeming.
5. **At the counter, you scan the QR code** with the camera (from your dashboard or the business app) or type the 8-character code.
6. **You see the customer's name and photo**, confirm with "Apply promotion" and you're done: the coupon is marked as used.

## Advantages over paper coupons

| | Paper coupon | Digital coupon |
|---|---|---|
| Gets lost or forgotten | Very often | Lives on the phone |
| Can be copied | Easily | One unique code per person |
| You know how many were used | By counting slips | In real time |
| Reaches people nearby | Only if you hand it out | Seen by people in your area |
| Printing cost | Yes | No |

## How to prevent abuse

Digital coupons come with controls that are impossible on paper:

- **One coupon per person.** By default, each customer can claim one per promotion.
- **A total limit.** For example, only 100 coupons; when they run out, the offer shows as sold out.
- **Expiry.** On Promofy a coupon is valid until the promotion ends or 30 days after claiming it, whichever comes first.
- **A unique code.** Each code can only be redeemed once.
- **The customer's name and photo** when validating, so you know it's the right person.

## What to measure

A digital coupon leaves a trace at every step, and that helps you improve:

- **Reach:** how many people received the offer.
- **Views:** how many opened it.
- **Coupons claimed:** how many wanted it.
- **In-store redemptions:** how many came in.

If lots of people claim the coupon but few use it, check the expiry, the hours or the conditions. If few claim it, improve the photo or the offer. We explain it in [how to read your analytics](post:estadisticas).

## Tips to make your coupon work

- **A clear offer**, understandable from the title: "2-for-1 al pastor tacos".
- **A real photo** of the product, well lit.
- **Short, visible conditions.**
- **A team that knows how to redeem it.** Show them how to scan the QR code before launch; here's our guide on [how to validate coupons with a QR code](post:qr).

## And for the customer?

For people using the app, a digital coupon is more convenient: nothing to print, it's always on their phone, they can save it as an image and the app tells them when there are deals nearby. To see the other side, read [how to get the most from deal apps](post:apps).

Want to try it? [Create your free account](signup) and post your first coupon today. We guide you in [how to create your first promotion](post:primera).
`,
    },
  },
];
