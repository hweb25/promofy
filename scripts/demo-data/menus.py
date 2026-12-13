#!/usr/bin/env python3
"""Writes supabase/seed_demo_menus.sql: a menu (or price list) for every
demo place, so the business profile in the app has something to show.

It works on whichever demo seeds were run: it reads the demo businesses that
exist and picks a menu by category and by the words in the name (sushi,
pizza, tacos…). Prices are written in euros and turned into pesos for the
places in Mexico. Only the demo owners' places are touched.
"""
from pathlib import Path

DEMO_OWNERS = [f"d3110000-0000-4000-8000-00000000000{i}" for i in range(1, 6)]
MXN_PER_EUR = 18  # rounded to the nearest 5 pesos

# kind -> [(section, name, description, price in euros)]
MENUS = {
    "sushi": [
        ("Entrantes", "Edamame", "Con sal en escamas.", 4.5),
        ("Entrantes", "Gyozas de pollo", "Cinco piezas a la plancha, salsa ponzu.", 7.0),
        ("Rollos", "California roll", "Cangrejo, aguacate y pepino. 8 piezas.", 9.5),
        ("Rollos", "Spicy tuna roll", "Atún, mayonesa picante y cebollino. 8 piezas.", 11.0),
        ("Rollos", "Dragon roll", "Langostino tempura, aguacate y anguila.", 13.5),
        ("Nigiri y sashimi", "Nigiri de salmón (2 pzas)", "", 5.0),
        ("Nigiri y sashimi", "Sashimi mixto", "Salmón, atún y pez blanco. 12 cortes.", 16.0),
        ("Bebidas", "Té verde", "", 2.5),
        ("Bebidas", "Ramune", "Refresco japonés.", 3.5),
    ],
    "pizza": [
        ("Entrantes", "Burrata", "Con tomate cherry y albahaca.", 9.0),
        ("Entrantes", "Focaccia de romero", "", 4.5),
        ("Pizzas", "Margherita", "Tomate San Marzano, mozzarella fior di latte y albahaca.", 9.5),
        ("Pizzas", "Diavola", "Salami picante y mozzarella.", 11.5),
        ("Pizzas", "Cuatro quesos", "Mozzarella, gorgonzola, parmesano y fontina.", 12.0),
        ("Pizzas", "Prosciutto e rucola", "Jamón curado, rúcula y parmesano.", 13.0),
        ("Pastas", "Cacio e pepe", "Pecorino y pimienta negra.", 11.0),
        ("Postres", "Tiramisú", "Hecho en casa.", 5.5),
        ("Bebidas", "Refresco", "", 2.5),
    ],
    "tacos": [
        ("Tacos", "Al pastor (3 pzas)", "Con piña, cebolla y cilantro.", 6.0),
        ("Tacos", "Suadero (3 pzas)", "", 6.0),
        ("Tacos", "Campechano (3 pzas)", "Suadero y longaniza.", 6.5),
        ("Tacos", "Gringa", "Tortilla de harina, pastor y queso fundido.", 5.5),
        ("Para compartir", "Guacamole con totopos", "", 6.5),
        ("Para compartir", "Queso fundido con chorizo", "", 7.0),
        ("Bebidas", "Agua fresca de horchata", "", 2.5),
        ("Bebidas", "Agua de jamaica", "", 2.5),
    ],
    "arroz": [
        ("Para empezar", "Esgarraet", "Pimiento asado, bacalao y ajo.", 8.5),
        ("Para empezar", "Clóchinas al vapor", "De temporada.", 9.5),
        ("Arroces (mín. 2 personas, precio por persona)", "Paella valenciana", "Pollo, conejo, garrofó y judía verde.", 16.0),
        ("Arroces (mín. 2 personas, precio por persona)", "Arroz del senyoret", "Marisco pelado.", 18.0),
        ("Arroces (mín. 2 personas, precio por persona)", "Arroz negro", "Sepia y su tinta, con alioli.", 17.0),
        ("Arroces (mín. 2 personas, precio por persona)", "Fideuà", "Con alioli.", 16.0),
        ("Postres", "Flan de la casa", "", 5.0),
        ("Bebidas", "Agua de Valencia (jarra)", "", 18.0),
    ],
    "grill": [
        ("Entrantes", "Provoleta", "Con orégano y aceite de oliva.", 8.0),
        ("Entrantes", "Chorizo criollo", "", 6.5),
        ("De la brasa", "Entraña (300 g)", "Con chimichurri.", 19.0),
        ("De la brasa", "Chuletón (1 kg)", "Para compartir.", 48.0),
        ("De la brasa", "Costillas a baja temperatura", "Glaseadas con salsa barbacoa.", 16.0),
        ("Guarniciones", "Patatas fritas", "", 3.5),
        ("Guarniciones", "Verduras a la brasa", "", 5.0),
        ("Postres", "Tarta de queso", "", 6.0),
    ],
    "burger": [
        ("Hamburguesas", "Clásica", "Ternera, cheddar, lechuga, tomate y salsa de la casa.", 9.5),
        ("Hamburguesas", "Smash doble", "Doble carne, doble queso, cebolla y pepinillos.", 11.5),
        ("Hamburguesas", "Veggie", "Hamburguesa de garbanzos y remolacha.", 10.0),
        ("Para acompañar", "Patatas fritas", "", 3.5),
        ("Para acompañar", "Aros de cebolla", "", 4.0),
        ("Bebidas", "Refresco", "", 2.5),
        ("Bebidas", "Batido de vainilla", "", 4.5),
    ],
    "asian": [
        ("Entrantes", "Dumplings de cerdo (6 pzas)", "Al vapor.", 7.5),
        ("Entrantes", "Pan bao de panceta", "", 5.5),
        ("Principales", "Ramen tonkotsu", "Caldo de cerdo, chashu, huevo marinado y nori.", 13.5),
        ("Principales", "Pad thai de langostinos", "", 13.0),
        ("Principales", "Bibimbap", "Arroz, verduras, ternera y huevo.", 12.5),
        ("Postres", "Mochi (2 pzas)", "", 4.5),
        ("Bebidas", "Té frío de jazmín", "", 3.0),
    ],
    "seafood": [
        ("Para empezar", "Ceviche de pescado", "Lima, cebolla morada y cilantro.", 11.0),
        ("Para empezar", "Tostada de atún", "", 6.0),
        ("Del mar", "Pulpo a la brasa", "Con puré de patata ahumado.", 19.0),
        ("Del mar", "Gambas al ajillo", "", 12.0),
        ("Del mar", "Pescado del día a la sal", "Según mercado.", 22.0),
        ("Postres", "Pay de limón", "", 5.0),
        ("Bebidas", "Michelada", "", 4.0),
    ],
    "bowls": [
        ("Bowls", "Poke de salmón", "Arroz, aguacate, edamame, mango y sésamo.", 11.5),
        ("Bowls", "Poke de tofu", "Arroz integral, tofu marinado, kale y zanahoria.", 10.5),
        ("Bowls", "Buddha bowl", "Quinoa, hummus, verduras asadas y garbanzos.", 10.0),
        ("Extras", "Aguacate", "", 1.5),
        ("Bebidas", "Kombucha", "", 3.5),
        ("Bebidas", "Limonada de hierbabuena", "", 3.0),
    ],
    "tapas": [
        ("Tapas", "Patatas bravas", "", 5.5),
        ("Tapas", "Croquetas de jamón (6 pzas)", "", 8.0),
        ("Tapas", "Tortilla de patata", "Jugosa, con o sin cebolla.", 6.0),
        ("Tapas", "Pan con tomate", "", 3.0),
        ("Raciones", "Calamares a la andaluza", "", 11.0),
        ("Raciones", "Jamón ibérico (100 g)", "", 18.0),
        ("Bebidas", "Caña", "", 2.5),
        ("Bebidas", "Copa de vino de la casa", "", 3.0),
    ],
    "restaurant": [
        ("Entrantes", "Ensalada de temporada", "Con productos del mercado.", 8.5),
        ("Entrantes", "Sopa del día", "", 6.0),
        ("Principales", "Pollo de corral asado", "Con patatas y ensalada.", 14.0),
        ("Principales", "Pescado del día", "Según mercado.", 17.0),
        ("Principales", "Risotto de setas", "", 13.0),
        ("Postres", "Tarta de queso", "", 5.5),
        ("Menú del día", "Menú del día", "Entrante, principal, postre y bebida (de lunes a viernes).", 14.5),
        ("Bebidas", "Agua mineral", "", 2.0),
    ],
    "cantina": [
        ("Mezcal y tequila", "Mezcal espadín", "Con naranja y sal de gusano.", 6.0),
        ("Mezcal y tequila", "Tequila reposado", "", 6.0),
        ("Cócteles", "Paloma", "Tequila, toronja y limón.", 7.0),
        ("Cócteles", "Margarita", "", 7.5),
        ("Cerveza", "Cerveza artesanal", "", 4.0),
        ("Botanas", "Chicharrón con guacamole", "", 6.0),
        ("Botanas", "Esquites", "", 4.0),
    ],
    "wine": [
        ("Por copas", "Tinto de la casa", "", 3.5),
        ("Por copas", "Blanco verdejo", "", 3.5),
        ("Por copas", "Cava brut nature", "", 4.5),
        ("Botellas", "Tinto crianza", "", 22.0),
        ("Para picar", "Tabla de quesos", "Tres quesos con mermelada y frutos secos.", 12.0),
        ("Para picar", "Tabla de embutidos", "", 13.0),
        ("Para picar", "Gilda", "Aceituna, anchoa y piparra.", 2.5),
    ],
    "cocktail": [
        ("Cócteles de autor", "Gin tonic de la casa", "", 9.0),
        ("Cócteles de autor", "Old fashioned", "", 10.0),
        ("Cócteles de autor", "Espresso martini", "", 10.0),
        ("Cócteles de autor", "Mojito", "", 8.5),
        ("Sin alcohol", "Virgin mojito", "", 6.0),
        ("Para picar", "Nachos con queso", "", 7.0),
        ("Para picar", "Aceitunas aliñadas", "", 3.5),
    ],
    "bar": [
        ("Bebidas", "Caña", "", 2.5),
        ("Bebidas", "Tercio", "", 3.0),
        ("Bebidas", "Vermut de grifo", "Con naranja y aceituna.", 3.5),
        ("Bebidas", "Refresco", "", 2.5),
        ("Tapas", "Bravas", "", 5.0),
        ("Tapas", "Montadito del día", "", 3.0),
        ("Tapas", "Gilda", "Aceituna, anchoa y piparra.", 2.5),
    ],
    "cafe": [
        ("Cafés", "Espresso", "", 1.6),
        ("Cafés", "Café con leche", "", 2.0),
        ("Cafés", "Cappuccino", "", 2.6),
        ("Cafés", "Flat white", "", 3.0),
        ("Cafés", "Latte de avena", "", 3.2),
        ("Para comer", "Tostada con tomate y aceite", "", 3.0),
        ("Para comer", "Croissant de mantequilla", "", 2.2),
        ("Para comer", "Bizcocho casero (porción)", "", 2.8),
    ],
    "brunch": [
        ("Brunch", "Huevos benedictinos", "Con jamón, muffin inglés y holandesa.", 10.5),
        ("Brunch", "Tostada de aguacate", "Pan de masa madre, aguacate, huevo poché.", 8.5),
        ("Brunch", "Pancakes", "Con frutos rojos y sirope de arce.", 8.0),
        ("Brunch", "Crepa de Nutella y plátano", "", 6.5),
        ("Bebidas", "Zumo de naranja natural", "", 3.5),
        ("Bebidas", "Café con leche", "", 2.0),
    ],
    "juice": [
        ("Smoothies", "Verde", "Espinaca, piña, manzana y jengibre.", 5.0),
        ("Smoothies", "Tropical", "Mango, maracuyá y plátano.", 5.0),
        ("Smoothies", "Frutos rojos", "Fresa, frambuesa y yogur.", 5.0),
        ("Bowls", "Açaí bowl", "Con granola, plátano y coco.", 8.5),
        ("Zumos", "Naranja natural", "", 3.5),
        ("Zumos", "Zanahoria y naranja", "", 4.0),
    ],
    "icecream": [
        ("Helados", "Tarrina 1 sabor", "", 3.0),
        ("Helados", "Tarrina 2 sabores", "", 4.2),
        ("Helados", "Cucurucho", "", 3.5),
        ("Helados", "Paleta de fruta", "Mango con chile, fresa o limón.", 2.8),
        ("Para llevar", "Tarrina de medio litro", "", 9.5),
        ("Bebidas", "Granizado de limón", "", 3.0),
        ("Bebidas", "Batido de helado", "", 4.5),
    ],
    "horchata": [
        ("Horchata", "Horchata (vaso)", "De chufa de Valencia, hecha a diario.", 3.0),
        ("Horchata", "Horchata granizada", "", 3.2),
        ("Horchata", "Litro para llevar", "", 7.0),
        ("Para mojar", "Fartons (3 pzas)", "", 1.8),
        ("Para mojar", "Rosquilletas", "", 1.5),
        ("Otros", "Granizado de café", "", 3.0),
    ],
    "truck": [
        ("Para comer", "Bocadillo del día", "Pregunta qué hay hoy.", 6.5),
        ("Para comer", "Arepa de pollo y aguacate", "", 6.0),
        ("Para comer", "Bravas", "", 4.5),
        ("Para comer", "Crepa de jamón y queso", "", 5.0),
        ("Bebidas", "Refresco", "", 2.0),
        ("Bebidas", "Cerveza", "", 2.5),
    ],
    "bakery": [
        ("Panes", "Pan de masa madre", "Fermentación de 24 horas.", 3.8),
        ("Panes", "Barra rústica", "", 1.3),
        ("Bollería", "Croissant de mantequilla", "", 1.6),
        ("Bollería", "Napolitana de chocolate", "", 1.8),
        ("Bollería", "Concha de vainilla", "", 1.4),
        ("Dulces", "Galleta de avena", "", 1.5),
        ("Dulces", "Tarta de queso (porción)", "", 3.5),
        ("Bebidas", "Café con leche", "", 1.9),
    ],
    "pastry": [
        ("Pasteles", "Tarta de chocolate (porción)", "", 3.8),
        ("Pasteles", "Milhojas de crema", "", 3.5),
        ("Pasteles", "Pastel de cumpleaños (8 raciones)", "Por encargo con 48 h.", 28.0),
        ("Dulces", "Macarons (caja de 6)", "", 9.0),
        ("Dulces", "Cupcake", "", 3.0),
        ("Bebidas", "Chocolate caliente", "", 2.8),
    ],
    "ice_cream": [
        ("Helados", "Tarrina 1 sabor", "Mel i llimona, turrón, chocolate negro…", 3.0),
        ("Helados", "Tarrina 2 sabores", "", 4.2),
        ("Helados", "Cucurucho", "", 3.5),
        ("Para llevar", "Tarrina de medio litro", "", 9.5),
        ("Bebidas", "Granizado de limón", "", 3.0),
    ],
    "supermarket": [
        ("Frescos", "Fruta de temporada (kg)", "", 2.5),
        ("Frescos", "Pan del día", "", 1.0),
        ("Despensa", "Aceite de oliva virgen extra (1 L)", "", 9.5),
        ("Despensa", "Café molido (250 g)", "", 3.9),
        ("Despensa", "Arroz bomba (1 kg)", "", 4.5),
        ("Lácteos", "Yogur natural (pack de 4)", "", 1.8),
    ],
    "grocery": [
        ("Charcutería", "Jamón ibérico (100 g)", "Cortado a cuchillo.", 9.5),
        ("Charcutería", "Queso manchego curado (250 g)", "", 6.5),
        ("Conservas", "Bonito del norte en aceite", "", 5.9),
        ("Conservas", "Aceitunas aliñadas (250 g)", "", 3.0),
        ("Despensa", "Turrón artesano", "", 8.0),
        ("Despensa", "Vino de la tierra", "", 7.5),
    ],
    "pharmacy": [
        ("Servicios", "Medición de la tensión", "Sin cita.", 0),
        ("Servicios", "Asesoramiento dermocosmético", "", 0),
        ("Cuidado", "Protector solar SPF 50+", "", 14.9),
        ("Cuidado", "Crema de manos reparadora", "", 6.5),
        ("Salud", "Vitamina C (30 comprimidos)", "", 8.9),
    ],
    "spa": [
        ("Circuitos", "Circuito de aguas (90 min)", "Piscina, sauna, baño turco y duchas.", 30.0),
        ("Masajes", "Masaje relajante (60 min)", "", 55.0),
        ("Masajes", "Masaje con piedras calientes (75 min)", "", 70.0),
        ("Faciales", "Facial hidratante", "", 45.0),
        ("Para dos", "Ritual en pareja", "Circuito, masaje de 50 min y cava.", 120.0),
    ],
    "massage": [
        ("Masajes", "Masaje descontracturante (45 min)", "", 40.0),
        ("Masajes", "Masaje relajante (60 min)", "", 50.0),
        ("Masajes", "Drenaje linfático", "", 45.0),
        ("Masajes", "Reflexología podal (30 min)", "", 30.0),
        ("Bonos", "Bono 5 masajes de 60 min", "", 220.0),
    ],
    "beauty": [
        ("Peluquería", "Corte y peinado", "", 25.0),
        ("Peluquería", "Color completo", "", 45.0),
        ("Peluquería", "Mechas balayage", "Precio desde.", 80.0),
        ("Manos y pies", "Manicura semipermanente", "", 22.0),
        ("Manos y pies", "Pedicura completa", "", 30.0),
    ],
    "chiropractor": [
        ("Consultas", "Primera visita y valoración", "Incluye estudio postural.", 50.0),
        ("Consultas", "Ajuste de seguimiento", "", 40.0),
        ("Bonos", "Bono 5 sesiones", "", 180.0),
    ],
    "dentist": [
        ("General", "Primera visita", "Exploración y diagnóstico.", 0),
        ("General", "Limpieza dental", "", 45.0),
        ("General", "Empaste", "Precio desde.", 50.0),
        ("Estética", "Blanqueamiento", "", 250.0),
        ("Ortodoncia", "Ortodoncia invisible", "Precio desde, financiación disponible.", 2500.0),
    ],
    "gym": [
        ("Accesos", "Pase de día", "", 10.0),
        ("Accesos", "Mensualidad", "Sala, clases y vestuarios.", 39.0),
        ("Clases", "Clase dirigida suelta", "Spinning, yoga, HIIT…", 8.0),
        ("Entrenamiento", "Sesión de entrenamiento personal", "", 35.0),
    ],
    "womens_fashion": [
        ("Ropa", "Vestido de lino", "", 59.0),
        ("Ropa", "Blusa de algodón", "", 35.0),
        ("Ropa", "Pantalón palazzo", "", 45.0),
        ("Accesorios", "Bolso de rafia", "", 39.0),
        ("Accesorios", "Pañuelo de seda", "", 25.0),
    ],
    "mens_fashion": [
        ("A medida", "Traje a medida", "Precio desde, dos pruebas incluidas.", 450.0),
        ("A medida", "Camisa a medida", "", 85.0),
        ("Listo para llevar", "Americana de lana", "", 220.0),
        ("Taller", "Arreglo de bajo", "", 12.0),
    ],
    "perfumery": [
        ("Perfumes", "Eau de parfum de la casa (50 ml)", "", 45.0),
        ("Perfumes", "Muestra a elegir", "", 0),
        ("Cuidado", "Crema hidratante facial", "", 29.0),
        ("Regalo", "Set de regalo", "Perfume, loción corporal y neceser.", 59.0),
    ],
    "retail": [
        ("Casa", "Taza de cerámica de Manises", "", 12.0),
        ("Casa", "Cesta de mimbre", "", 18.0),
        ("Recuerdos", "Abanico pintado a mano", "", 15.0),
        ("Recuerdos", "Imán de Valencia", "", 3.5),
    ],
    "attraction": [
        ("Alquiler", "Bici 1 hora", "", 5.0),
        ("Alquiler", "Bici día completo", "", 15.0),
        ("Alquiler", "Tándem 1 hora", "", 9.0),
        ("Rutas", "Ruta guiada por el Túria (2 h)", "Bici, casco y guía incluidos.", 25.0),
    ],
    "hotel": [
        ("Habitaciones", "Habitación doble", "Precio por noche, desde.", 110.0),
        ("Habitaciones", "Suite con terraza", "Precio por noche, desde.", 180.0),
        ("Servicios", "Desayuno buffet", "", 15.0),
        ("Servicios", "Pase de día a la piscina", "", 25.0),
    ],
    "other": [
        ("Flores", "Ramo de temporada", "", 25.0),
        ("Flores", "Rosa individual", "", 3.5),
        ("Flores", "Centro de mesa", "", 35.0),
        ("Plantas", "Planta de interior", "Pothos, monstera o ficus.", 18.0),
    ],
}

# Which menu a place gets: by category, then by words in its name.
KIND_SQL = r"""
case
  when b.category = 'restaurant' and b.name ~* 'sushi|omakase' then 'sushi'
  when b.category = 'restaurant' and b.name ~* 'pizz|trattoria|pasta' then 'pizza'
  when b.category = 'restaurant' and b.name ~* 'taco|taquer|comal|tortas' then 'tacos'
  when b.category = 'restaurant' and b.name ~* 'arroc|arross|taula|mar de fons|llotja' then 'arroz'
  when b.category = 'restaurant' and b.name ~* 'brasa|asador|grill|parrilla|costillas|fogó' then 'grill'
  when b.category = 'restaurant' and b.name ~* 'burger|hamburgues|kebab|bocater' then 'burger'
  when b.category = 'restaurant' and b.name ~* 'ramen|dim sum|thai|bap|coreano' then 'asian'
  when b.category = 'restaurant' and b.name ~* 'marisc|cevich' then 'seafood'
  when b.category = 'restaurant' and b.name ~* 'poke|green|bowl|huerta' then 'bowls'
  when b.category = 'restaurant' and b.name ~* 'taberna|tapas|bodeguet|serrallo' then 'tapas'
  when b.category = 'restaurant' then 'restaurant'
  when b.category = 'bar' and b.name ~* 'mezcal|pulquer|cantina' then 'cantina'
  when b.category = 'bar' and b.name ~* 'vino|vins|vinoteca|bodega' then 'wine'
  when b.category = 'bar' and b.name ~* 'c[oó]ctel|speakeasy|whisky|rooftop|azotea|terraza|sake' then 'cocktail'
  when b.category = 'bar' then 'bar'
  when b.category = 'cafe' and b.name ~* 'smoothie|jugo|juice|bowl' then 'juice'
  when b.category = 'cafe' and b.name ~* 'helad|gelat|nieve|malteada' then 'icecream'
  when b.category = 'cafe' and b.name ~* 'horchat|granja' then 'horchata'
  when b.category = 'cafe' and b.name ~* 'brunch|huevos|crep' then 'brunch'
  when b.category = 'cafe' then 'cafe'
  when b.category = 'food_truck' and b.name ~* 'burger|smash|dogo' then 'burger'
  when b.category = 'food_truck' and b.name ~* 'paleta|gelat' then 'icecream'
  when b.category = 'food_truck' and b.name ~* 'taco|tlayud|esquite' then 'tacos'
  when b.category = 'food_truck' then 'truck'
  when b.category = 'bakery' and b.name ~* 'pasteler|pastisser|merengue|reposter|donas|galletas' then 'pastry'
  else b.category::text
end"""


def q(s):
    return "'" + s.replace("'", "''") + "'"


def main():
    rows = []
    for kind, items in MENUS.items():
        for i, (section, name, descr, eur) in enumerate(items):
            rows.append(f"  ({q(kind)}, {q(section)}, {q(name)}, {q(descr) if descr else 'null'}, {eur}, {i})")
    owners = ", ".join(q(o) for o in DEMO_OWNERS)
    sql = f"""-- =====================================================================
-- Promofy demo menus: a menu (or price list) for every demo place.
--
-- Run AFTER supabase/apply_pending.sql (it needs the menu_items table from
-- 015) and after any of the demo seeds. Re-running replaces the demo menus.
-- Only the demo places (owned by the demo accounts) are touched.
--
-- Generated by scripts/demo-data/menus.py; edit that, not this file.
-- To remove:  delete from menu_items where business_id in
--   (select id from businesses where owner_id in ({owners}));
-- =====================================================================

begin;

do $$
begin
  if to_regclass('public.menu_items') is null then
    raise exception 'Run supabase/apply_pending.sql first (it creates the menu table).';
  end if;
end $$;

delete from menu_items
where business_id in (select id from businesses where owner_id in ({owners}));

with tpl(kind, section, name, descr, eur, ord) as (
  values
{(','+chr(10)).join(rows)}
),
pick as (
  select b.id, b.country,{KIND_SQL} as kind
  from businesses b
  where b.owner_id in ({owners})
)
insert into menu_items (business_id, section, name, description, price, sort_order)
select p.id, t.section, t.name, t.descr,
       case when p.country = 'MX' then round(t.eur::numeric * {MXN_PER_EUR} / 5) * 5 else t.eur::numeric end,
       t.ord
from pick p
join tpl t on t.kind = p.kind;

commit;

-- How many places got a menu:
select count(distinct business_id) as places, count(*) as items
from menu_items
where business_id in (select id from businesses where owner_id in ({owners}));
"""
    out = Path(__file__).resolve().parents[2] / "supabase" / "seed_demo_menus.sql"
    out.write_text(sql)
    print("wrote", out, len(rows), "template rows,", len(MENUS), "menus")


if __name__ == "__main__":
    main()
