-- Promofy demo places: 40 in Valencia, 5 on the road from Valencia to France
-- (Castellón, Tarragona, Barcelona, Girona, Perpignan) and 40 in Mexico City,
-- spread over many neighbourhoods. 105 live deals in all (10 places in each
-- city have a second deal).
-- All businesses are fictional ("demo" in the description) and belong to one
-- placeholder owner with no password (nobody can sign in as it).
-- Run in Supabase → SQL Editor. Safe to run more than once.
-- To remove everything later:
--   delete from auth.users where id = 'd3110000-0000-4000-8000-000000000002';

begin;

-- 1. Placeholder owner (the signup trigger creates its profile)
insert into auth.users (instance_id, id, aud, role, email, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values ('00000000-0000-0000-0000-000000000000', 'd3110000-0000-4000-8000-000000000002',
        'authenticated', 'authenticated', 'demo-places-2@promofy.invalid',
        '{"provider":"email","providers":["email"]}',
        '{"full_name":"Promofy Demo","role":"business_owner"}', now(), now())
on conflict (id) do nothing;

insert into profiles (id, full_name, role)
values ('d3110000-0000-4000-8000-000000000002', 'Promofy Demo', 'business_owner')
on conflict (id) do nothing;

-- 2. Start clean (re-running replaces the demo data)
delete from businesses where owner_id = 'd3110000-0000-4000-8000-000000000002';

-- 3. Businesses, photos and one live promotion each
with b(name, category, descr, addr, city, state, postal, country, lat, lng,
       p_title, p_desc, d_type, d_value, orig, t_start, t_end, photo, cover) as (
  values
  ('Arrocería La Albufera', 'restaurant', 'Paella valenciana a la leña frente al mar.', 'Carrer de Eugenia Viñes 150, El Cabanyal', 'Valencia', 'Comunitat Valenciana', '46011', 'ES', 39.4688, -0.3262,
   '20% en paella valenciana', 'En cualquier arroz para dos o más personas.', 'percentage', 20, null, null, null, '1534080564583-6be75777b70a', '1559339352-11d035aa65de'),
  ('Marisquería Malvarrosa', 'restaurant', 'Arroces y marisco del día.', 'Passeig Marítim de la Malva-rosa 22', 'Valencia', 'Comunitat Valenciana', '46011', 'ES', 39.4785, -0.324,
   'Copa de cava gratis con tu arroz', 'Una copa por persona con cualquier arroz.', 'free_item', null, null, null, null, '1515443961218-a51367888e4b', '1559339352-11d035aa65de'),
  ('Café Russafa Lab', 'cafe', 'Café de especialidad en el corazón de Russafa.', 'Carrer de Sueca 30, Russafa', 'Valencia', 'Comunitat Valenciana', '46006', 'ES', 39.462, -0.3742,
   '25% en cafés de especialidad', 'Cualquier café, cualquier tamaño.', 'percentage', 25, null, null, null, '1509042239860-f550ce710b93', '1525610553991-2bede1a236e2'),
  ('Forn de Sant Vicent', 'bakery', 'Horno de barrio: pan, cocas y bollería.', 'Carrer de Sant Vicent Màrtir 120', 'Valencia', 'Comunitat Valenciana', '46007', 'ES', 39.4665, -0.3795,
   '2x1 en croissants', 'Compra uno y el segundo es gratis, antes de las 11.', 'bogo', null, null, '07:00', '11:00', '1558961363-fa8fdf82db35', '1608198093002-ad4e005484ec'),
  ('Tapes del Carme', 'bar', 'Tapas y vinos en el barrio del Carmen.', 'Carrer de Cavallers 25, El Carme', 'Valencia', 'Comunitat Valenciana', '46001', 'ES', 39.479, -0.3812,
   'Happy hour: 30% en tapas', 'Todos los días de 19 a 21 h.', 'percentage', 30, null, '19:00', '21:00', '1510812431401-41d2bd2722f3', '1514933651103-005eec06c04b'),
  ('Bodega Mercat Central', 'bar', 'Vermut y conservas junto al Mercado Central.', 'Plaça del Mercat 10', 'Valencia', 'Comunitat Valenciana', '46001', 'ES', 39.474, -0.3792,
   'Vermut gratis con tu tapa', 'Un vermut de grifo con cualquier tapa.', 'free_item', null, null, null, null, '1566633806327-68e152aaf26d', '1555396273-367ea4eb4db5'),
  ('Pizzeria Turia', 'restaurant', 'Pizza napolitana al horno de leña.', 'Carrer de Guillem de Castro 40', 'Valencia', 'Comunitat Valenciana', '46008', 'ES', 39.4795, -0.388,
   '20% en pizzas', 'Cualquier pizza de la carta.', 'percentage', 20, null, null, null, '1565299624946-b28f40a0ae38', '1579751626657-72bc17010498'),
  ('Brunch Benimaclet', 'cafe', 'Brunch todo el día en Benimaclet.', 'Carrer de Benimaclet 12', 'Valencia', 'Comunitat Valenciana', '46020', 'ES', 39.4868, -0.3598,
   '15% en brunch', 'Cualquier plato de brunch, todos los días.', 'percentage', 15, null, null, null, '1484723091739-30a097e8f929', '1554118811-1e0d58224f24'),
  ('Gelateria Colón', 'cafe', 'Helado artesano hecho cada mañana.', 'Carrer de Colón 40', 'Valencia', 'Comunitat Valenciana', '46004', 'ES', 39.4697, -0.3709,
   '2x1 en helados', 'Compra un helado y el segundo es gratis.', 'bogo', null, null, null, null, '1497034825429-c343d7c6a68f', '1525610553991-2bede1a236e2'),
  ('Burger Ciutat de les Arts', 'restaurant', 'Hamburguesas smash junto a la Ciudad de las Artes.', 'Av. del Professor López Piñero 8', 'Valencia', 'Comunitat Valenciana', '46013', 'ES', 39.456, -0.3512,
   '20% en menús de hamburguesa', 'Hamburguesa, patatas y bebida.', 'percentage', 20, null, null, null, '1550547660-d9450f859349', '1561758033-d89a9ad46330'),
  ('Food Truck La Marina', 'food_truck', 'Bocatas y patatas en La Marina.', 'Moll de la Duana, La Marina', 'Valencia', 'Comunitat Valenciana', '46024', 'ES', 39.461, -0.327,
   'Patatas gratis con tu bocata', 'Una ración de patatas con cualquier bocata.', 'free_item', null, null, '12:00', '22:00', '1551782450-a2132b4ba21d', '1561758033-d89a9ad46330'),
  ('Sushi Campanar', 'restaurant', 'Sushi y poke bowls.', 'Av. de Pius XII 50, Campanar', 'Valencia', 'Comunitat Valenciana', '46015', 'ES', 39.4832, -0.3968,
   '25% en combinados de sushi', 'Cualquier combinado de la carta.', 'percentage', 25, null, null, null, '1611143669185-af224c5e3252', '1553621042-f6e147245754'),
  ('Asador Gran Vía', 'restaurant', 'Carnes a la brasa en el Eixample.', 'Gran Via del Marqués del Túria 30', 'Valencia', 'Comunitat Valenciana', '46005', 'ES', 39.4672, -0.3688,
   'Postre gratis con tu carne', 'Un postre casero con cualquier carne a la brasa.', 'free_item', null, null, null, null, '1529692236671-f1f6cf9683ba', '1600891964092-4316c288032e'),
  ('Cervecería El Pilar', 'bar', 'Cañas bien tiradas y montaditos.', 'Plaça del Pilar 5', 'Valencia', 'Comunitat Valenciana', '46001', 'ES', 39.473, -0.384,
   '2x1 en cañas', 'De 18 a 20 h: la segunda caña es gratis.', 'bogo', null, null, '18:00', '20:00', '1566633806327-68e152aaf26d', '1514933651103-005eec06c04b'),
  ('Café Plaza de la Virgen', 'cafe', 'Desayunos frente a la Basílica.', 'Plaça de la Mare de Déu 4', 'Valencia', 'Comunitat Valenciana', '46001', 'ES', 39.4762, -0.3752,
   '20% en desayunos', 'Cualquier desayuno de 8 a 12 h.', 'percentage', 20, null, '08:00', '12:00', '1495474472287-4d71bcdd2085', '1593443320739-77f74939d0da'),
  ('Pastelería Russafa', 'bakery', 'Tartas y dulces hechos en casa.', 'Carrer de Cadis 50, Russafa', 'Valencia', 'Comunitat Valenciana', '46006', 'ES', 39.463, -0.376,
   '15% en tartas', 'Tartas enteras y porciones.', 'percentage', 15, null, null, null, '1551024601-bec78aea704b', '1499636136210-6f4ee915583e'),
  ('Smoothies Jardí del Túria', 'cafe', 'Batidos y zumos para después de correr.', 'Passeig de l''Albereda 10', 'Valencia', 'Comunitat Valenciana', '46010', 'ES', 39.4745, -0.365,
   '25% en batidos', 'Cualquier batido o zumo natural.', 'percentage', 25, null, null, null, '1703668956608-e2693e00754b', '1627308594190-a057cd4bfac8'),
  ('Taberna El Cabanyal', 'restaurant', 'Cocina de mercado a dos calles de la playa.', 'Carrer de la Reina 90, El Cabanyal', 'Valencia', 'Comunitat Valenciana', '46011', 'ES', 39.4665, -0.33,
   '10% en toda la carta', 'En mesa, de lunes a domingo.', 'percentage', 10, null, null, null, '1504674900247-0877df9cc836', '1517248135467-4c7edcad34c4'),
  ('Food Truck Benimaclet', 'food_truck', 'Tacos mexicanos sobre ruedas.', 'Plaça de Benimaclet', 'Valencia', 'Comunitat Valenciana', '46020', 'ES', 39.489, -0.357,
   '2x1 en tacos', 'Compra una orden y la segunda es gratis.', 'bogo', null, null, '13:00', '23:00', '1599974579688-8dbdd335c77f', '1660180750968-4fbc84789a96'),
  ('Horchatería Plaça Redona', 'cafe', 'Horchata de chufa y fartons.', 'Plaça Redona 8', 'Valencia', 'Comunitat Valenciana', '46001', 'ES', 39.4745, -0.377,
   '2x1 en horchata', 'Dos horchatas al precio de una.', 'bogo', null, null, null, null, '1497034825429-c343d7c6a68f', '1554118811-1e0d58224f24'),
  ('Café Plaza Mayor Castelló', 'cafe', 'Café y bollería en el centro de Castellón.', 'Plaça Major 5', 'Castellón de la Plana', 'Comunitat Valenciana', '12001', 'ES', 39.986, -0.0373,
   '20% en café y bollería', 'Cualquier café con bollería.', 'percentage', 20, null, null, null, '1541167760496-1628856ab772', '1593443320739-77f74939d0da'),
  ('Taberna del Serrallo', 'restaurant', 'Pescado del puerto de Tarragona.', 'Moll de Pescadors 20, El Serrallo', 'Tarragona', 'Cataluña', '43004', 'ES', 41.1095, 1.243,
   'Copa de vino gratis con tu menú', 'Una copa con cualquier menú del día.', 'free_item', null, null, null, null, '1515443961218-a51367888e4b', '1555396273-367ea4eb4db5'),
  ('Tapes del Born', 'bar', 'Tapas y vermut en El Born.', 'Carrer de l''Argenteria 40', 'Barcelona', 'Cataluña', '08003', 'ES', 41.384, 2.181,
   'Happy hour: 30% en tapas', 'Todos los días de 19 a 21 h.', 'percentage', 30, null, '19:00', '21:00', '1566633806327-68e152aaf26d', '1566417713940-fe7c737a9ef2'),
  ('Gelats de l''Onyar', 'cafe', 'Helado artesano junto al río Onyar.', 'Carrer de la Força 10', 'Girona', 'Cataluña', '17004', 'ES', 41.984, 2.824,
   '2x1 en helados', 'Compra un helado y el segundo es gratis.', 'bogo', null, null, null, null, '1497034825429-c343d7c6a68f', '1525610553991-2bede1a236e2'),
  ('Boulangerie du Castillet', 'bakery', 'Viennoiseries y pan de masa madre.', 'Place de Verdun 3', 'Perpignan', 'Occitanie', '66000', 'FR', 42.701, 2.894,
   '20% en viennoiseries', 'Croissants, pains au chocolat y más.', 'percentage', 20, null, '07:00', '12:00', '1558961363-fa8fdf82db35', '1608198093002-ad4e005484ec'),
  ('Café Roma Norte', 'cafe', 'Café de especialidad en la Roma.', 'Álvaro Obregón 120, Roma Norte', 'Ciudad de México', 'CDMX', '06700', 'MX', 19.419, -99.1615,
   '20% en lattes', 'Cualquier latte, cualquier tamaño.', 'percentage', 20, null, null, null, '1541167760496-1628856ab772', '1593443320739-77f74939d0da'),
  ('Taquería La Roma', 'restaurant', 'Tacos al pastor y de suadero.', 'Orizaba 90, Roma Norte', 'Ciudad de México', 'CDMX', '06700', 'MX', 19.417, -99.16,
   '2x1 en tacos al pastor', 'Compra una orden y la segunda es gratis.', 'bogo', null, 90, null, null, '1582234372722-50d7ccc30ebd', '1660180750968-4fbc84789a96'),
  ('Panadería Condesa', 'bakery', 'Conchas y pan dulce recién horneado.', 'Av. Tamaulipas 60, Condesa', 'Ciudad de México', 'CDMX', '06140', 'MX', 19.4125, -99.174,
   '15% en pan dulce', 'En todo el pan dulce antes del mediodía.', 'percentage', 15, null, '07:00', '12:00', '1617859047277-9f47d2bd9696', '1608198093002-ad4e005484ec'),
  ('Mezcalería Amsterdam', 'bar', 'Mezcal y coctelería en la Condesa.', 'Av. Ámsterdam 200, Condesa', 'Ciudad de México', 'CDMX', '06100', 'MX', 19.411, -99.17,
   'Happy hour: 30% en cócteles', 'Todos los días de 18 a 21 h.', 'percentage', 30, null, '18:00', '21:00', '1597241693839-07d7fb803af1', '1566417713940-fe7c737a9ef2'),
  ('Sushi Parque México', 'restaurant', 'Rollos, nigiri y bowls.', 'Av. México 150, Condesa', 'Ciudad de México', 'CDMX', '06100', 'MX', 19.4115, -99.169,
   '$100 MXN de descuento', 'En consumos de más de $400 MXN.', 'fixed', 100, 400, null, null, '1611143669185-af224c5e3252', '1553621042-f6e147245754'),
  ('Pizzería Juárez', 'restaurant', 'Pizza a la leña por rebanada.', 'Havre 40, Juárez', 'Ciudad de México', 'CDMX', '06600', 'MX', 19.4265, -99.159,
   'Bebida gratis con tu pizza', 'Un refresco o agua fresca con cualquier pizza entera.', 'free_item', null, null, null, null, '1571997478779-2adcbbe9ab2f', '1579751626657-72bc17010498'),
  ('Burger Truck Reforma', 'food_truck', 'Hamburguesas junto a Reforma.', 'Río Lerma 50, Cuauhtémoc', 'Ciudad de México', 'CDMX', '06500', 'MX', 19.428, -99.163,
   '20% en combos', 'Cualquier combo de hamburguesa.', 'percentage', 20, null, '12:00', '22:00', '1551782450-a2132b4ba21d', '1561758033-d89a9ad46330'),
  ('Café Coyoacán', 'cafe', 'Café de olla y capuchinos en Coyoacán.', 'Francisco Sosa 20, Coyoacán', 'Ciudad de México', 'CDMX', '04000', 'MX', 19.35, -99.1625,
   '2x1 en capuchinos', 'El segundo capuchino es gratis.', 'bogo', null, 60, null, null, '1495474472287-4d71bcdd2085', '1525610553991-2bede1a236e2'),
  ('Churrería Jardín Centenario', 'bakery', 'Churros recién hechos y chocolate.', 'Jardín Centenario 10, Coyoacán', 'Ciudad de México', 'CDMX', '04000', 'MX', 19.3495, -99.164,
   '15% en churros y chocolate', 'Cualquier orden de churros.', 'percentage', 15, null, null, null, '1551024601-bec78aea704b', '1499636136210-6f4ee915583e'),
  ('Cantina Centro', 'bar', 'Cantina clásica en el Centro Histórico.', 'República de Uruguay 40, Centro', 'Ciudad de México', 'CDMX', '06000', 'MX', 19.431, -99.136,
   '2x1 en cervezas', 'De 17 a 20 h: la segunda cerveza es gratis.', 'bogo', null, 55, '17:00', '20:00', '1566633806327-68e152aaf26d', '1514933651103-005eec06c04b'),
  ('Fonda Madero', 'restaurant', 'Comida corrida y antojitos.', 'Francisco I. Madero 30, Centro', 'Ciudad de México', 'CDMX', '06000', 'MX', 19.4335, -99.139,
   '10% en comida corrida', 'De lunes a sábado.', 'percentage', 10, null, null, null, '1504674900247-0877df9cc836', '1517248135467-4c7edcad34c4'),
  ('Nieves Bellas Artes', 'cafe', 'Nieves y helados artesanales.', 'Av. Juárez 20, Centro', 'Ciudad de México', 'CDMX', '06050', 'MX', 19.4355, -99.142,
   '2x1 en nieves', 'Compra una nieve y la segunda es gratis.', 'bogo', null, 45, null, null, '1497034825429-c343d7c6a68f', '1554118811-1e0d58224f24'),
  ('Brunch Narvarte', 'cafe', 'Desayunos para empezar bien el día.', 'Av. Universidad 400, Narvarte', 'Ciudad de México', 'CDMX', '03020', 'MX', 19.399, -99.1555,
   '15% en desayunos', 'De 8 a 13 h, todos los días.', 'percentage', 15, null, '08:00', '13:00', '1484723091739-30a097e8f929', '1555396273-367ea4eb4db5'),
  ('Asador Del Valle', 'restaurant', 'Cortes a la parrilla.', 'Av. Insurgentes Sur 1000, Del Valle', 'Ciudad de México', 'CDMX', '03100', 'MX', 19.388, -99.169,
   'Postre gratis con tu corte', 'Un postre de la casa con cualquier corte.', 'free_item', null, null, null, null, '1529692236671-f1f6cf9683ba', '1600891964092-4316c288032e'),
  ('Food Truck Parque Hundido', 'food_truck', 'Hamburguesas al carbón.', 'Av. Insurgentes Sur 1300, Extremadura', 'Ciudad de México', 'CDMX', '03740', 'MX', 19.379, -99.179,
   'Papas gratis con tu hamburguesa', 'Una orden de papas con cualquier hamburguesa.', 'free_item', null, null, '12:00', '21:00', '1586190848861-99aa4a171e90', '1561758033-d89a9ad46330'),
  ('Smoothies Chapultepec', 'cafe', 'Smoothies y jugos verdes.', 'Av. Veracruz 30, Condesa', 'Ciudad de México', 'CDMX', '06140', 'MX', 19.421, -99.178,
   '25% en smoothies', 'Cualquier smoothie o jugo.', 'percentage', 25, null, null, null, '1703668956608-e2693e00754b', '1627308594190-a057cd4bfac8'),
  ('Vinos San Ángel', 'bar', 'Vinos mexicanos y tapas.', 'Plaza San Jacinto 15, San Ángel', 'Ciudad de México', 'CDMX', '01000', 'MX', 19.3455, -99.1895,
   '20% en botellas de vino', 'Cualquier botella para tomar aquí.', 'percentage', 20, null, null, null, '1510812431401-41d2bd2722f3', '1559339352-11d035aa65de'),
  ('Costillas Santa Fe', 'restaurant', 'Costillas BBQ y ahumados.', 'Av. Vasco de Quiroga 3800, Santa Fe', 'Ciudad de México', 'CDMX', '05348', 'MX', 19.36, -99.26,
   '20% en costillas', 'Cualquier orden de costillas.', 'percentage', 20, null, null, null, '1544025162-d76694265947', '1517248135467-4c7edcad34c4'),
  ('Galletas Roma Sur', 'bakery', 'Galletas y repostería para llevar.', 'Medellín 200, Roma Sur', 'Ciudad de México', 'CDMX', '06760', 'MX', 19.406, -99.16,
   '2x1 en galletas', 'Compra una galleta y la segunda es gratis.', 'bogo', null, 45, null, null, '1558961363-fa8fdf82db35', '1499636136210-6f4ee915583e'),
  ('Huevos & Co. Condesa', 'cafe', 'Chilaquiles, huevos y café.', 'Michoacán 70, Condesa', 'Ciudad de México', 'CDMX', '06140', 'MX', 19.414, -99.177,
   '20% en chilaquiles y huevos', 'En todos los desayunos.', 'percentage', 20, null, null, null, '1608039829572-78524f79c4c7', '1509042239860-f550ce710b93'),
  ('Bocatería Patraix', 'restaurant', 'Bocadillos calientes y almuerzo valenciano.', 'Carrer de Patraix 20', 'Valencia', 'Comunitat Valenciana', '46018', 'ES', 39.46, -0.394,
   '2x1 en bocadillos', 'Compra un bocadillo y el segundo es gratis.', 'bogo', null, null, '09:00', '13:00', '1476224203421-9ac39bcb3327', '1424847651672-bf20a4b0982b'),
  ('Café Mestalla', 'cafe', 'Café y tostadas junto a Mestalla.', 'Av. de Suècia 15', 'Valencia', 'Comunitat Valenciana', '46010', 'ES', 39.4745, -0.358,
   '20% en café y tostada', 'Cualquier desayuno de 8 a 12 h.', 'percentage', 20, null, '08:00', '12:00', '1461023058943-07fcbe16d735', '1453614512568-c4024d13c247'),
  ('Poke Algirós', 'restaurant', 'Poke bowls con pescado fresco.', 'Av. del Port 120', 'Valencia', 'Comunitat Valenciana', '46022', 'ES', 39.47, -0.351,
   '25% en poke bowls', 'Cualquier bowl de la carta.', 'percentage', 25, null, null, null, '1546069901-ba9599a7e63c', '1512621776951-a57141f2eefd'),
  ('Cócteles Blasco Ibáñez', 'bar', 'Coctelería de autor.', 'Av. de Blasco Ibáñez 40', 'Valencia', 'Comunitat Valenciana', '46021', 'ES', 39.479, -0.356,
   '2x1 en cócteles', 'De 19 a 22 h: el segundo cóctel es gratis.', 'bogo', null, null, '19:00', '22:00', '1514362545857-3bc16c4c7d1b', '1470337458703-46ad1756a187'),
  ('Panadería El Botànic', 'bakery', 'Pan de masa madre y bollería.', 'Carrer de Quart 60', 'Valencia', 'Comunitat Valenciana', '46008', 'ES', 39.4765, -0.387,
   '15% en pan de masa madre', 'Todas las hogazas y barras.', 'percentage', 15, null, null, null, '1509440159596-0249088772ff', '1555507036-ab1f4038808a'),
  ('Tasca Torres de Serranos', 'bar', 'Tapas de siempre junto a las Torres.', 'Plaça dels Furs 3', 'Valencia', 'Comunitat Valenciana', '46003', 'ES', 39.48, -0.3765,
   'Tapa gratis con tu bebida', 'Una tapa del día con cada bebida.', 'free_item', null, null, '12:00', '16:00', '1555939594-58d7cb561ad1', '1551218808-94e220e084d2'),
  ('Pastelería Malilla', 'bakery', 'Pasteles y tartas por encargo.', 'Carrer de Malilla 30', 'Valencia', 'Comunitat Valenciana', '46026', 'ES', 39.45, -0.377,
   '2x1 en pasteles', 'Compra un pastel individual y el segundo es gratis.', 'bogo', null, null, null, null, '1565958011703-44f9829ba187', '1499636136210-6f4ee915583e'),
  ('Arrocería La Llotja', 'restaurant', 'Arroces en el centro histórico.', 'Carrer de la Llotja 4', 'Valencia', 'Comunitat Valenciana', '46001', 'ES', 39.4745, -0.3785,
   '15% en arroces', 'Cualquier arroz de la carta, mínimo dos personas.', 'percentage', 15, null, null, null, '1534080564583-6be75777b70a', '1555396273-367ea4eb4db5'),
  ('Chiringuito Nazaret', 'bar', 'Bebidas frías con vistas al puerto.', 'Carrer del Mar de Nazaret 2', 'Valencia', 'Comunitat Valenciana', '46024', 'ES', 39.45, -0.335,
   '20% en bebidas', 'Cervezas, refrescos y zumos.', 'percentage', 20, null, '12:00', '20:00', '1566633806327-68e152aaf26d', '1559339352-11d035aa65de'),
  ('Ramen Burjassot', 'restaurant', 'Ramen casero y gyozas.', 'Carrer de Mariano Benlliure 10, Burjassot', 'Valencia', 'Comunitat Valenciana', '46100', 'ES', 39.509, -0.414,
   '20% en ramen', 'Cualquier ramen de la carta.', 'percentage', 20, null, null, null, '1569718212165-3a8278d5f624', '1424847651672-bf20a4b0982b'),
  ('Café Torrefiel', 'cafe', 'Café de barrio con bollería casera.', 'Carrer de Torrefiel 12', 'Valencia', 'Comunitat Valenciana', '46019', 'ES', 39.493, -0.378,
   '2x1 en cafés con leche', 'De 8 a 11 h: el segundo café es gratis.', 'bogo', null, null, '08:00', '11:00', '1442512595331-e89e73853f31', '1501339847302-ac426a4a7cbb'),
  ('Pasta Fresca Arrancapins', 'restaurant', 'Pasta fresca hecha cada día.', 'Carrer de Sant Francesc de Borja 15', 'Valencia', 'Comunitat Valenciana', '46007', 'ES', 39.464, -0.388,
   '20% en pasta fresca', 'Cualquier plato de pasta.', 'percentage', 20, null, null, null, '1621996346565-e3dbc646d9a9', '1563379926898-05f4575a45d8'),
  ('Heladería La Petxina', 'cafe', 'Helados artesanos y granizados.', 'Passeig de la Petxina 5', 'Valencia', 'Comunitat Valenciana', '46008', 'ES', 39.474, -0.396,
   '2x1 en tarrinas', 'Compra una tarrina y la segunda es gratis.', 'bogo', null, null, null, null, '1501443762994-82bd5dace89a', '1563805042-7684c019e1cb'),
  ('Taquería Russafa', 'restaurant', 'Tacos de la Ciudad de México en Russafa.', 'Carrer del Literat Azorín 8', 'Valencia', 'Comunitat Valenciana', '46006', 'ES', 39.46, -0.373,
   '2x1 en tacos', 'Compra una orden y la segunda es gratis.', 'bogo', null, null, '13:00', '23:00', '1565299585323-38d6b0865b47', '1613514785940-daed07799d9b'),
  ('Brunch Port Saplaya', 'cafe', 'Brunch frente al mar en Port Saplaya.', 'Passeig de Port Saplaya 3, Alboraia', 'Valencia', 'Comunitat Valenciana', '46120', 'ES', 39.505, -0.327,
   '15% en brunch', 'Cualquier plato de brunch.', 'percentage', 15, null, null, null, '1504754524776-8f4f37790ca0', '1559339352-11d035aa65de'),
  ('Hamburguesería Ayora', 'restaurant', 'Hamburguesas de vaca madurada.', 'Carrer de Ibiza 20, Ayora', 'Valencia', 'Comunitat Valenciana', '46022', 'ES', 39.469, -0.342,
   'Bebida gratis con tu hamburguesa', 'Un refresco o caña con cualquier hamburguesa.', 'free_item', null, null, null, null, '1568901346375-23c9450c58cd', '1571091718767-18b5b1457add'),
  ('Pizzería Jesús', 'restaurant', 'Pizza al corte y para llevar.', 'Carrer de Sant Vicent Màrtir 250', 'Valencia', 'Comunitat Valenciana', '46017', 'ES', 39.459, -0.387,
   '2x1 en pizzas medianas', 'Compra una pizza mediana y la segunda es gratis.', 'bogo', null, null, '19:00', '23:00', '1574071318508-1cdbab80d002', '1513104890138-7c749659a591'),
  ('Juice Bar Orriols', 'cafe', 'Zumos, yogures y fruta fresca.', 'Carrer de Sant Vicent de Paül 20', 'Valencia', 'Comunitat Valenciana', '46019', 'ES', 39.495, -0.368,
   '25% en zumos y yogures', 'Cualquier zumo natural o yogur.', 'percentage', 25, null, null, null, '1488477181946-6428a0291777', '1627308594190-a057cd4bfac8'),
  ('Sushi Tarongers', 'restaurant', 'Sushi para llevar junto al campus.', 'Av. dels Tarongers 4', 'Valencia', 'Comunitat Valenciana', '46022', 'ES', 39.478, -0.342,
   '20% en sushi para llevar', 'En pedidos para llevar.', 'percentage', 20, null, null, null, '1617196034796-73dfa7b1fd56', '1579871494447-9811cf80d66c'),
  ('Café Plaza del Ayuntamiento', 'cafe', 'Café y croissants en la plaza.', 'Plaça de l''Ajuntament 10', 'Valencia', 'Comunitat Valenciana', '46002', 'ES', 39.4697, -0.3768,
   '15% en café y pastelería', 'Cualquier café con pastelería.', 'percentage', 15, null, null, null, '1555507036-ab1f4038808a', '1593443320739-77f74939d0da'),
  ('Café Kiosco Morisco', 'cafe', 'Café frente al Kiosco Morisco.', 'Dr. Atl 150, Santa María la Ribera', 'Ciudad de México', 'CDMX', '06400', 'MX', 19.452, -99.16,
   '20% en cafés', 'Cualquier café, cualquier tamaño.', 'percentage', 20, null, null, null, '1442512595331-e89e73853f31', '1453614512568-c4024d13c247'),
  ('Fonda San Rafael', 'restaurant', 'Comida casera de mercado.', 'Sadi Carnot 40, San Rafael', 'Ciudad de México', 'CDMX', '06470', 'MX', 19.44, -99.161,
   '10% en comida corrida', 'De lunes a sábado.', 'percentage', 10, null, '13:00', '17:00', '1547592180-85f173990554', '1424847651672-bf20a4b0982b'),
  ('Tortas Tlatelolco', 'restaurant', 'Tortas gigantes y aguas frescas.', 'Av. Ricardo Flores Magón 50, Tlatelolco', 'Ciudad de México', 'CDMX', '06900', 'MX', 19.451, -99.137,
   '2x1 en tortas', 'Compra una torta y la segunda es gratis.', 'bogo', null, 70, null, null, '1476224203421-9ac39bcb3327', '1551218808-94e220e084d2'),
  ('Mariscos Escandón', 'restaurant', 'Cocteles de camarón y tostadas.', 'Progreso 60, Escandón', 'Ciudad de México', 'CDMX', '11800', 'MX', 19.404, -99.179,
   '15% en mariscos', 'En toda la carta de mariscos.', 'percentage', 15, null, null, null, '1515443961218-a51367888e4b', '1555396273-367ea4eb4db5'),
  ('Pasta Nápoles', 'restaurant', 'Pasta fresca y vino de la casa.', 'Pensilvania 100, Nápoles', 'Ciudad de México', 'CDMX', '03810', 'MX', 19.393, -99.176,
   '20% en pastas', 'Cualquier pasta de la carta.', 'percentage', 20, null, null, null, '1621996346565-e3dbc646d9a9', '1563379926898-05f4575a45d8'),
  ('Panadería Mixcoac', 'bakery', 'Pan de masa madre y conchas.', 'Augusto Rodín 50, Mixcoac', 'Ciudad de México', 'CDMX', '03910', 'MX', 19.375, -99.187,
   '15% en pan de masa madre', 'Todas las hogazas.', 'percentage', 15, null, null, null, '1509440159596-0249088772ff', '1555507036-ab1f4038808a'),
  ('Café Tlalpan', 'cafe', 'Café de olla en el centro de Tlalpan.', 'Plaza de la Constitución 5, Tlalpan', 'Ciudad de México', 'CDMX', '14000', 'MX', 19.29, -99.17,
   '2x1 en café de olla', 'El segundo café es gratis.', 'bogo', null, 40, null, null, '1461023058943-07fcbe16d735', '1501339847302-ac426a4a7cbb'),
  ('Nieves Santa Catarina', 'cafe', 'Nieves artesanales en Coyoacán.', 'Plaza Santa Catarina 8, Coyoacán', 'Ciudad de México', 'CDMX', '04010', 'MX', 19.346, -99.17,
   '2x1 en nieves', 'Compra una nieve y la segunda es gratis.', 'bogo', null, 45, null, null, '1501443762994-82bd5dace89a', '1563805042-7684c019e1cb'),
  ('Tacos Azcapotzalco', 'restaurant', 'Tacos de suadero y tripa.', 'Av. Azcapotzalco 500, Azcapotzalco', 'Ciudad de México', 'CDMX', '02000', 'MX', 19.484, -99.184,
   '2x1 en tacos de suadero', 'Compra una orden y la segunda es gratis.', 'bogo', null, 80, null, null, '1613514785940-daed07799d9b', '1565299585323-38d6b0865b47'),
  ('Pizzería Lindavista', 'restaurant', 'Pizza al horno de leña.', 'Av. Montevideo 300, Lindavista', 'Ciudad de México', 'CDMX', '07300', 'MX', 19.49, -99.13,
   '20% en pizzas', 'Cualquier pizza entera.', 'percentage', 20, null, null, null, '1574071318508-1cdbab80d002', '1513104890138-7c749659a591'),
  ('Ramen Anzures', 'restaurant', 'Ramen y gyozas.', 'Leibnitz 100, Anzures', 'Ciudad de México', 'CDMX', '11590', 'MX', 19.429, -99.18,
   '20% en ramen', 'Cualquier ramen de la carta.', 'percentage', 20, null, null, null, '1569718212165-3a8278d5f624', '1517248135467-4c7edcad34c4'),
  ('Bistró Lomas', 'restaurant', 'Cocina de temporada en Lomas.', 'Paseo de la Reforma 2000, Lomas de Chapultepec', 'Ciudad de México', 'CDMX', '11000', 'MX', 19.423, -99.215,
   'Postre gratis con tu plato fuerte', 'Un postre de la casa con cualquier plato fuerte.', 'free_item', null, null, null, null, '1540189549336-e6e99c3679fe', '1555396273-367ea4eb4db5'),
  ('Burger Tacubaya', 'food_truck', 'Hamburguesas al carbón.', 'Av. Jalisco 100, Tacubaya', 'Ciudad de México', 'CDMX', '11870', 'MX', 19.403, -99.188,
   '20% en combos', 'Cualquier combo de hamburguesa.', 'percentage', 20, null, '12:00', '22:00', '1571091718767-18b5b1457add', '1568901346375-23c9450c58cd'),
  ('Coctelería Medellín', 'bar', 'Mezcalitas junto al Mercado Medellín.', 'Medellín 230, Roma Sur', 'Ciudad de México', 'CDMX', '06760', 'MX', 19.406, -99.163,
   '2x1 en mezcalitas', 'De 18 a 21 h: la segunda es gratis.', 'bogo', null, 120, '18:00', '21:00', '1536935338788-846bb9981813', '1470337458703-46ad1756a187'),
  ('Sushi Zona Rosa', 'restaurant', 'Sushi y rollos en la Zona Rosa.', 'Londres 100, Juárez', 'Ciudad de México', 'CDMX', '06600', 'MX', 19.425, -99.164,
   '25% en rollos', 'Cualquier rollo de la carta.', 'percentage', 25, null, null, null, '1617196034796-73dfa7b1fd56', '1579871494447-9811cf80d66c'),
  ('Poke Parque España', 'restaurant', 'Bowls frescos frente al parque.', 'Av. Sonora 20, Condesa', 'Ciudad de México', 'CDMX', '06140', 'MX', 19.417, -99.173,
   '20% en bowls', 'Cualquier bowl de la carta.', 'percentage', 20, null, null, null, '1546069901-ba9599a7e63c', '1512621776951-a57141f2eefd'),
  ('Crepas Coyoacán', 'cafe', 'Crepas dulces y saladas, waffles y café.', 'Carrillo Puerto 20, Coyoacán', 'Ciudad de México', 'CDMX', '04100', 'MX', 19.353, -99.16,
   '15% en crepas y waffles', 'Cualquier crepa o waffle.', 'percentage', 15, null, null, null, '1504754524776-8f4f37790ca0', '1554118811-1e0d58224f24'),
  ('Terraza Zócalo', 'bar', 'Terraza con vista a la Catedral.', '5 de Mayo 60, Centro', 'Ciudad de México', 'CDMX', '06000', 'MX', 19.433, -99.135,
   '20% en bebidas', 'De 13 a 20 h.', 'percentage', 20, null, '13:00', '20:00', '1514362545857-3bc16c4c7d1b', '1559339352-11d035aa65de'),
  ('Tacos Narvarte', 'restaurant', 'Tacos al pastor hasta tarde.', 'Eje Central 900, Narvarte', 'Ciudad de México', 'CDMX', '03020', 'MX', 19.396, -99.15,
   '2x1 en tacos al pastor', 'Compra una orden y la segunda es gratis.', 'bogo', null, 90, '18:00', '23:59', '1624300629298-e9de39c13be5', '1660180750968-4fbc84789a96'),
  ('Malteadas Insurgentes', 'cafe', 'Malteadas y postres.', 'Av. Insurgentes Sur 900, Ciudad de los Deportes', 'Ciudad de México', 'CDMX', '03710', 'MX', 19.383, -99.178,
   '2x1 en malteadas', 'Compra una malteada y la segunda es gratis.', 'bogo', null, 85, null, null, '1563805042-7684c019e1cb', '1501339847302-ac426a4a7cbb')
),
new_b as (
  insert into businesses (owner_id, name, description, category, address_line1, city, state, postal_code, country,
                          location, geofence_radius_meters, subscription_tier, is_verified, is_active,
                          cover_image_url, logo_url)
  select 'd3110000-0000-4000-8000-000000000002', name, descr || ' (demo)', category::business_category, addr,
         city, state, postal, country,
         st_setsrid(st_makepoint(lng, lat), 4326)::geography, 150, 'premium', true, true,
         'https://images.unsplash.com/photo-' || cover || '?auto=format&fit=crop&q=80&w=1200',
         'https://images.unsplash.com/photo-' || photo || '?auto=format&fit=crop&q=80&w=240&h=240'
  from b
  returning id, name
)
insert into promotions (business_id, title, description, discount_type, discount_value, original_price,
                        status, starts_at, ends_at, active_time_start, active_time_end, max_per_user, image_url)
select nb.id, b.p_title, b.p_desc, b.d_type, b.d_value, b.orig,
       'active', now() - interval '1 hour', now() + interval '90 days',
       b.t_start::time, b.t_end::time, 1,
       'https://images.unsplash.com/photo-' || b.photo || '?auto=format&fit=crop&q=80&w=1000'
from new_b nb join b on b.name = nb.name;

-- 4. A second deal at ten places in each city
with e(name, p_title, p_desc, d_type, d_value, orig, t_start, t_end, photo) as (
  values
  ('Arrocería La Albufera', 'Postre gratis con tu arroz', 'Un postre casero por mesa.', 'free_item', null, null, null, null, '1565958011703-44f9829ba187'),
  ('Café Russafa Lab', '2x1 en cold brew', 'De 15 a 19 h: el segundo es gratis.', 'bogo', null, null, '15:00', '19:00', '1461023058943-07fcbe16d735'),
  ('Tapes del Carme', '2x1 en copas de vino', 'De 20 a 23 h.', 'bogo', null, null, '20:00', '23:00', '1510812431401-41d2bd2722f3'),
  ('Pizzeria Turia', 'Postre gratis con dos pizzas', 'Un tiramisú con dos pizzas cualquiera.', 'free_item', null, null, null, null, '1513104890138-7c749659a591'),
  ('Brunch Benimaclet', '2x1 en tortitas', 'Compra una ración y la segunda es gratis.', 'bogo', null, null, '09:00', '13:00', '1504754524776-8f4f37790ca0'),
  ('Burger Ciutat de les Arts', '2x1 en hamburguesas', 'De 12 a 16 h.', 'bogo', null, null, '12:00', '16:00', '1571091718767-18b5b1457add'),
  ('Sushi Campanar', '15% en pedidos para llevar', 'En cualquier pedido para llevar.', 'percentage', 15, null, null, null, '1617196034796-73dfa7b1fd56'),
  ('Cervecería El Pilar', 'Tapa gratis con tu caña', 'Una tapa del día con cada caña.', 'free_item', null, null, '12:00', '15:00', '1555939594-58d7cb561ad1'),
  ('Gelateria Colón', '20% en batidos de helado', 'Cualquier batido.', 'percentage', 20, null, null, null, '1563805042-7684c019e1cb'),
  ('Taberna El Cabanyal', '2x1 en sangría', 'De 13 a 17 h: la segunda jarra es gratis.', 'bogo', null, null, '13:00', '17:00', '1536935338788-846bb9981813'),
  ('Café Roma Norte', '2x1 en cold brew', 'El segundo cold brew es gratis.', 'bogo', null, 65, null, null, '1461023058943-07fcbe16d735'),
  ('Taquería La Roma', 'Agua fresca gratis con tus tacos', 'Un agua fresca con cualquier orden.', 'free_item', null, null, null, null, '1565299585323-38d6b0865b47'),
  ('Mezcalería Amsterdam', '2x1 en mezcal', 'De 20 a 23 h: la segunda copa es gratis.', 'bogo', null, 150, '20:00', '23:00', '1470337458703-46ad1756a187'),
  ('Sushi Parque México', '2x1 en rollos', 'Compra un rollo y el segundo es gratis.', 'bogo', null, 180, null, null, '1579871494447-9811cf80d66c'),
  ('Pizzería Juárez', '20% en pizzas grandes', 'Cualquier pizza grande.', 'percentage', 20, null, null, null, '1574071318508-1cdbab80d002'),
  ('Café Coyoacán', '15% en pasteles', 'Cualquier rebanada de pastel.', 'percentage', 15, null, null, null, '1565958011703-44f9829ba187'),
  ('Cantina Centro', 'Botana gratis con tu bebida', 'Una botana con cada bebida.', 'free_item', null, null, '13:00', '17:00', '1555939594-58d7cb561ad1'),
  ('Brunch Narvarte', 'Jugo gratis con tu desayuno', 'Un jugo natural con cualquier desayuno.', 'free_item', null, null, '08:00', '12:00', '1488477181946-6428a0291777'),
  ('Asador Del Valle', '15% en cortes', 'Cualquier corte a la parrilla.', 'percentage', 15, null, null, null, '1558030006-450675393462'),
  ('Huevos & Co. Condesa', '2x1 en cafés', 'El segundo café es gratis.', 'bogo', null, 50, null, null, '1442512595331-e89e73853f31')
)
insert into promotions (business_id, title, description, discount_type, discount_value, original_price,
                        status, starts_at, ends_at, active_time_start, active_time_end, max_per_user, image_url)
select bz.id, e.p_title, e.p_desc, e.d_type, e.d_value, e.orig,
       'active', now() - interval '1 hour', now() + interval '90 days',
       e.t_start::time, e.t_end::time, 1,
       'https://images.unsplash.com/photo-' || e.photo || '?auto=format&fit=crop&q=80&w=1000'
from e join businesses bz on bz.name = e.name and bz.owner_id = 'd3110000-0000-4000-8000-000000000002';

commit;

-- Check: 105 deals (Valencia 50, CDMX 50, one each on the route)
select b.city, count(distinct b.id) as places, count(*) as deals
from promotions p join businesses b on b.id = p.business_id
where b.owner_id = 'd3110000-0000-4000-8000-000000000002'
group by b.city order by deals desc;

-- ─────────────────────────────────────────────────────────────────────────────
-- Optional, to test the QR flow with your own business account: move one demo
-- place to your account (put your sign-in email in place of the example).
-- Do this only for an account that does not have a business yet.
--
-- update businesses
--    set owner_id = (select id from auth.users where email = 'tu-correo@ejemplo.com')
--  where name = 'Café Russafa Lab' and owner_id = 'd3110000-0000-4000-8000-000000000002';
-- update profiles set role = 'business_owner'
--  where id = (select id from auth.users where email = 'tu-correo@ejemplo.com');
