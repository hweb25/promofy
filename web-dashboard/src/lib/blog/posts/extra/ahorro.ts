import type { Post } from "../../types";

const date = "2026-12-28";

export const AHORRO_2: Post[] = [
  {
    id: "ah-super",
    category: "ahorro",
    image: "como-ahorrar-en-el-super",
    date,
    es: {
      slug: "como-ahorrar-en-el-super",
      title: "Cómo ahorrar en el súper: 20 trucos que sí funcionan en México",
      description:
        "Trucos para gastar menos en el supermercado: lista, presupuesto, precio por kilo, marcas propias, mercados, temporada, días de ofertas y errores que suben tu ticket.",
      imageAlt: "Portada: cómo ahorrar en el súper, con la pantalla de ofertas cercanas de Promofy",
      body: `
La despensa es uno de los gastos más grandes de cualquier hogar, y también uno de los más fáciles de recortar sin comer peor. Con algunos hábitos puedes ahorrar una buena parte de lo que gastas cada mes en el súper.

## Antes de ir

1. **Revisa qué tienes.** Antes de salir, abre el refri y la alacena. Así no compras lo que ya tienes.
2. **Planea el menú de la semana.** Decidir qué vas a cocinar evita compras "por si acaso".
3. **Haz una lista y respétala.** Ordénala por pasillo para no dar vueltas (y no caer en tentaciones).
4. **Pon un presupuesto.** Lleva una cantidad fija; si pagas con tarjeta, revisa el total antes de pasar a caja.
5. **No vayas con hambre.** Compras más antojos y botanas.
6. **Revisa los folletos y las apps** de ofertas de la semana.

## En el súper

7. **Compara el precio por kilo o por litro,** no el precio del paquete. La etiqueta del anaquel suele mostrarlo.
8. **Prueba las marcas propias** del súper. En básicos como arroz, frijol, azúcar, papel o limpieza la diferencia de calidad suele ser mínima.
9. **Mira arriba y abajo.** Lo más caro suele estar a la altura de los ojos.
10. **Cuidado con el "lleva 3 paga 2"**: sólo ahorras si de verdad lo vas a usar antes de que caduque.
11. **Compra a granel** lo que usas mucho (arroz, frijol, avena) si tienes dónde guardarlo.
12. **Evita los productos picados o listos para comer:** la fruta ya cortada cuesta mucho más por kilo.
13. **Revisa el ticket** antes de salir: a veces la promoción no se aplicó.

## Fuera del súper

14. **Compra frutas y verduras en el mercado o el tianguis.** Suelen ser más frescas y baratas, sobre todo al final del día.
15. **Compra de temporada.** El mango en primavera, la mandarina en invierno: más sabor y mejor precio.
16. **Carne y pollo en la carnicería o pollería del barrio**, por piezas que vas a usar.
17. **Ofertas de panaderías y tiendas cercanas al final del día:** en Promofy te llegan avisos de promos cerca de ti, como pan del día con descuento.

## En casa

18. **Congela porciones.** Pan, carne, tortillas y comida preparada se conservan semanas.
19. **Aprovecha las sobras:** el arroz de ayer para arroz frito, las tortillas duras para chilaquiles.
20. **Guarda bien la comida:** recipientes cerrados y verduras secas duran más.

## Ejemplo: cuánto puedes ahorrar al mes

Una familia de 4 gasta $8,000 al mes en despensa.

| Cambio | Ahorro aproximado al mes |
|---|---|
| Marca propia en 15 básicos | $600 |
| Frutas y verduras en el mercado | $500 |
| Lista y menú semanal (menos antojos y desperdicio) | $700 |
| Comparar precio por kilo | $250 |
| Aprovechar sobras | $300 |
| **Total** | **$2,350** |

Son unos **$28,000 al año**. Los números son un ejemplo: cada hogar es distinto, pero el efecto suele ser grande.

## Errores que suben tu ticket

- Ir sin lista.
- Ir varias veces a la semana "por una cosa".
- Comprar presentaciones grandes de productos que caducan.
- Llenar el carrito de botanas y bebidas.
- Pagar con tarjeta sin revisar el total.

## Preguntas frecuentes

### ¿Qué día conviene ir al súper?

Muchas cadenas tienen días con ofertas de frutas y verduras o de carnes. Revisa los folletos de tu súper; cambian de cadena a cadena y con el tiempo.

### ¿Las marcas propias son de mala calidad?

No necesariamente. Muchas las fabrican empresas conocidas. Pruébalas en básicos y quédate con las que te gusten.

### ¿Conviene comprar en mayoreo?

Sí, si es algo que usas mucho, no caduca pronto y tienes dónde guardarlo. Si no, terminas tirando dinero.

Más ideas para ahorrar en el día a día en [cómo encontrar ofertas cerca de mí](post:cerca) y [gastos hormiga](post:ah-hormiga).
`,
    },
    en: {
      slug: "how-to-save-money-on-groceries",
      title: "How to Save on Groceries: 20 Tricks That Actually Work",
      description:
        "Tricks to spend less at the supermarket: a list, a budget, price per kilo, store brands, markets, seasonal produce, weekly deals and mistakes that push up your bill.",
      imageAlt: "Cover: how to save on groceries, with Promofy's nearby deals screen",
      body: `
Groceries are one of any household's biggest expenses, and one of the easiest to trim without eating worse. A few habits can save a good share of what you spend at the supermarket each month.

## Before you go

1. **Check what you have.** Open the fridge and cupboard before leaving so you don't buy what you already own.
2. **Plan the week's meals.** Deciding what you'll cook avoids "just in case" buys.
3. **Make a list and stick to it.** Sort it by aisle so you don't wander (and get tempted).
4. **Set a budget.** Take a fixed amount; if you pay by card, check the total before the till.
5. **Don't shop hungry.** You buy more snacks and treats.
6. **Check flyers and apps** for this week's deals.

## In the store

7. **Compare price per kilo or litre,** not the pack price. The shelf label usually shows it.
8. **Try the store brand.** For staples like rice, beans, sugar, paper or cleaning products the quality gap is often small.
9. **Look up and down.** The priciest items tend to sit at eye level.
10. **Careful with "buy 3, pay for 2"**: you only save if you'll really use it before it expires.
11. **Buy in bulk** what you use a lot (rice, beans, oats) if you have space.
12. **Avoid pre-cut or ready-to-eat products:** cut fruit costs far more per kilo.
13. **Check your receipt** before leaving: sometimes the deal wasn't applied.

## Outside the supermarket

14. **Buy fruit and veg at the market.** It's often fresher and cheaper, especially late in the day.
15. **Buy in season.** Mango in spring, mandarins in winter: more flavour, better price.
16. **Meat and chicken from the local butcher**, in the cuts you'll actually use.
17. **End-of-day deals at nearby bakeries and shops:** Promofy notifies you of deals near you, such as discounted bread of the day.

## At home

18. **Freeze portions.** Bread, meat, tortillas and cooked food keep for weeks.
19. **Use leftovers:** yesterday's rice for fried rice, stale tortillas for chilaquiles.
20. **Store food properly:** closed containers and dry vegetables last longer.

## Example: how much you can save per month

A family of 4 spends $8,000 a month on groceries.

| Change | Approx. monthly saving |
|---|---|
| Store brand on 15 staples | $600 |
| Fruit and veg from the market | $500 |
| List and weekly menu (fewer treats and less waste) | $700 |
| Comparing price per kilo | $250 |
| Using leftovers | $300 |
| **Total** | **$2,350** |

That's about **$28,000 a year**. The numbers are an example: every household differs, but the effect is usually big.

## Mistakes that push up your bill

- Shopping without a list.
- Going several times a week "for one thing".
- Buying large packs of things that expire.
- Filling the trolley with snacks and drinks.
- Paying by card without checking the total.

## Frequently asked questions

### Which day is best to shop?

Many chains have days with produce or meat deals. Check your supermarket's flyers; they vary by chain and change over time.

### Are store brands poor quality?

Not necessarily. Many are made by well-known companies. Try them on staples and keep the ones you like.

### Is buying in bulk worth it?

Yes, if it's something you use a lot, doesn't expire soon and you have room for it. Otherwise you end up throwing money away.

More everyday saving ideas in [how to find deals near me](post:cerca) and [small daily expenses](post:ah-hormiga).
`,
    },
  },
  {
    id: "ah-presupuesto",
    category: "ahorro",
    image: "como-hacer-un-presupuesto-mensual",
    date,
    es: {
      slug: "como-hacer-un-presupuesto-mensual",
      title: "Cómo hacer un presupuesto mensual personal (método 50/30/20 con ejemplo)",
      description:
        "Guía para hacer tu presupuesto mensual paso a paso: ingresos, gastos fijos y variables, la regla 50/30/20 con un ejemplo en pesos, herramientas y cómo cumplirlo.",
      imageAlt: "Portada: cómo hacer un presupuesto mensual, con la pantalla de ahorro de Promofy",
      body: `
Un presupuesto no es para prohibirte cosas: es para **decidir a dónde va tu dinero** antes de que se vaya solo. Con 30 minutos al mes puedes saber cuánto gastas, en qué y cuánto puedes ahorrar.

## Paso 1: calcula tu ingreso neto

Es lo que realmente llega a tu cuenta, después de impuestos y descuentos. Si cobras por quincena, súmalas. Si tu ingreso varía, usa el promedio de los últimos 3 meses o el mes más bajo, para ir a la segura.

## Paso 2: anota todos tus gastos de un mes

Revisa tu estado de cuenta y tus tickets, y anota también lo que pagas en efectivo. Divide en:

| Tipo | Ejemplos |
|---|---|
| **Fijos** | Renta, luz, agua, gas, internet, celular, transporte, colegiaturas, deudas |
| **Variables necesarios** | Súper, gasolina, medicinas |
| **Variables de gusto** | Comer fuera, salidas, ropa, suscripciones, antojos |
| **Gastos anuales** | Seguro, tenencia, regalos de diciembre; divídelos entre 12 |

## Paso 3: aplica la regla 50/30/20

Es un punto de partida sencillo:

- **50% necesidades:** lo indispensable (vivienda, comida básica, servicios, transporte, deudas mínimas).
- **30% gustos:** lo que mejora tu vida pero podrías recortar (salidas, ropa, suscripciones).
- **20% ahorro y deudas:** fondo de emergencia, metas y pagos extra a tarjetas.

### Ejemplo con un ingreso de $18,000 al mes

| Categoría | % | Monto | En qué |
|---|---|---|---|
| Necesidades | 50% | $9,000 | Renta $5,500, súper $2,000, servicios $800, transporte $700 |
| Gustos | 30% | $5,400 | Comer fuera $1,800, salidas $1,200, ropa $800, suscripciones $400, otros $1,200 |
| Ahorro | 20% | $3,600 | Fondo de emergencia $2,000, meta de viaje $800, pago extra a tarjeta $800 |

Si tu renta sola ya es más del 50%, ajusta: por ejemplo 60/25/15. Lo importante es que **el ahorro tenga un monto fijo**.

## Paso 4: ahorra primero

El día que te pagan, **transfiere tu ahorro a otra cuenta**. Lo que sobra es lo que puedes gastar. Si esperas a fin de mes para ahorrar "lo que quede", casi nunca queda nada.

## Paso 5: arma tu fondo de emergencia

Junta entre **3 y 6 meses de gastos necesarios** en una cuenta separada y fácil de usar. Con el ejemplo de arriba, serían entre $27,000 y $54,000. Empieza con una meta pequeña: el primer mes de gastos.

## Paso 6: revisa cada semana

- **10 minutos el domingo:** ¿cuánto llevas gastado en gustos?
- **Al final del mes:** compara lo planeado con lo real y ajusta.

## Herramientas

- **Hoja de cálculo** con tus categorías.
- **Apps de finanzas personales** o la app de tu banco, que clasifica los gastos.
- **Método de sobres:** efectivo separado por categoría. Muy útil para el súper y las salidas.

## Cómo gastar menos en "gustos" sin dejar de disfrutar

- Comer fuera con promociones: 2x1, happy hour, menú del día. Lee [cómo ahorrar al comer fuera](post:comer-fuera).
- Planes baratos de fin de semana: [planes baratos para el fin de semana](post:fin-de-semana).
- Ofertas cerca de ti: Promofy te avisa de promociones en tu zona. Mira [apps de descuentos: cómo aprovecharlas](post:apps).
- Revisar tus [gastos hormiga](post:ah-hormiga).

## Preguntas frecuentes

### ¿Y si no me alcanza para ahorrar el 20%?

Empieza con el 5% o el 10%. Lo importante es el hábito. Cuando pagues una deuda o recibas un aumento, sube el porcentaje.

### ¿Conviene pagar deudas o ahorrar primero?

Ten un fondo pequeño de emergencia (un mes de gastos) y luego ataca las deudas con interés más alto, como las tarjetas de crédito. Después sigue con el fondo completo.

### ¿Qué hago con el aguinaldo?

Una buena idea es repartirlo: una parte para deudas, otra para el fondo de emergencia y una parte para disfrutar.
`,
    },
    en: {
      slug: "how-to-make-a-monthly-budget",
      title: "How to Make a Personal Monthly Budget (the 50/30/20 Method with an Example)",
      description:
        "A step-by-step guide to your monthly budget: income, fixed and variable costs, the 50/30/20 rule with a worked example, tools and how to stick to it.",
      imageAlt: "Cover: how to make a monthly budget, with Promofy's savings screen",
      body: `
A budget isn't about banning things: it's about **deciding where your money goes** before it goes on its own. With 30 minutes a month you can know what you spend, on what, and how much you can save.

## Step 1: work out your net income

It's what actually reaches your account after taxes and deductions. If you're paid twice a month, add them up. If your income varies, use the average of the last 3 months or your lowest month, to be safe.

## Step 2: write down every expense for a month

Check your bank statement and receipts, and note cash spending too. Split it into:

| Type | Examples |
|---|---|
| **Fixed** | Rent, electricity, water, gas, internet, phone, transport, school fees, debts |
| **Variable essentials** | Groceries, fuel, medicine |
| **Variable wants** | Eating out, outings, clothes, subscriptions, treats |
| **Annual costs** | Insurance, car tax, December gifts; divide them by 12 |

## Step 3: apply the 50/30/20 rule

It's a simple starting point:

- **50% needs:** the essentials (housing, basic food, utilities, transport, minimum debt payments).
- **30% wants:** what improves your life but you could cut (outings, clothes, subscriptions).
- **20% savings and debt:** emergency fund, goals and extra card payments.

### Example on an income of $18,000 a month

| Category | % | Amount | On what |
|---|---|---|---|
| Needs | 50% | $9,000 | Rent $5,500, groceries $2,000, utilities $800, transport $700 |
| Wants | 30% | $5,400 | Eating out $1,800, outings $1,200, clothes $800, subscriptions $400, other $1,200 |
| Savings | 20% | $3,600 | Emergency fund $2,000, travel goal $800, extra card payment $800 |

If rent alone is more than 50%, adjust: say 60/25/15. What matters is that **savings have a fixed amount**.

## Step 4: pay yourself first

On payday, **move your savings to a separate account**. What's left is what you can spend. If you wait until the end of the month to save "what's left", there's almost never anything.

## Step 5: build your emergency fund

Save **3 to 6 months of essential costs** in a separate, easy-to-access account. In the example above, that's $27,000 to $54,000. Start small: the first month of costs.

## Step 6: check in every week

- **10 minutes on Sunday:** how much have you spent on wants so far?
- **At month end:** compare plan with reality and adjust.

## Tools

- **A spreadsheet** with your categories.
- **Personal finance apps** or your bank's app, which categorises spending.
- **Envelope method:** cash split by category. Very handy for groceries and outings.

## How to spend less on wants and still enjoy yourself

- Eat out with deals: 2-for-1, happy hour, set menus. Read [how to save when eating out](post:comer-fuera).
- Cheap weekend plans: [cheap weekend plans](post:fin-de-semana).
- Deals near you: Promofy tells you about promotions in your area. See [discount apps: how to make the most of them](post:apps).
- Check your [small daily expenses](post:ah-hormiga).

## Frequently asked questions

### What if I can't save 20%?

Start with 5% or 10%. The habit is what counts. When you pay off a debt or get a raise, increase it.

### Pay off debt or save first?

Keep a small emergency fund (one month of costs), then tackle the highest-interest debts, such as credit cards. Then carry on building the full fund.

### What should I do with my year-end bonus?

A good idea is to split it: some for debt, some for the emergency fund and some to enjoy.
`,
    },
  },
  {
    id: "ah-hormiga",
    category: "ahorro",
    image: "gastos-hormiga-como-identificarlos",
    date,
    es: {
      slug: "gastos-hormiga-como-identificarlos",
      title: "Gastos hormiga: qué son, cuánto te cuestan al año y cómo reducirlos",
      description:
        "Qué son los gastos hormiga, ejemplos comunes en México, una tabla de cuánto suman al año y 10 formas de reducirlos sin dejar de darte gustos.",
      imageAlt: "Portada: gastos hormiga, con un cupón de café en Promofy",
      body: `
Los **gastos hormiga** son compras pequeñas y frecuentes que casi no notas: el café de la mañana, el refresco, la botana, la comisión del cajero, la app que no usas. Cada uno parece poca cosa, pero juntos pueden sumar miles de pesos al año.

## Ejemplos comunes

- Café o bebida comprada todos los días.
- Refrescos, agua embotellada y botanas.
- Cigarros.
- Comisiones por retirar en cajeros de otro banco.
- Envíos y comisiones de apps de comida.
- Suscripciones que ya no usas (streaming, música, apps, gimnasio).
- Taxis o viajes en app por trayectos cortos.
- Compras impulsivas en línea.
- Recargas pequeñas y frecuentes al celular.

## Cuánto suman al año

| Gasto | Frecuencia | Costo | Al mes | Al año |
|---|---|---|---|---|
| Café de la calle | 5 por semana | $45 | $975 | $11,700 |
| Refresco y botana | 5 por semana | $35 | $758 | $9,100 |
| Comisión de cajero | 3 al mes | $30 | $90 | $1,080 |
| Envío de comida a domicilio | 4 al mes | $45 de envío y servicio | $180 | $2,160 |
| Suscripción sin usar | 1 | $150 | $150 | $1,800 |
| Viaje corto en app | 4 al mes | $70 | $280 | $3,360 |
| **Total** | | | **$2,433** | **$29,200** |

No se trata de eliminar todo, sino de **elegir conscientemente** cuáles valen la pena.

## Cómo identificar los tuyos

1. **Anota todo durante 2 semanas**, incluso lo de $10. Una nota en el celular funciona.
2. **Revisa tu estado de cuenta** y busca cargos pequeños repetidos.
3. **Revisa las suscripciones** en la tienda de apps de tu celular y en tu tarjeta.
4. **Suma por categoría** y multiplica por 26 para calcular el año.

## 10 formas de reducirlos

1. **Cancela las suscripciones que no usaste el último mes.**
2. **Usa los cajeros de tu banco** o retira en tiendas que lo permiten sin comisión.
3. **Lleva termo y botella de agua.**
4. **Prepara café en casa** algunos días y deja el de la cafetería para darte un gusto.
5. **Cuando sí compres, aprovecha promociones:** 2x1 en café por la tarde, combos o puntos de lealtad. Promofy te avisa de ofertas cerca de ti.
6. **Recoge tu pedido en el local** en lugar de pedir envío: te ahorras envío y comisión.
7. **Camina o usa bici** para trayectos cortos.
8. **Regla de las 24 horas** para compras en línea: si mañana lo sigues queriendo, cómpralo.
9. **Pon un límite semanal** para gustos y pásalo a una tarjeta o a efectivo aparte.
10. **Ponle nombre al ahorro:** "Lo que no gaste en refrescos va al viaje de verano".

## Ejemplo: recortar sin sufrir

Ana compraba un café de $45 todos los días hábiles. Ahora:

- Prepara café en casa lunes, miércoles y viernes.
- Martes y jueves compra en su cafetería favorita con la promoción 2x1 de la tarde y comparte con una compañera.
- Junta sellos y cada 8 visitas recibe un café gratis.

Pasó de gastar unos $975 al mes a unos $300. **Ahorra cerca de $8,000 al año** y sigue tomando café de cafetería.

## Preguntas frecuentes

### ¿Todos los gastos pequeños son malos?

No. Un gusto que disfrutas y que cabe en tu presupuesto está bien. El problema es lo que compras por costumbre sin darte cuenta.

### ¿Cuál es el gasto hormiga más común?

Las bebidas y botanas del día a día, seguidas de las suscripciones olvidadas.

### ¿Qué hago con el dinero que ahorro?

Ponlo a trabajar: fondo de emergencia, pagar una deuda o una meta concreta. Lee [cómo hacer un presupuesto mensual](post:ah-presupuesto).
`,
    },
    en: {
      slug: "small-daily-expenses-how-to-spot-them",
      title: "Small Daily Expenses: What They Are, What They Cost a Year and How to Cut Them",
      description:
        "What 'ant expenses' are, common examples, a table of how much they add up to in a year and 10 ways to cut them without giving up every treat.",
      imageAlt: "Cover: small daily expenses, with a coffee coupon in Promofy",
      body: `
In Mexico they're called **gastos hormiga**, "ant expenses": small, frequent purchases you barely notice. The morning coffee, the soda, the snack, the ATM fee, the app you don't use. Each one seems like nothing, but together they can add up to thousands a year.

## Common examples

- A coffee or drink bought every day.
- Sodas, bottled water and snacks.
- Cigarettes.
- Fees for using another bank's ATM.
- Delivery and service fees on food apps.
- Subscriptions you no longer use (streaming, music, apps, gym).
- Ride-hailing for short trips.
- Impulse online purchases.
- Small, frequent phone top-ups.

## What they add up to in a year

| Expense | Frequency | Cost | Per month | Per year |
|---|---|---|---|---|
| Coffee out | 5 a week | $45 | $975 | $11,700 |
| Soda and snack | 5 a week | $35 | $758 | $9,100 |
| ATM fee | 3 a month | $30 | $90 | $1,080 |
| Food delivery | 4 a month | $45 in fees | $180 | $2,160 |
| Unused subscription | 1 | $150 | $150 | $1,800 |
| Short ride in an app | 4 a month | $70 | $280 | $3,360 |
| **Total** | | | **$2,433** | **$29,200** |

It isn't about cutting everything, but about **choosing consciously** which ones are worth it.

## How to spot yours

1. **Write everything down for 2 weeks**, even $10 purchases. A note on your phone works.
2. **Check your bank statement** for small repeated charges.
3. **Review subscriptions** in your phone's app store and on your card.
4. **Total by category** and multiply by 26 to estimate the year.

## 10 ways to cut them

1. **Cancel subscriptions you didn't use last month.**
2. **Use your own bank's ATMs** or stores that let you withdraw without fees.
3. **Carry a flask and a water bottle.**
4. **Make coffee at home** some days and keep the coffee shop as a treat.
5. **When you do buy, use deals:** afternoon 2-for-1 coffee, bundles or loyalty points. Promofy tells you about deals near you.
6. **Pick up your order** instead of paying for delivery: you save the delivery and service fees.
7. **Walk or cycle** short trips.
8. **The 24-hour rule** for online shopping: if you still want it tomorrow, buy it.
9. **Set a weekly limit** for treats and keep it on a separate card or in cash.
10. **Give your saving a name:** "What I don't spend on sodas goes to the summer trip".

## Example: cutting back without suffering

Ana bought a $45 coffee every workday. Now:

- She makes coffee at home on Monday, Wednesday and Friday.
- On Tuesday and Thursday she buys at her favourite coffee shop with the afternoon 2-for-1 and shares with a coworker.
- She collects stamps and every 8 visits gets a free coffee.

She went from about $975 a month to about $300. **She saves around $8,000 a year** and still drinks coffee-shop coffee.

## Frequently asked questions

### Are all small expenses bad?

No. A treat you enjoy that fits your budget is fine. The problem is what you buy out of habit without noticing.

### What's the most common ant expense?

Everyday drinks and snacks, followed by forgotten subscriptions.

### What should I do with the money I save?

Put it to work: emergency fund, paying off a debt or a specific goal. Read [how to make a monthly budget](post:ah-presupuesto).
`,
    },
  },
  {
    id: "ah-enero",
    category: "ahorro",
    image: "como-sobrevivir-la-cuesta-de-enero",
    date,
    es: {
      slug: "como-sobrevivir-la-cuesta-de-enero",
      title: "Cómo sobrevivir la cuesta de enero: plan de 4 semanas para llegar a la quincena",
      description:
        "Plan práctico para la cuesta de enero: haz cuentas, prioriza pagos, recorta sin sufrir, salidas baratas y cómo usar ofertas cercanas para darte gustos gastando menos.",
      imageAlt: "Portada: cómo sobrevivir la cuesta de enero, con la cartera de cupones de Promofy",
      body: `
Después de diciembre, enero se siente eterno: el aguinaldo se fue en regalos y fiestas, llegan los estados de cuenta y hay pagos de inicio de año. A eso se le llama **la cuesta de enero**. Con un plan sencillo de 4 semanas puedes pasarla sin endeudarte más.

## Semana 1: haz cuentas

1. **Suma lo que tienes:** dinero en cuenta, efectivo y lo que vas a cobrar en enero.
2. **Lista lo que debes pagar en enero:** renta, servicios, tarjetas, colegiaturas, inscripciones, predial, seguros.
3. **Calcula la diferencia.** Si no alcanza, ya sabes cuánto tienes que recortar o conseguir.

## Semana 2: prioriza los pagos

| Prioridad | Qué pagar | Por qué |
|---|---|---|
| 1 | Vivienda, luz, agua, gas | Lo indispensable |
| 2 | Comida y transporte | Para trabajar y vivir |
| 3 | Pago mínimo de todas las tarjetas | Evitas cargos y daño a tu historial |
| 4 | Más que el mínimo a la tarjeta con mayor interés | Es la deuda más cara |
| 5 | Todo lo demás | Puede esperar o negociarse |

Si no puedes pagar algo, **llama antes de la fecha límite** para pedir un plazo. Muchas veces se puede.

### Busca descuentos por pronto pago

Algunos pagos anuales, como el predial en varias ciudades, tienen descuento si se pagan a principio de año. Revisa en tu municipio. Si te alcanza, es un ahorro real.

## Semana 3: recorta sin sufrir

- **Despensa con lista y menú semanal.** Ve [cómo ahorrar en el súper](post:ah-super).
- **Pausa suscripciones** que no uses en enero.
- **Lleva comida al trabajo** 3 o 4 días a la semana.
- **Revisa tus [gastos hormiga](post:ah-hormiga).**
- **Vende lo que no uses:** ropa, aparatos, regalos repetidos.

## Semana 4: date gustos baratos

Ahorrar no es encerrarte. En enero muchos negocios lanzan promociones para atraer clientes, y es buen momento para aprovecharlas:

- **Combos de precio fijo** y menús del día.
- **2x1 en horas flojas** en cafeterías y bares.
- **Promociones de Día de Reyes** (6 de enero).
- **Planes gratis:** parques, museos con entrada libre ciertos días, ferias y eventos públicos. Lee [planes baratos para el fin de semana](post:fin-de-semana).

Con Promofy recibes avisos de ofertas cercanas según tu ciudad e intereses, guardas el cupón y lo canjeas en caja. Así sales gastando menos.

## Ejemplo: un enero con $14,000

| Concepto | Monto |
|---|---|
| Renta | $5,500 |
| Servicios | $900 |
| Súper (con lista) | $2,800 |
| Transporte | $900 |
| Mínimos de tarjetas | $1,400 |
| Pago extra a la tarjeta más cara | $1,000 |
| Salidas y gustos con promociones | $1,000 |
| Ahorro de emergencia | $500 |
| **Total** | **$14,000** |

## Lo que debes evitar

- **Pedir préstamos rápidos** con intereses altos para pagar otras deudas.
- **Sacar efectivo de la tarjeta de crédito:** cobra comisión e intereses desde el primer día.
- **Pagar sólo el mínimo** durante muchos meses.
- **Comprar a meses** cosas que no necesitas.

## Prepárate para el próximo enero

- Abre una cuenta para "enero" y aparta algo cada mes.
- En diciembre, separa parte del aguinaldo antes de gastarlo.
- Haz tu [presupuesto mensual](post:ah-presupuesto) desde ahora.

## Preguntas frecuentes

### ¿Cuándo termina la cuesta de enero?

Para muchos, con la primera quincena de febrero, cuando los ingresos vuelven a la normalidad y ya pasaron los pagos de inicio de año.

### ¿Es buena idea usar la tarjeta de crédito en enero?

Para emergencias, sí, pero intenta pagar el total en la fecha de corte. Si sólo pagas el mínimo, la deuda crece.

### ¿Qué hago si ya me atrasé en un pago?

Llama a la empresa o al banco, explica tu situación y pide un plan de pago. Es mejor negociar que dejar pasar el tiempo.
`,
    },
    en: {
      slug: "how-to-survive-the-january-slump",
      title: "How to Survive the January Slump: A 4-Week Plan to Reach Payday",
      description:
        "A practical plan for January: do the maths, prioritise payments, cut back without suffering, cheap outings and how to use nearby deals to treat yourself for less.",
      imageAlt: "Cover: how to survive the January slump, with Promofy's coupon wallet",
      body: `
After December, January feels endless: the year-end bonus went on gifts and parties, statements arrive and there are start-of-year payments. In Mexico this is called **la cuesta de enero**, the January uphill. With a simple 4-week plan you can get through it without more debt.

## Week 1: do the maths

1. **Add up what you have:** money in the bank, cash and what you'll be paid in January.
2. **List what you must pay in January:** rent, utilities, cards, school fees, registrations, property tax, insurance.
3. **Work out the gap.** If it doesn't add up, you know how much to cut or find.

## Week 2: prioritise payments

| Priority | What to pay | Why |
|---|---|---|
| 1 | Housing, electricity, water, gas | The essentials |
| 2 | Food and transport | To live and work |
| 3 | Minimum payment on every card | Avoid fees and damage to your credit history |
| 4 | More than the minimum on the highest-interest card | It's the most expensive debt |
| 5 | Everything else | Can wait or be negotiated |

If you can't pay something, **call before the due date** to ask for more time. It's often possible.

### Look for early-payment discounts

Some annual payments, such as property tax in several Mexican cities, are discounted if paid early in the year. Check with your local council. If you can afford it, it's a real saving.

## Week 3: cut back without suffering

- **Groceries with a list and weekly menu.** See [how to save on groceries](post:ah-super).
- **Pause subscriptions** you won't use in January.
- **Take lunch to work** 3 or 4 days a week.
- **Review your [small daily expenses](post:ah-hormiga).**
- **Sell what you don't use:** clothes, gadgets, duplicate gifts.

## Week 4: cheap treats

Saving doesn't mean staying in. In January many businesses launch deals to attract customers, so it's a good time to use them:

- **Fixed-price bundles** and set menus.
- **2-for-1 in slow hours** at coffee shops and bars.
- **Three Kings Day deals** (6 January).
- **Free plans:** parks, museums with free entry on certain days, fairs and public events. Read [cheap weekend plans](post:fin-de-semana).

With Promofy you get alerts for nearby deals based on your city and interests, save the coupon and redeem it at the till. So you go out and spend less.

## Example: a January on $14,000

| Item | Amount |
|---|---|
| Rent | $5,500 |
| Utilities | $900 |
| Groceries (with a list) | $2,800 |
| Transport | $900 |
| Card minimums | $1,400 |
| Extra payment on the priciest card | $1,000 |
| Outings and treats with deals | $1,000 |
| Emergency savings | $500 |
| **Total** | **$14,000** |

## What to avoid

- **Quick loans** with high interest to pay other debts.
- **Cash withdrawals on a credit card:** fees and interest from day one.
- **Paying only the minimum** for months.
- **Buying in instalments** things you don't need.

## Get ready for next January

- Open a "January" account and put something aside each month.
- In December, set aside part of your bonus before spending it.
- Make your [monthly budget](post:ah-presupuesto) now.

## Frequently asked questions

### When does the January slump end?

For many, with the first payday in February, when income is back to normal and start-of-year payments are done.

### Is it a good idea to use a credit card in January?

For emergencies, yes, but try to pay the full balance by the due date. If you only pay the minimum, the debt grows.

### What if I've already missed a payment?

Call the company or bank, explain your situation and ask for a payment plan. Negotiating is better than letting time pass.
`,
    },
  },
  {
    id: "ah-cdmx",
    category: "ahorro",
    image: "planes-baratos-en-cdmx",
    date,
    es: {
      slug: "planes-baratos-en-cdmx",
      title: "Planes baratos en CDMX: 25 ideas gratis o por menos de $200",
      description:
        "Ideas de planes baratos y gratis en la Ciudad de México: parques, museos, mercados, recorridos a pie, comida rica y barata, y cómo encontrar promociones cerca de ti.",
      imageAlt: "Portada: planes baratos en CDMX, con el mapa de ofertas de Promofy",
      body: `
La Ciudad de México tiene una de las ofertas culturales y gastronómicas más grandes del mundo, y mucho de lo mejor es **gratis o muy barato**. Aquí tienes 25 ideas para salir sin gastar de más, solo, en pareja, con amigos o en familia.

> Horarios, precios y días gratis cambian. Revisa siempre la información oficial del lugar antes de ir.

## Parques y aire libre (gratis)

1. **Bosque de Chapultepec:** caminar, lagos, áreas verdes y el Castillo en la cima.
2. **Parque México y Parque España** en la Condesa: ideal para caminar con perro y tomar un café cerca.
3. **Viveros de Coyoacán:** para correr o caminar entre árboles.
4. **Paseo dominical en bici** por Reforma y otras avenidas cerradas a autos los domingos por la mañana.
5. **Bosque de Tlalpan** y senderos del sur de la ciudad.
6. **Jardín Centenario y la Plaza Hidalgo** en Coyoacán, con ambiente de fin de semana.

## Museos y cultura

7. **Muchos museos tienen entrada gratuita los domingos** para nacionales y residentes, incluidos varios del INAH. Revisa cuáles antes de ir.
8. **Murales del Palacio Nacional, la Secretaría de Educación Pública y el Antiguo Colegio de San Ildefonso** (revisa horarios y acceso).
9. **Museo Soumaya** en Plaza Carso, con entrada libre.
10. **Galerías de arte** en la Roma, la Juárez y San Miguel Chapultepec, muchas gratuitas.
11. **Exposiciones en las rejas de Chapultepec** sobre Reforma: fotografía al aire libre, gratis.
12. **Cine y eventos gratuitos** en centros culturales y bibliotecas públicas.

## Recorridos a pie

13. **Centro Histórico:** Zócalo, Catedral, Templo Mayor por fuera, la calle Madero y el Palacio de Bellas Artes por fuera.
14. **Coyoacán:** calles empedradas, casas antiguas y mercado.
15. **San Ángel:** el sábado hay bazar de arte en la Plaza San Jacinto.
16. **Roma y Condesa:** arquitectura art déco, cafés y librerías.
17. **Xochimilco en grupo:** la trajinera se paga por hora; dividida entre varios sale barata.

## Comer rico y barato

18. **Mercados:** Mercado de Coyoacán (tostadas), Mercado de Medellín, Mercado de San Juan para ver ingredientes.
19. **Comida corrida:** sopa, plato fuerte y agua por un precio cerrado en fondas de oficina.
20. **Tacos de canasta, de guisado y de suadero:** comer bien por poco dinero.
21. **Promociones 2x1 y happy hour** en cafés y bares en horas flojas. Con Promofy te llegan avisos de ofertas cerca de donde estás.
22. **Pan dulce con café de olla** en una panadería de barrio.

## Planes de noche

23. **Noches de museos** y eventos especiales con entrada libre en algunas fechas.
24. **Música en vivo gratis** en plazas públicas y centros culturales.
25. **Garibaldi** para escuchar mariachi (cuida tus cosas y ve en grupo).

## Presupuesto de un domingo completo por persona

| Actividad | Costo aproximado |
|---|---|
| Paseo en bici o caminata en Chapultepec | $0 |
| Museo con entrada libre en domingo | $0 |
| Comida en mercado | $120 |
| Café con promoción 2x1 (compartido) | $35 |
| Transporte público (ida y vuelta) | $20 a $40 |
| **Total** | **unos $175 a $195** |

## Tips para gastar menos

- **Usa transporte público:** Metro, Metrobús o bici compartida.
- **Lleva agua y botana** para días largos.
- **Ve en domingo** a los museos que tienen entrada libre ese día.
- **Busca promociones cercanas** antes de elegir dónde comer o tomar algo. Lee [cómo encontrar ofertas cerca de mí](post:cerca).
- **Revisa la cartelera cultural** del gobierno de la ciudad y de los centros culturales.

Si buscas ideas para otra ciudad, lee [planes baratos para el fin de semana](post:fin-de-semana) o [tu fin de semana en Mérida por la mitad](post:merida-finde-mitad).

## Preguntas frecuentes

### ¿Qué museos son gratis en CDMX?

Varios museos son gratuitos todos los días y muchos otros, incluidos varios del INAH, tienen entrada libre los domingos para nacionales y residentes. Consulta el sitio oficial de cada museo antes de ir.

### ¿Cuál es el plan más barato para un domingo?

Chapultepec: paseo, museo con entrada libre y comida en un mercado cercano, por menos de $200.

### ¿Es seguro recorrer la ciudad a pie?

Las zonas mencionadas suelen ser concurridas de día. Como en cualquier gran ciudad, cuida tus pertenencias, evita calles solitarias de noche y usa transporte confiable.
`,
    },
    en: {
      slug: "cheap-things-to-do-in-mexico-city",
      title: "Cheap Things to Do in Mexico City: 25 Free or Under-$200 Ideas",
      description:
        "Cheap and free ideas for Mexico City: parks, museums, markets, walking tours, great cheap food and how to find deals near you.",
      imageAlt: "Cover: cheap things to do in Mexico City, with the Promofy deals map",
      body: `
Mexico City has one of the biggest cultural and food scenes in the world, and much of the best is **free or very cheap**. Here are 25 ideas for going out without overspending: alone, as a couple, with friends or with family. Prices are in Mexican pesos.

> Opening hours, prices and free days change. Always check the venue's official information before you go.

## Parks and outdoors (free)

1. **Chapultepec Forest:** walks, lakes, green spaces and the Castle on the hill.
2. **Parque México and Parque España** in Condesa: perfect for a dog walk and a coffee nearby.
3. **Viveros de Coyoacán:** for running or walking among trees.
4. **Sunday bike ride** along Reforma and other avenues closed to cars on Sunday mornings.
5. **Bosque de Tlalpan** and trails in the south of the city.
6. **Jardín Centenario and Plaza Hidalgo** in Coyoacán, lively at weekends.

## Museums and culture

7. **Many museums are free on Sundays** for Mexican nationals and residents, including several INAH museums. Check which ones before going.
8. **Murals at the National Palace, the Ministry of Public Education and the Antiguo Colegio de San Ildefonso** (check hours and access).
9. **Museo Soumaya** at Plaza Carso, with free entry.
10. **Art galleries** in Roma, Juárez and San Miguel Chapultepec, many free.
11. **Exhibitions on the Chapultepec railings** along Reforma: open-air photography, free.
12. **Free cinema and events** at cultural centres and public libraries.

## Walking tours

13. **Historic Centre:** the Zócalo, the Cathedral, the Templo Mayor from outside, Madero street and the Palacio de Bellas Artes from outside.
14. **Coyoacán:** cobbled streets, old houses and the market.
15. **San Ángel:** on Saturdays there's an art bazaar in Plaza San Jacinto.
16. **Roma and Condesa:** art deco architecture, cafés and bookshops.
17. **Xochimilco in a group:** boats are paid by the hour; split between several people it's cheap.

## Eat well for little

18. **Markets:** Coyoacán market (tostadas), Medellín market, San Juan market to see ingredients.
19. **Comida corrida:** soup, main and drink for a set price at office-area diners.
20. **Tacos de canasta, guisado and suadero:** eat well for very little.
21. **2-for-1 deals and happy hours** at cafés and bars in slow hours. With Promofy you get alerts for deals near where you are.
22. **Sweet bread with café de olla** at a neighbourhood bakery.

## Evening plans

23. **Museum nights** and special events with free entry on some dates.
24. **Free live music** in public squares and cultural centres.
25. **Garibaldi** to hear mariachi (watch your belongings and go in a group).

## A full Sunday on a budget, per person

| Activity | Approx. cost |
|---|---|
| Bike ride or walk in Chapultepec | $0 |
| Museum with free Sunday entry | $0 |
| Lunch at a market | $120 |
| 2-for-1 coffee (shared) | $35 |
| Public transport (round trip) | $20 to $40 |
| **Total** | **about $175 to $195** |

## Tips to spend less

- **Use public transport:** Metro, Metrobús or shared bikes.
- **Bring water and snacks** on long days.
- **Go on Sunday** to museums with free entry that day.
- **Look for nearby deals** before choosing where to eat or drink. Read [how to find deals near me](post:cerca).
- **Check the cultural listings** of the city government and cultural centres.

For other cities, read [cheap weekend plans](post:fin-de-semana) or [your Mérida weekend for half the price](post:merida-finde-mitad).

## Frequently asked questions

### Which museums are free in Mexico City?

Several museums are free every day, and many others, including several INAH museums, are free on Sundays for nationals and residents. Check each museum's official site before going.

### What's the cheapest Sunday plan?

Chapultepec: a walk, a museum with free entry and lunch at a nearby market, for under $200.

### Is it safe to explore on foot?

The areas mentioned are usually busy by day. As in any big city, watch your belongings, avoid empty streets at night and use reliable transport.
`,
    },
  },
  {
    id: "ah-ofertas-sin-gastar",
    category: "ahorro",
    image: "como-aprovechar-ofertas-sin-gastar-de-mas",
    date,
    es: {
      slug: "como-aprovechar-ofertas-sin-gastar-de-mas",
      title: "Cómo aprovechar ofertas sin gastar de más: 12 reglas para comprar inteligente",
      description:
        "Cómo saber si una oferta realmente conviene: precio real, comparar, 2x1 y meses sin intereses, trampas comunes, Profeco y cómo usar cupones y apps de descuentos a tu favor.",
      imageAlt: "Portada: cómo aprovechar ofertas sin gastar de más, con cupones guardados en Promofy",
      body: `
Las ofertas pueden ayudarte a ahorrar mucho… o hacerte gastar en cosas que no necesitabas. La diferencia está en **comprar con intención**. Estas 12 reglas te ayudan a quedarte sólo con las ofertas que de verdad te convienen.

## La pregunta clave

Antes de cualquier oferta, pregúntate: **¿lo iba a comprar de todos modos?**

- Si la respuesta es **sí**, la oferta es un ahorro.
- Si es **no**, la oferta es un gasto nuevo, por más barato que parezca.

## 12 reglas para comprar inteligente

### 1. Haz una lista de lo que necesitas antes de las temporadas de ofertas

Buen Fin, Hot Sale, rebajas de enero. Si no estaba en tu lista, piénsalo dos veces.

### 2. Conoce el precio normal

Guarda capturas o anota el precio unas semanas antes. Así sabes si el descuento es real.

### 3. Compara en al menos 3 lugares

El mismo producto puede tener precios muy distintos entre tiendas, en línea y en tiendas físicas.

### 4. Calcula el precio por unidad

En el súper, el paquete grande no siempre es más barato por kilo o litro.

### 5. Entiende el 2x1 y el 3x2

| Promoción | Descuento real por pieza | Conviene si… |
|---|---|---|
| 2x1 | 50% | Usas las dos piezas o las compartes |
| 3x2 | 33% | Usas las tres antes de que caduquen |
| Segunda al 50% | 25% | Necesitas dos |

Lee la explicación completa en [qué significa 2x1](post:dos-por-uno).

### 6. Cuidado con los meses sin intereses

Son útiles para compras grandes que ya ibas a hacer. Pero:

- Suma todas las mensualidades que ya tienes antes de agregar otra.
- Si te atrasas o no cubres el pago, pueden aplicarse intereses.
- Que sea "sin intereses" no lo hace más barato: el precio es el mismo.

### 7. Revisa las condiciones

Vigencia, existencias, si aplica en tienda o sólo en línea, si se acumula con otras promociones.

### 8. Pon un límite de gasto

Para temporadas de ofertas, decide cuánto puedes gastar como máximo y respétalo.

### 9. Usa la regla de las 24 horas

Si no es una necesidad, espera un día. Si mañana lo sigues queriendo, cómpralo.

### 10. Aprovecha cupones y apps de descuentos

Los cupones de negocios cercanos son de los ahorros más fáciles en lo que ya gastas: comer, café, salidas. Con Promofy eliges tu ciudad e intereses, guardas el cupón y lo canjeas en caja con un QR. Mira cómo sacarles provecho en [apps de descuentos](post:apps).

### 11. Junta puntos y sellos donde ya compras

Si vas siempre a la misma cafetería o taquería, una tarjeta de lealtad te da productos gratis sin gastar más.

### 12. Conoce tus derechos

En México, la **Profeco** vigila que los negocios respeten los precios anunciados y las condiciones de las promociones. Si un negocio no respeta una oferta publicada, puedes presentar una queja.

## Trampas comunes

- **Precio inflado antes del descuento:** "antes $1,999, ahora $1,499", cuando la semana pasada costaba $1,499.
- **Urgencia falsa:** "sólo quedan 2" o contadores que se reinician.
- **Envío caro** que se come el descuento.
- **Compra mínima** para obtener el descuento que te hace comprar de más.
- **Tamaños engañosos:** el empaque cambia y trae menos producto.

## Ejemplo: la misma salida, dos formas

| | Sin plan | Con ofertas |
|---|---|---|
| Café por la tarde (2 personas) | $110 | $55 (2x1 de 4 a 7) |
| Cena | $640 | $480 (combo de precio fijo) |
| Postre | $120 | $0 (cupón de cumpleaños) |
| Transporte | $180 (app) | $40 (Metro) |
| **Total** | **$1,050** | **$575** |

Misma salida, casi la mitad del gasto.

## Preguntas frecuentes

### ¿Cómo sé si un descuento es real?

Compara con el precio que tenía semanas antes y en otras tiendas. Hay extensiones y apps que muestran el historial de precios en tiendas en línea.

### ¿Conviene comprar en el Buen Fin?

Sí, si es algo que ya planeabas comprar y comparaste precios antes. No compres sólo porque hay descuento.

### ¿Qué hago si un negocio no respeta una promoción?

Pide hablar con el encargado y muestra la publicidad. Si no se resuelve, puedes acudir a Profeco.
`,
    },
    en: {
      slug: "how-to-use-deals-without-overspending",
      title: "How to Use Deals Without Overspending: 12 Rules for Smart Shopping",
      description:
        "How to tell if a deal is really worth it: real price, comparing, 2-for-1 and interest-free instalments, common traps, consumer rights and using coupons and discount apps to your advantage.",
      imageAlt: "Cover: how to use deals without overspending, with saved coupons in Promofy",
      body: `
Deals can save you a lot… or make you spend on things you didn't need. The difference is **buying with intent**. These 12 rules help you keep only the deals that really suit you.

## The key question

Before any deal, ask yourself: **was I going to buy it anyway?**

- If the answer is **yes**, the deal is a saving.
- If it's **no**, the deal is a new expense, however cheap it looks.

## 12 rules for smart shopping

### 1. Make a list of what you need before sale seasons

El Buen Fin, Hot Sale, January sales. If it wasn't on your list, think twice.

### 2. Know the normal price

Take screenshots or note the price a few weeks before. Then you know if the discount is real.

### 3. Compare in at least 3 places

The same product can vary a lot between shops, online and in-store.

### 4. Work out the unit price

At the supermarket, the big pack isn't always cheaper per kilo or litre.

### 5. Understand 2-for-1 and 3-for-2

| Deal | Real discount per item | Worth it if… |
|---|---|---|
| 2-for-1 | 50% | You use both or share them |
| 3-for-2 | 33% | You use all three before they expire |
| Second half price | 25% | You need two |

Read the full explanation in [what 2-for-1 means](post:dos-por-uno).

### 6. Careful with interest-free instalments

They're useful for big purchases you were going to make anyway. But:

- Add up all the instalments you already have before adding another.
- If you fall behind or miss a payment, interest may apply.
- "Interest-free" doesn't make it cheaper: the price is the same.

### 7. Read the conditions

Dates, stock, in-store or online only, whether it combines with other deals.

### 8. Set a spending limit

For sale seasons, decide the maximum you can spend and stick to it.

### 9. Use the 24-hour rule

If it isn't a need, wait a day. If you still want it tomorrow, buy it.

### 10. Use coupons and discount apps

Coupons from nearby businesses are among the easiest savings on what you already spend: food, coffee, outings. With Promofy you pick your city and interests, save the coupon and redeem it at the till with a QR code. See how to get the most from them in [discount apps](post:apps).

### 11. Collect points and stamps where you already shop

If you always go to the same coffee shop or taco place, a loyalty card gets you free products without spending more.

### 12. Know your rights

In Mexico, **Profeco** makes sure businesses honour advertised prices and deal conditions. If a business doesn't honour a published offer, you can file a complaint. Other countries have similar consumer agencies.

## Common traps

- **Inflated "before" price:** "was $1,999, now $1,499", when it cost $1,499 last week.
- **Fake urgency:** "only 2 left" or countdowns that reset.
- **Expensive shipping** that eats the discount.
- **Minimum spend** for the discount that makes you buy more.
- **Shrinking packs:** the packaging changes and holds less.

## Example: the same night out, two ways

| | No plan | With deals |
|---|---|---|
| Afternoon coffee (2 people) | $110 | $55 (2-for-1, 4 to 7) |
| Dinner | $640 | $480 (fixed-price bundle) |
| Dessert | $120 | $0 (birthday coupon) |
| Transport | $180 (ride app) | $40 (Metro) |
| **Total** | **$1,050** | **$575** |

Same night out, almost half the cost.

## Frequently asked questions

### How do I know if a discount is real?

Compare with the price weeks earlier and in other shops. Some browser extensions and apps show price history for online stores.

### Is it worth buying during El Buen Fin?

Yes, if it's something you already planned to buy and compared prices beforehand. Don't buy just because there's a discount.

### What if a business doesn't honour a deal?

Ask to speak to the manager and show the advert. If it isn't resolved, you can go to the consumer protection agency.
`,
    },
  },
];
