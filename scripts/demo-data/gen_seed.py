# Generates supabase/seed_demo_spain_mexico.sql and places.json (the list the
# logo renderer uses). Run from the repo root:
#   python3 scripts/demo-data/gen_seed.py && node scripts/demo-data/logos.js
import json, os, re, unicodedata
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
LOGO_BASE = 'https://raw.githubusercontent.com/hweb25/promofy/main/supabase/demo-logos/'

def slug(name):
    s = unicodedata.normalize('NFKD', name).encode('ascii', 'ignore').decode().lower()
    return re.sub(r'[^a-z0-9]+', '-', s).strip('-')
P = {  # photo ids (all checked)
 'brunch':'1484723091739-30a097e8f929','latte2':'1495474472287-4d71bcdd2085','icecream':'1497034825429-c343d7c6a68f',
 'bowl':'1504674900247-0877df9cc836','coffee3':'1509042239860-f550ce710b93','wine':'1510812431401-41d2bd2722f3',
 'barroom':'1514933651103-005eec06c04b','seafood':'1515443961218-a51367888e4b','dining':'1517248135467-4c7edcad34c4',
 'cafeinside':'1525610553991-2bede1a236e2','steak':'1529692236671-f1f6cf9683ba','paella':'1534080564583-6be75777b70a',
 'ribs':'1544025162-d76694265947','burger2':'1550547660-d9450f859349','donuts':'1551024601-bec78aea704b',
 'cafebright':'1554118811-1e0d58224f24','restroom':'1555396273-367ea4eb4db5','seaterrace':'1559339352-11d035aa65de',
 'pizza':'1565299624946-b28f40a0ae38','beer':'1566633806327-68e152aaf26d','burger3':'1586190848861-99aa4a171e90',
 'tacos2':'1599974579688-8dbdd335c77f','steakfries':'1600891964092-4316c288032e','eggs':'1608039829572-78524f79c4c7',
 # from the Polanco seed
 'latte':'1541167760496-1628856ab772','cafecover':'1593443320739-77f74939d0da','tacos':'1582234372722-50d7ccc30ebd',
 'tacoscover':'1660180750968-4fbc84789a96','conchas':'1617859047277-9f47d2bd9696','bread':'1608198093002-ad4e005484ec',
 'cocktail':'1597241693839-07d7fb803af1','barcover':'1566417713940-fe7c737a9ef2','sushi':'1611143669185-af224c5e3252',
 'sushicover':'1553621042-f6e147245754','smoothie':'1703668956608-e2693e00754b','smoothiecover':'1627308594190-a057cd4bfac8',
 'pizza2':'1571997478779-2adcbbe9ab2f','pizzacover':'1579751626657-72bc17010498','burger':'1551782450-a2132b4ba21d',
 'burgercover':'1561758033-d89a9ad46330','cookies':'1558961363-fa8fdf82db35','cookiescover':'1499636136210-6f4ee915583e',
}
VLC = ('Valencia', 'Comunitat Valenciana', 'ES')
CDMX = ('Ciudad de México', 'CDMX', 'MX')
# name, category, description, address, (city,state,country), postal, lat, lng,
# title, deal text, type, value, original price, from, to, photo, cover
rows = [
 # ── Valencia (20) ──
 ('Arrocería La Albufera','restaurant','Paella valenciana a la leña frente al mar.','Carrer de Eugenia Viñes 150, El Cabanyal',VLC,'46011',39.4688,-0.3262,
  '20% en paella valenciana','En cualquier arroz para dos o más personas.','percentage',20,None,None,None,'paella','seaterrace'),
 ('Marisquería Malvarrosa','restaurant','Arroces y marisco del día.','Passeig Marítim de la Malva-rosa 22',VLC,'46011',39.4785,-0.3240,
  'Copa de cava gratis con tu arroz','Una copa por persona con cualquier arroz.','free_item',None,None,None,None,'seafood','seaterrace'),
 ('Café Russafa Lab','cafe','Café de especialidad en el corazón de Russafa.','Carrer de Sueca 30, Russafa',VLC,'46006',39.4620,-0.3742,
  '25% en cafés de especialidad','Cualquier café, cualquier tamaño.','percentage',25,None,None,None,'coffee3','cafeinside'),
 ('Forn de Sant Vicent','bakery','Horno de barrio: pan, cocas y bollería.','Carrer de Sant Vicent Màrtir 120',VLC,'46007',39.4665,-0.3795,
  '2x1 en croissants','Compra uno y el segundo es gratis, antes de las 11.','bogo',None,None,'07:00','11:00','cookies','bread'),
 ('Tapes del Carme','bar','Tapas y vinos en el barrio del Carmen.','Carrer de Cavallers 25, El Carme',VLC,'46001',39.4790,-0.3812,
  'Happy hour: 30% en tapas','Todos los días de 19 a 21 h.','percentage',30,None,'19:00','21:00','wine','barroom'),
 ('Bodega Mercat Central','bar','Vermut y conservas junto al Mercado Central.','Plaça del Mercat 10',VLC,'46001',39.4740,-0.3792,
  'Vermut gratis con tu tapa','Un vermut de grifo con cualquier tapa.','free_item',None,None,None,None,'beer','restroom'),
 ('Pizzeria Turia','restaurant','Pizza napolitana al horno de leña.','Carrer de Guillem de Castro 40',VLC,'46008',39.4795,-0.3880,
  '20% en pizzas','Cualquier pizza de la carta.','percentage',20,None,None,None,'pizza','pizzacover'),
 ('Brunch Benimaclet','cafe','Brunch todo el día en Benimaclet.','Carrer de Benimaclet 12',VLC,'46020',39.4868,-0.3598,
  '15% en brunch','Cualquier plato de brunch, todos los días.','percentage',15,None,None,None,'brunch','cafebright'),
 ('Gelateria Colón','cafe','Helado artesano hecho cada mañana.','Carrer de Colón 40',VLC,'46004',39.4697,-0.3709,
  '2x1 en helados','Compra un helado y el segundo es gratis.','bogo',None,None,None,None,'icecream','cafeinside'),
 ('Burger Ciutat de les Arts','restaurant','Hamburguesas smash junto a la Ciudad de las Artes.','Av. del Professor López Piñero 8',VLC,'46013',39.4560,-0.3512,
  '20% en menús de hamburguesa','Hamburguesa, patatas y bebida.','percentage',20,None,None,None,'burger2','burgercover'),
 ('Food Truck La Marina','food_truck','Bocatas y patatas en La Marina.','Moll de la Duana, La Marina',VLC,'46024',39.4610,-0.3270,
  'Patatas gratis con tu bocata','Una ración de patatas con cualquier bocata.','free_item',None,None,'12:00','22:00','burger','burgercover'),
 ('Sushi Campanar','restaurant','Sushi y poke bowls.','Av. de Pius XII 50, Campanar',VLC,'46015',39.4832,-0.3968,
  '25% en combinados de sushi','Cualquier combinado de la carta.','percentage',25,None,None,None,'sushi','sushicover'),
 ('Asador Gran Vía','restaurant','Carnes a la brasa en el Eixample.','Gran Via del Marqués del Túria 30',VLC,'46005',39.4672,-0.3688,
  'Postre gratis con tu carne','Un postre casero con cualquier carne a la brasa.','free_item',None,None,None,None,'steak','steakfries'),
 ('Cervecería El Pilar','bar','Cañas bien tiradas y montaditos.','Plaça del Pilar 5',VLC,'46001',39.4730,-0.3840,
  '2x1 en cañas','De 18 a 20 h: la segunda caña es gratis.','bogo',None,None,'18:00','20:00','beer','barroom'),
 ('Café Plaza de la Virgen','cafe','Desayunos frente a la Basílica.','Plaça de la Mare de Déu 4',VLC,'46001',39.4762,-0.3752,
  '20% en desayunos','Cualquier desayuno de 8 a 12 h.','percentage',20,None,'08:00','12:00','latte2','cafecover'),
 ('Pastelería Russafa','bakery','Tartas y dulces hechos en casa.','Carrer de Cadis 50, Russafa',VLC,'46006',39.4630,-0.3760,
  '15% en tartas','Tartas enteras y porciones.','percentage',15,None,None,None,'donuts','cookiescover'),
 ('Smoothies Jardí del Túria','cafe','Batidos y zumos para después de correr.','Passeig de l\'Albereda 10',VLC,'46010',39.4745,-0.3650,
  '25% en batidos','Cualquier batido o zumo natural.','percentage',25,None,None,None,'smoothie','smoothiecover'),
 ('Taberna El Cabanyal','restaurant','Cocina de mercado a dos calles de la playa.','Carrer de la Reina 90, El Cabanyal',VLC,'46011',39.4665,-0.3300,
  '10% en toda la carta','En mesa, de lunes a domingo.','percentage',10,None,None,None,'bowl','dining'),
 ('Food Truck Benimaclet','food_truck','Tacos mexicanos sobre ruedas.','Plaça de Benimaclet',VLC,'46020',39.4890,-0.3570,
  '2x1 en tacos','Compra una orden y la segunda es gratis.','bogo',None,None,'13:00','23:00','tacos2','tacoscover'),
 ('Horchatería Plaça Redona','cafe','Horchata de chufa y fartons.','Plaça Redona 8',VLC,'46001',39.4745,-0.3770,
  '2x1 en horchata','Dos horchatas al precio de una.','bogo',None,None,None,None,'icecream','cafebright'),
 # ── Valencia → France (5) ──
 ('Café Plaza Mayor Castelló','cafe','Café y bollería en el centro de Castellón.','Plaça Major 5',('Castellón de la Plana','Comunitat Valenciana','ES'),'12001',39.9860,-0.0373,
  '20% en café y bollería','Cualquier café con bollería.','percentage',20,None,None,None,'latte','cafecover'),
 ('Taberna del Serrallo','restaurant','Pescado del puerto de Tarragona.','Moll de Pescadors 20, El Serrallo',('Tarragona','Cataluña','ES'),'43004',41.1095,1.2430,
  'Copa de vino gratis con tu menú','Una copa con cualquier menú del día.','free_item',None,None,None,None,'seafood','restroom'),
 ('Tapes del Born','bar','Tapas y vermut en El Born.','Carrer de l\'Argenteria 40',('Barcelona','Cataluña','ES'),'08003',41.3840,2.1810,
  'Happy hour: 30% en tapas','Todos los días de 19 a 21 h.','percentage',30,None,'19:00','21:00','beer','barcover'),
 ('Gelats de l\'Onyar','cafe','Helado artesano junto al río Onyar.','Carrer de la Força 10',('Girona','Cataluña','ES'),'17004',41.9840,2.8240,
  '2x1 en helados','Compra un helado y el segundo es gratis.','bogo',None,None,None,None,'icecream','cafeinside'),
 ('Boulangerie du Castillet','bakery','Viennoiseries y pan de masa madre.','Place de Verdun 3',('Perpignan','Occitanie','FR'),'66000',42.7010,2.8940,
  '20% en viennoiseries','Croissants, pains au chocolat y más.','percentage',20,None,'07:00','12:00','cookies','bread'),
 # ── Ciudad de México (20) ──
 ('Café Roma Norte','cafe','Café de especialidad en la Roma.','Álvaro Obregón 120, Roma Norte',CDMX,'06700',19.4190,-99.1615,
  '20% en lattes','Cualquier latte, cualquier tamaño.','percentage',20,None,None,None,'latte','cafecover'),
 ('Taquería La Roma','restaurant','Tacos al pastor y de suadero.','Orizaba 90, Roma Norte',CDMX,'06700',19.4170,-99.1600,
  '2x1 en tacos al pastor','Compra una orden y la segunda es gratis.','bogo',None,90,None,None,'tacos','tacoscover'),
 ('Panadería Condesa','bakery','Conchas y pan dulce recién horneado.','Av. Tamaulipas 60, Condesa',CDMX,'06140',19.4125,-99.1740,
  '15% en pan dulce','En todo el pan dulce antes del mediodía.','percentage',15,None,'07:00','12:00','conchas','bread'),
 ('Mezcalería Amsterdam','bar','Mezcal y coctelería en la Condesa.','Av. Ámsterdam 200, Condesa',CDMX,'06100',19.4110,-99.1700,
  'Happy hour: 30% en cócteles','Todos los días de 18 a 21 h.','percentage',30,None,'18:00','21:00','cocktail','barcover'),
 ('Sushi Parque México','restaurant','Rollos, nigiri y bowls.','Av. México 150, Condesa',CDMX,'06100',19.4115,-99.1690,
  '$100 MXN de descuento','En consumos de más de $400 MXN.','fixed',100,400,None,None,'sushi','sushicover'),
 ('Pizzería Juárez','restaurant','Pizza a la leña por rebanada.','Havre 40, Juárez',CDMX,'06600',19.4265,-99.1590,
  'Bebida gratis con tu pizza','Un refresco o agua fresca con cualquier pizza entera.','free_item',None,None,None,None,'pizza2','pizzacover'),
 ('Burger Truck Reforma','food_truck','Hamburguesas junto a Reforma.','Río Lerma 50, Cuauhtémoc',CDMX,'06500',19.4280,-99.1630,
  '20% en combos','Cualquier combo de hamburguesa.','percentage',20,None,'12:00','22:00','burger','burgercover'),
 ('Café Coyoacán','cafe','Café de olla y capuchinos en Coyoacán.','Francisco Sosa 20, Coyoacán',CDMX,'04000',19.3500,-99.1625,
  '2x1 en capuchinos','El segundo capuchino es gratis.','bogo',None,60,None,None,'latte2','cafeinside'),
 ('Churrería Jardín Centenario','bakery','Churros recién hechos y chocolate.','Jardín Centenario 10, Coyoacán',CDMX,'04000',19.3495,-99.1640,
  '15% en churros y chocolate','Cualquier orden de churros.','percentage',15,None,None,None,'donuts','cookiescover'),
 ('Cantina Centro','bar','Cantina clásica en el Centro Histórico.','República de Uruguay 40, Centro',CDMX,'06000',19.4310,-99.1360,
  '2x1 en cervezas','De 17 a 20 h: la segunda cerveza es gratis.','bogo',None,55,'17:00','20:00','beer','barroom'),
 ('Fonda Madero','restaurant','Comida corrida y antojitos.','Francisco I. Madero 30, Centro',CDMX,'06000',19.4335,-99.1390,
  '10% en comida corrida','De lunes a sábado.','percentage',10,None,None,None,'bowl','dining'),
 ('Nieves Bellas Artes','cafe','Nieves y helados artesanales.','Av. Juárez 20, Centro',CDMX,'06050',19.4355,-99.1420,
  '2x1 en nieves','Compra una nieve y la segunda es gratis.','bogo',None,45,None,None,'icecream','cafebright'),
 ('Brunch Narvarte','cafe','Desayunos para empezar bien el día.','Av. Universidad 400, Narvarte',CDMX,'03020',19.3990,-99.1555,
  '15% en desayunos','De 8 a 13 h, todos los días.','percentage',15,None,'08:00','13:00','brunch','restroom'),
 ('Asador Del Valle','restaurant','Cortes a la parrilla.','Av. Insurgentes Sur 1000, Del Valle',CDMX,'03100',19.3880,-99.1690,
  'Postre gratis con tu corte','Un postre de la casa con cualquier corte.','free_item',None,None,None,None,'steak','steakfries'),
 ('Food Truck Parque Hundido','food_truck','Hamburguesas al carbón.','Av. Insurgentes Sur 1300, Extremadura',CDMX,'03740',19.3790,-99.1790,
  'Papas gratis con tu hamburguesa','Una orden de papas con cualquier hamburguesa.','free_item',None,None,'12:00','21:00','burger3','burgercover'),
 ('Smoothies Chapultepec','cafe','Smoothies y jugos verdes.','Av. Veracruz 30, Condesa',CDMX,'06140',19.4210,-99.1780,
  '25% en smoothies','Cualquier smoothie o jugo.','percentage',25,None,None,None,'smoothie','smoothiecover'),
 ('Vinos San Ángel','bar','Vinos mexicanos y tapas.','Plaza San Jacinto 15, San Ángel',CDMX,'01000',19.3455,-99.1895,
  '20% en botellas de vino','Cualquier botella para tomar aquí.','percentage',20,None,None,None,'wine','seaterrace'),
 ('Costillas Santa Fe','restaurant','Costillas BBQ y ahumados.','Av. Vasco de Quiroga 3800, Santa Fe',CDMX,'05348',19.3600,-99.2600,
  '20% en costillas','Cualquier orden de costillas.','percentage',20,None,None,None,'ribs','dining'),
 ('Galletas Roma Sur','bakery','Galletas y repostería para llevar.','Medellín 200, Roma Sur',CDMX,'06760',19.4060,-99.1600,
  '2x1 en galletas','Compra una galleta y la segunda es gratis.','bogo',None,45,None,None,'cookies','cookiescover'),
 ('Huevos & Co. Condesa','cafe','Chilaquiles, huevos y café.','Michoacán 70, Condesa',CDMX,'06140',19.4140,-99.1770,
  '20% en chilaquiles y huevos','En todos los desayunos.','percentage',20,None,None,None,'eggs','coffee3'),
]

P.update({
 'tablespread':'1424847651672-bf20a4b0982b','pourover':'1442512595331-e89e73853f31','cafebar':'1453614512568-c4024d13c247',
 'icedlatte':'1461023058943-07fcbe16d735','whisky':'1470337458703-46ad1756a187','platter':'1476224203421-9ac39bcb3327',
 'yogurt':'1488477181946-6428a0291777','cafesign':'1501339847302-ac426a4a7cbb','cones':'1501443762994-82bd5dace89a',
 'brunch2':'1504754524776-8f4f37790ca0','sourdough':'1509440159596-0249088772ff','veggiebowl':'1512621776951-a57141f2eefd',
 'pizza3':'1513104890138-7c749659a591','cocktail2':'1514362545857-3bc16c4c7d1b','cocktail3':'1536935338788-846bb9981813',
 'salad':'1540189549336-e6e99c3679fe','poke':'1546069901-ba9599a7e63c','grainbowl':'1547592180-85f173990554',
 'chef':'1551218808-94e220e084d2','croissant':'1555507036-ab1f4038808a','skewers':'1555939594-58d7cb561ad1',
 'steak2':'1558030006-450675393462','curry':'1559847844-5315695dadae','spaghetti':'1563379926898-05f4575a45d8',
 'shake':'1563805042-7684c019e1cb','tacos3':'1565299585323-38d6b0865b47','cake':'1565958011703-44f9829ba187',
 'burger4':'1568901346375-23c9450c58cd','ramen':'1569718212165-3a8278d5f624','burger5':'1571091718767-18b5b1457add',
 'pizza4':'1574071318508-1cdbab80d002','sushi2':'1579871494447-9811cf80d66c','tacos4':'1613514785940-daed07799d9b',
 'sushi3':'1617196034796-73dfa7b1fd56','penne':'1621996346565-e3dbc646d9a9','tacos5':'1624300629298-e9de39c13be5',
})

rows += [
 # ── Valencia, more neighbourhoods (20) ──
 ('Bocatería Patraix','restaurant','Bocadillos calientes y almuerzo valenciano.','Carrer de Patraix 20',VLC,'46018',39.4600,-0.3940,
  '2x1 en bocadillos','Compra un bocadillo y el segundo es gratis.','bogo',None,None,'09:00','13:00','platter','tablespread'),
 ('Café Mestalla','cafe','Café y tostadas junto a Mestalla.','Av. de Suècia 15',VLC,'46010',39.4745,-0.3580,
  '20% en café y tostada','Cualquier desayuno de 8 a 12 h.','percentage',20,None,'08:00','12:00','icedlatte','cafebar'),
 ('Poke Algirós','restaurant','Poke bowls con pescado fresco.','Av. del Port 120',VLC,'46022',39.4700,-0.3510,
  '25% en poke bowls','Cualquier bowl de la carta.','percentage',25,None,None,None,'poke','veggiebowl'),
 ('Cócteles Blasco Ibáñez','bar','Coctelería de autor.','Av. de Blasco Ibáñez 40',VLC,'46021',39.4790,-0.3560,
  '2x1 en cócteles','De 19 a 22 h: el segundo cóctel es gratis.','bogo',None,None,'19:00','22:00','cocktail2','whisky'),
 ('Panadería El Botànic','bakery','Pan de masa madre y bollería.','Carrer de Quart 60',VLC,'46008',39.4765,-0.3870,
  '15% en pan de masa madre','Todas las hogazas y barras.','percentage',15,None,None,None,'sourdough','croissant'),
 ('Tasca Torres de Serranos','bar','Tapas de siempre junto a las Torres.','Plaça dels Furs 3',VLC,'46003',39.4800,-0.3765,
  'Tapa gratis con tu bebida','Una tapa del día con cada bebida.','free_item',None,None,'12:00','16:00','skewers','chef'),
 ('Pastelería Malilla','bakery','Pasteles y tartas por encargo.','Carrer de Malilla 30',VLC,'46026',39.4500,-0.3770,
  '2x1 en pasteles','Compra un pastel individual y el segundo es gratis.','bogo',None,None,None,None,'cake','cookiescover'),
 ('Arrocería La Llotja','restaurant','Arroces en el centro histórico.','Carrer de la Llotja 4',VLC,'46001',39.4745,-0.3785,
  '15% en arroces','Cualquier arroz de la carta, mínimo dos personas.','percentage',15,None,None,None,'paella','restroom'),
 ('Chiringuito Nazaret','bar','Bebidas frías con vistas al puerto.','Carrer del Mar de Nazaret 2',VLC,'46024',39.4500,-0.3350,
  '20% en bebidas','Cervezas, refrescos y zumos.','percentage',20,None,'12:00','20:00','beer','seaterrace'),
 ('Ramen Burjassot','restaurant','Ramen casero y gyozas.','Carrer de Mariano Benlliure 10, Burjassot',VLC,'46100',39.5090,-0.4140,
  '20% en ramen','Cualquier ramen de la carta.','percentage',20,None,None,None,'ramen','tablespread'),
 ('Café Torrefiel','cafe','Café de barrio con bollería casera.','Carrer de Torrefiel 12',VLC,'46019',39.4930,-0.3780,
  '2x1 en cafés con leche','De 8 a 11 h: el segundo café es gratis.','bogo',None,None,'08:00','11:00','pourover','cafesign'),
 ('Pasta Fresca Arrancapins','restaurant','Pasta fresca hecha cada día.','Carrer de Sant Francesc de Borja 15',VLC,'46007',39.4640,-0.3880,
  '20% en pasta fresca','Cualquier plato de pasta.','percentage',20,None,None,None,'penne','spaghetti'),
 ('Heladería La Petxina','cafe','Helados artesanos y granizados.','Passeig de la Petxina 5',VLC,'46008',39.4740,-0.3960,
  '2x1 en tarrinas','Compra una tarrina y la segunda es gratis.','bogo',None,None,None,None,'cones','shake'),
 ('Taquería Russafa','restaurant','Tacos de la Ciudad de México en Russafa.','Carrer del Literat Azorín 8',VLC,'46006',39.4600,-0.3730,
  '2x1 en tacos','Compra una orden y la segunda es gratis.','bogo',None,None,'13:00','23:00','tacos3','tacos4'),
 ('Brunch Port Saplaya','cafe','Brunch frente al mar en Port Saplaya.','Passeig de Port Saplaya 3, Alboraia',VLC,'46120',39.5050,-0.3270,
  '15% en brunch','Cualquier plato de brunch.','percentage',15,None,None,None,'brunch2','seaterrace'),
 ('Hamburguesería Ayora','restaurant','Hamburguesas de vaca madurada.','Carrer de Ibiza 20, Ayora',VLC,'46022',39.4690,-0.3420,
  'Bebida gratis con tu hamburguesa','Un refresco o caña con cualquier hamburguesa.','free_item',None,None,None,None,'burger4','burger5'),
 ('Pizzería Jesús','restaurant','Pizza al corte y para llevar.','Carrer de Sant Vicent Màrtir 250',VLC,'46017',39.4590,-0.3870,
  '2x1 en pizzas medianas','Compra una pizza mediana y la segunda es gratis.','bogo',None,None,'19:00','23:00','pizza4','pizza3'),
 ('Juice Bar Orriols','cafe','Zumos, yogures y fruta fresca.','Carrer de Sant Vicent de Paül 20',VLC,'46019',39.4950,-0.3680,
  '25% en zumos y yogures','Cualquier zumo natural o yogur.','percentage',25,None,None,None,'yogurt','smoothiecover'),
 ('Sushi Tarongers','restaurant','Sushi para llevar junto al campus.','Av. dels Tarongers 4',VLC,'46022',39.4780,-0.3420,
  '20% en sushi para llevar','En pedidos para llevar.','percentage',20,None,None,None,'sushi3','sushi2'),
 ('Café Plaza del Ayuntamiento','cafe','Café y croissants en la plaza.','Plaça de l\'Ajuntament 10',VLC,'46002',39.4697,-0.3768,
  '15% en café y pastelería','Cualquier café con pastelería.','percentage',15,None,None,None,'croissant','cafecover'),
 # ── Ciudad de México, more neighbourhoods (20) ──
 ('Café Kiosco Morisco','cafe','Café frente al Kiosco Morisco.','Dr. Atl 150, Santa María la Ribera',CDMX,'06400',19.4520,-99.1600,
  '20% en cafés','Cualquier café, cualquier tamaño.','percentage',20,None,None,None,'pourover','cafebar'),
 ('Fonda San Rafael','restaurant','Comida casera de mercado.','Sadi Carnot 40, San Rafael',CDMX,'06470',19.4400,-99.1610,
  '10% en comida corrida','De lunes a sábado.','percentage',10,None,'13:00','17:00','grainbowl','tablespread'),
 ('Tortas Tlatelolco','restaurant','Tortas gigantes y aguas frescas.','Av. Ricardo Flores Magón 50, Tlatelolco',CDMX,'06900',19.4510,-99.1370,
  '2x1 en tortas','Compra una torta y la segunda es gratis.','bogo',None,70,None,None,'platter','chef'),
 ('Mariscos Escandón','restaurant','Cocteles de camarón y tostadas.','Progreso 60, Escandón',CDMX,'11800',19.4040,-99.1790,
  '15% en mariscos','En toda la carta de mariscos.','percentage',15,None,None,None,'seafood','restroom'),
 ('Pasta Nápoles','restaurant','Pasta fresca y vino de la casa.','Pensilvania 100, Nápoles',CDMX,'03810',19.3930,-99.1760,
  '20% en pastas','Cualquier pasta de la carta.','percentage',20,None,None,None,'penne','spaghetti'),
 ('Panadería Mixcoac','bakery','Pan de masa madre y conchas.','Augusto Rodín 50, Mixcoac',CDMX,'03910',19.3750,-99.1870,
  '15% en pan de masa madre','Todas las hogazas.','percentage',15,None,None,None,'sourdough','croissant'),
 ('Café Tlalpan','cafe','Café de olla en el centro de Tlalpan.','Plaza de la Constitución 5, Tlalpan',CDMX,'14000',19.2900,-99.1700,
  '2x1 en café de olla','El segundo café es gratis.','bogo',None,40,None,None,'icedlatte','cafesign'),
 ('Nieves Santa Catarina','cafe','Nieves artesanales en Coyoacán.','Plaza Santa Catarina 8, Coyoacán',CDMX,'04010',19.3460,-99.1700,
  '2x1 en nieves','Compra una nieve y la segunda es gratis.','bogo',None,45,None,None,'cones','shake'),
 ('Tacos Azcapotzalco','restaurant','Tacos de suadero y tripa.','Av. Azcapotzalco 500, Azcapotzalco',CDMX,'02000',19.4840,-99.1840,
  '2x1 en tacos de suadero','Compra una orden y la segunda es gratis.','bogo',None,80,None,None,'tacos4','tacos3'),
 ('Pizzería Lindavista','restaurant','Pizza al horno de leña.','Av. Montevideo 300, Lindavista',CDMX,'07300',19.4900,-99.1300,
  '20% en pizzas','Cualquier pizza entera.','percentage',20,None,None,None,'pizza4','pizza3'),
 ('Ramen Anzures','restaurant','Ramen y gyozas.','Leibnitz 100, Anzures',CDMX,'11590',19.4290,-99.1800,
  '20% en ramen','Cualquier ramen de la carta.','percentage',20,None,None,None,'ramen','dining'),
 ('Bistró Lomas','restaurant','Cocina de temporada en Lomas.','Paseo de la Reforma 2000, Lomas de Chapultepec',CDMX,'11000',19.4230,-99.2150,
  'Postre gratis con tu plato fuerte','Un postre de la casa con cualquier plato fuerte.','free_item',None,None,None,None,'salad','restroom'),
 ('Burger Tacubaya','food_truck','Hamburguesas al carbón.','Av. Jalisco 100, Tacubaya',CDMX,'11870',19.4030,-99.1880,
  '20% en combos','Cualquier combo de hamburguesa.','percentage',20,None,'12:00','22:00','burger5','burger4'),
 ('Coctelería Medellín','bar','Mezcalitas junto al Mercado Medellín.','Medellín 230, Roma Sur',CDMX,'06760',19.4060,-99.1630,
  '2x1 en mezcalitas','De 18 a 21 h: la segunda es gratis.','bogo',None,120,'18:00','21:00','cocktail3','whisky'),
 ('Sushi Zona Rosa','restaurant','Sushi y rollos en la Zona Rosa.','Londres 100, Juárez',CDMX,'06600',19.4250,-99.1640,
  '25% en rollos','Cualquier rollo de la carta.','percentage',25,None,None,None,'sushi3','sushi2'),
 ('Poke Parque España','restaurant','Bowls frescos frente al parque.','Av. Sonora 20, Condesa',CDMX,'06140',19.4170,-99.1730,
  '20% en bowls','Cualquier bowl de la carta.','percentage',20,None,None,None,'poke','veggiebowl'),
 ('Crepas Coyoacán','cafe','Crepas dulces y saladas, waffles y café.','Carrillo Puerto 20, Coyoacán',CDMX,'04100',19.3530,-99.1600,
  '15% en crepas y waffles','Cualquier crepa o waffle.','percentage',15,None,None,None,'brunch2','cafebright'),
 ('Terraza Zócalo','bar','Terraza con vista a la Catedral.','5 de Mayo 60, Centro',CDMX,'06000',19.4330,-99.1350,
  '20% en bebidas','De 13 a 20 h.','percentage',20,None,'13:00','20:00','cocktail2','seaterrace'),
 ('Tacos Narvarte','restaurant','Tacos al pastor hasta tarde.','Eje Central 900, Narvarte',CDMX,'03020',19.3960,-99.1500,
  '2x1 en tacos al pastor','Compra una orden y la segunda es gratis.','bogo',None,90,'18:00','23:59','tacos5','tacoscover'),
 ('Malteadas Insurgentes','cafe','Malteadas y postres.','Av. Insurgentes Sur 900, Ciudad de los Deportes',CDMX,'03710',19.3830,-99.1780,
  '2x1 en malteadas','Compra una malteada y la segunda es gratis.','bogo',None,85,None,None,'shake','cafesign'),
]

# A second deal at ten places in each city.
extras = [
 ('Arrocería La Albufera','Postre gratis con tu arroz','Un postre casero por mesa.','free_item',None,None,None,None,'cake'),
 ('Café Russafa Lab','2x1 en cold brew','De 15 a 19 h: el segundo es gratis.','bogo',None,None,'15:00','19:00','icedlatte'),
 ('Tapes del Carme','2x1 en copas de vino','De 20 a 23 h.','bogo',None,None,'20:00','23:00','wine'),
 ('Pizzeria Turia','Postre gratis con dos pizzas','Un tiramisú con dos pizzas cualquiera.','free_item',None,None,None,None,'pizza3'),
 ('Brunch Benimaclet','2x1 en tortitas','Compra una ración y la segunda es gratis.','bogo',None,None,'09:00','13:00','brunch2'),
 ('Burger Ciutat de les Arts','2x1 en hamburguesas','De 12 a 16 h.','bogo',None,None,'12:00','16:00','burger5'),
 ('Sushi Campanar','15% en pedidos para llevar','En cualquier pedido para llevar.','percentage',15,None,None,None,'sushi3'),
 ('Cervecería El Pilar','Tapa gratis con tu caña','Una tapa del día con cada caña.','free_item',None,None,'12:00','15:00','skewers'),
 ('Gelateria Colón','20% en batidos de helado','Cualquier batido.','percentage',20,None,None,None,'shake'),
 ('Taberna El Cabanyal','2x1 en sangría','De 13 a 17 h: la segunda jarra es gratis.','bogo',None,None,'13:00','17:00','cocktail3'),
 ('Café Roma Norte','2x1 en cold brew','El segundo cold brew es gratis.','bogo',None,65,None,None,'icedlatte'),
 ('Taquería La Roma','Agua fresca gratis con tus tacos','Un agua fresca con cualquier orden.','free_item',None,None,None,None,'tacos3'),
 ('Mezcalería Amsterdam','2x1 en mezcal','De 20 a 23 h: la segunda copa es gratis.','bogo',None,150,'20:00','23:00','whisky'),
 ('Sushi Parque México','2x1 en rollos','Compra un rollo y el segundo es gratis.','bogo',None,180,None,None,'sushi2'),
 ('Pizzería Juárez','20% en pizzas grandes','Cualquier pizza grande.','percentage',20,None,None,None,'pizza4'),
 ('Café Coyoacán','15% en pasteles','Cualquier rebanada de pastel.','percentage',15,None,None,None,'cake'),
 ('Cantina Centro','Botana gratis con tu bebida','Una botana con cada bebida.','free_item',None,None,'13:00','17:00','skewers'),
 ('Brunch Narvarte','Jugo gratis con tu desayuno','Un jugo natural con cualquier desayuno.','free_item',None,None,'08:00','12:00','yogurt'),
 ('Asador Del Valle','15% en cortes','Cualquier corte a la parrilla.','percentage',15,None,None,None,'steak2'),
 ('Huevos & Co. Condesa','2x1 en cafés','El segundo café es gratis.','bogo',None,50,None,None,'pourover'),
]
names = {r[0] for r in rows}
assert all(e[0] in names for e in extras), [e[0] for e in extras if e[0] not in names]

assert len(rows) == 85, len(rows)
assert len({r[0] for r in rows}) == 85
def q(v):
    if v is None: return 'null'
    if isinstance(v,(int,float)): return str(v)
    return "'" + v.replace("'", "''") + "'"
vals = []
for r in rows:
    (name,cat,desc,addr,(city,state,country),postal,lat,lng,title,deal,dtype,dval,orig,t1,t2,photo,cover) = r
    vals.append('  (' + ', '.join(q(x) for x in [name,cat,desc,addr,city,state,postal,country]) + f', {lat}, {lng},\n   '
                + ', '.join(q(x) for x in [title,deal,dtype,dval,orig,t1,t2,P[photo],P[cover],slug(name)]) + ')')

# ── Ten more places: two per category, one in each city, with opening hours
# and two different kinds of coupon each. All fictional.
WEEKDAYS = '{monday,tuesday,wednesday,thursday,friday}'
def hours(open_, close, days=('monday','tuesday','wednesday','thursday','friday','saturday','sunday'), closed=()):
    return {d: ({'open': open_, 'close': close} if d not in closed else {'closed': True})
            for d in ('monday','tuesday','wednesday','thursday','friday','saturday','sunday')}
# name, category, description, address, (city,state,country), postal, lat, lng, radius, hours, cover photo,
# [(title, description, type, value, original price, from, to, days, max total, max per user, photo), ...]
new_places = [
 ('Fogó de Russafa','restaurant','Cocina de mercado valenciana: arroces al mediodía y brasa por la noche.',
  'Carrer de Puerto Rico 20, Russafa',VLC,'46006',39.4604,-0.3741,150,hours('13:00','23:30',closed=('monday',)),'restroom',
  [('Menú 13,90 €','Primero, segundo, postre y bebida. De martes a viernes al mediodía.','custom',None,None,'13:00','16:00','{tuesday,wednesday,thursday,friday}',None,1,'platter'),
   ('Copa de vino gratis en la cena','Una copa de vino de la casa por persona con cualquier cena.','free_item',None,None,'20:00','23:00','{friday,saturday}',None,2,'wine')]),
 ('Vermut & Gilda Botànic','bar','Vermut de grifo, gildas y conservas junto al Jardí Botànic.',
  'Carrer de Quart 90, Extramurs',VLC,'46008',39.4760,-0.3880,200,hours('12:00','00:00',closed=('monday',)),'barroom',
  [('2x1 en vermut','La segunda copa de vermut es gratis. Solo 60 cupones.','bogo',None,None,'12:00','15:00','{friday,saturday,sunday}',60,1,'beer'),
   ('25% en gildas y conservas','Cualquier tapa fría de la barra, de lunes a jueves.','percentage',25,None,None,None,'{tuesday,wednesday,thursday}',None,1,'skewers')]),
 ('Torrats Cafè','cafe','Tostadores de café de especialidad en el Eixample.',
  'Carrer de Ciscar 30, Eixample',VLC,'46005',39.4645,-0.3700,150,hours('08:00','19:00',closed=('sunday',)),'cafebar',
  [('Croissant gratis con tu café','Un croissant de mantequilla con cualquier café, por la mañana.','free_item',None,None,'08:00','11:00',WEEKDAYS,None,1,'croissant'),
   ('15% en café en grano','Bolsas de 250 g y 1 kg para llevar a casa. Solo 40 cupones.','percentage',15,None,None,None,None,40,1,'pourover')]),
 ('Fleca Mestalla','bakery','Pan de masa madre, cocas y bollería de horno de leña.',
  'Avinguda de Suècia 20, Mestalla',VLC,'46010',39.4735,-0.3590,120,hours('07:00','20:30',closed=('sunday',)),'sourdough',
  [('Desayuno 3,50 €','Café con leche y tostada con tomate y aceite.','custom',None,None,'07:00','11:00',WEEKDAYS,None,1,'bread'),
   ('2x1 en coca de llanda','Por la tarde, la segunda porción es gratis. Solo 50 cupones.','bogo',None,None,'17:00','20:30',None,50,2,'cake')]),
 ('Bravas sobre Ruedas','food_truck','Patatas bravas, bocadillos y cerveza fría en el Jardí del Túria.',
  'Jardí del Túria, junto al Pont de l\'Exposició',VLC,'46010',39.4730,-0.3660,250,hours('12:00','23:00',closed=('monday','tuesday')),'burgercover',
  [('Bravas gratis con 2 bocadillos','Una ración de bravas con dos bocadillos cualquiera.','free_item',None,None,None,None,None,None,1,'steakfries'),
   ('20% por la noche','En todo el pedido a partir de las 19 h.','percentage',20,None,'19:00','23:00','{thursday,friday,saturday,sunday}',None,1,'skewers')]),
 ('Comedor Tlacoquemécatl','restaurant','Comida corrida casera frente al parque Tlacoquemécatl.',
  'Adolfo Prieto 1500, Del Valle',CDMX,'03100',19.3735,-99.1700,150,hours('08:00','18:00',closed=('sunday',)),'dining',
  [('Comida corrida $129','Sopa, guisado, agua del día y postre. De lunes a viernes.','custom',None,None,'13:00','17:00',WEEKDAYS,None,1,'bowl'),
   ('$50 menos en tu cuenta','En consumos desde $300 MXN.','fixed',50,300,None,None,None,None,1,'curry')]),
 ('Pulquería La Sirena','bar','Pulques curados y botanas junto al Kiosco Morisco.',
  'Dr. Atl 150, Santa María la Ribera',CDMX,'06400',19.4485,-99.1580,200,hours('13:00','23:00',closed=('monday',)),'barcover',
  [('2x1 en curados','El segundo curado de la casa es gratis. Solo 80 cupones.','bogo',None,None,'18:00','22:00','{thursday,friday,saturday}',80,1,'cocktail2'),
   ('Botana gratis con tu jarra','Unas tostadas de la casa con cualquier jarra de pulque.','free_item',None,None,'13:00','18:00',None,None,1,'tacos4')]),
 ('Café Tostado Escandón','cafe','Café de Veracruz y Chiapas, tostado cada semana.',
  'Progreso 50, Escandón',CDMX,'11800',19.4040,-99.1790,150,hours('07:30','20:00'),'cafesign',
  [('20% en métodos','V60, Chemex o prensa francesa, cualquier origen.','percentage',20,None,None,None,None,None,1,'pourover'),
   ('$30 menos en bebidas frías','En cualquier bebida fría, por la tarde.','fixed',30,None,'15:00','20:00',None,None,2,'icedlatte')]),
 ('Panadería La Espiga de Portales','bakery','Pan dulce y bolillo recién salido del horno.',
  'Av. Santa Cruz 150, Portales',CDMX,'03300',19.3690,-99.1480,120,hours('06:30','21:30'),'bread',
  [('2x1 en conchas','En la horneada de la tarde, la segunda concha es gratis. Solo 100 cupones.','bogo',None,None,'18:00','21:30',None,100,2,'conchas'),
   ('$20 menos en tu bolsa de pan','En compras desde $120 MXN.','fixed',20,120,None,None,None,None,1,'sourdough')]),
 ('Tlayudas Rodantes','food_truck','Tlayudas oaxaqueñas al carbón y aguas frescas.',
  'Av. Universidad 1000, Santa Cruz Atoyac',CDMX,'03310',19.3700,-99.1650,250,hours('13:00','23:00',closed=('monday',)),'tacoscover',
  [('Tlayuda + agua $99','Tlayuda de tasajo o vegetariana con agua fresca.','custom',None,None,None,None,None,None,1,'tacos4'),
   ('15% después de las 20 h','En todo el pedido, de jueves a domingo.','percentage',15,None,'20:00','23:00','{thursday,friday,saturday,sunday}',None,1,'tacos5')]),
]
assert len(new_places) == 10 and not ({n[0] for n in new_places} & {r[0] for r in rows})
from collections import Counter
assert Counter(n[1] for n in new_places) == {'restaurant':2,'bar':2,'cafe':2,'bakery':2,'food_truck':2}
for n in new_places:
    for d in n[11]:
        assert d[10] in P, d[10]
    assert n[10] in P, n[10]

nvals, dvals = [], []
for (name,cat,desc,addr,(city,state,country),postal,lat,lng,radius,hrs,cover,deals) in new_places:
    nvals.append('  (' + ', '.join(q(x) for x in [name,cat,desc,addr,city,state,postal,country]) + f', {lat}, {lng}, {radius},\n   '
                 + ', '.join(q(x) for x in [json.dumps(hrs, ensure_ascii=False), P[cover], slug(name)]) + ')')
    for (t,d,dt,dv,orig,t1,t2,days,mt,mu,ph) in deals:
        dvals.append('  (' + ', '.join(q(x) for x in [name,t,d,dt,dv,orig,t1,t2,days,mt,mu,P[ph]]) + ')')

# Everything the logo renderer needs, including the Polanco places from seed_demo_polanco.sql.
POLANCO = [('Café Lincoln','cafe'),('Taquería Masaryk','restaurant'),('Panadería Arquímedes','bakery'),('Bar Horacio','bar'),
           ('Sushi Homero','restaurant'),('Smoothie Bar Lago Alberto','cafe'),('Pizzería Granada','restaurant'),
           ('Food Truck Ejército','food_truck'),('Repostería Parques','bakery')]
places = ([{'name': r[0], 'category': r[1], 'city': r[4][0], 'slug': slug(r[0])} for r in rows]
          + [{'name': n[0], 'category': n[1], 'city': n[4][0], 'slug': slug(n[0])} for n in new_places]
          + [{'name': n, 'category': c, 'city': 'Ciudad de México', 'slug': slug(n)} for n, c in POLANCO])
# ── 100 more promotions around Polanco (scripts/demo-data/polanco_100.py),
# in their own file and under their own placeholder owner.
from polanco_100 import PLACES as POLANCO_100
from collections import Counter as _C
assert len(POLANCO_100) == 50 and all(len(x[10]) == 2 for x in POLANCO_100)
_known = {p['name'] for p in places}
assert not ({x[0] for x in POLANCO_100} & _known), 'name clash'
for x in POLANCO_100:
    assert x[9] in P, x[9]
    for d in x[10]:
        assert d[10] in P, d[10]
        assert d[2] in ('percentage', 'fixed', 'bogo', 'free_item', 'custom')
        assert (d[3] is not None) == (d[2] in ('percentage', 'fixed')), d[0]
places += [{'name': x[0], 'category': x[1], 'city': 'Ciudad de México', 'slug': slug(x[0])} for x in POLANCO_100]
OWNER3 = 'd3110000-0000-4000-8000-000000000003'
pv, pd = [], []
for (name, cat, desc, addr, postal, lat, lng, radius, hrs, cover, deals) in POLANCO_100:
    pv.append('  (' + ', '.join(q(x) for x in [name, cat, desc, addr, postal]) + f', {lat}, {lng}, {radius},\n   '
              + ', '.join(q(x) for x in [json.dumps(hrs, ensure_ascii=False), P[cover], slug(name)]) + ')')
    for (t, d, dt, dv, orig, t1, t2, days, mt, mu, ph) in deals:
        pd.append('  (' + ', '.join(q(x) for x in [name, t, d, dt, dv, orig, t1, t2, days, mt, mu, P[ph]]) + ')')
_types = _C(d[2] for x in POLANCO_100 for d in x[10])
polanco_sql = f"""-- Promofy demo: 50 more places around Polanco, Mexico City (Polanco,
-- Granada and Nuevo Polanco) with two coupons each: 100 promotions
-- ({', '.join(f'{n} {t}' for t, n in _types.most_common())}),
-- some limited to certain days, hours or a number of coupons. Every place has
-- its own logo (supabase/demo-logos).
-- Generated by scripts/demo-data/gen_seed.py from polanco_100.py; edit those.
-- All businesses are fictional ("demo" in the description) and belong to one
-- placeholder owner with no password (nobody can sign in as it).
-- Run in Supabase → SQL Editor. Safe to run more than once. Works on its own,
-- next to seed_demo_polanco.sql and seed_demo_spain_mexico.sql.
-- To remove everything later:
--   delete from auth.users where id = '{OWNER3}';

begin;

-- 1. Placeholder owner (the signup trigger creates its profile)
insert into auth.users (instance_id, id, aud, role, email, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values ('00000000-0000-0000-0000-000000000000', '{OWNER3}',
        'authenticated', 'authenticated', 'demo-places-3@promofy.invalid',
        '{{"provider":"email","providers":["email"]}}',
        '{{"full_name":"Promofy Demo","role":"business_owner"}}', now(), now())
on conflict (id) do nothing;

insert into profiles (id, full_name, role)
values ('{OWNER3}', 'Promofy Demo', 'business_owner')
on conflict (id) do nothing;

-- 2. Start clean (re-running replaces these demo places)
delete from businesses where owner_id = '{OWNER3}';

-- 3. The places
with nb(name, category, descr, addr, postal, lat, lng, radius, hours, cover, logo) as (
  values
{',\n'.join(pv)}
)
insert into businesses (owner_id, name, description, category, address_line1, city, state, postal_code, country,
                        location, geofence_radius_meters, operating_hours, subscription_tier, is_verified, is_active,
                        cover_image_url, logo_url)
select '{OWNER3}', name, descr || ' (demo)', category::business_category, addr,
       'Ciudad de México', 'CDMX', postal, 'MX',
       st_setsrid(st_makepoint(lng, lat), 4326)::geography, radius, hours::jsonb, 'premium', true, true,
       'https://images.unsplash.com/photo-' || cover || '?auto=format&fit=crop&q=80&w=1200',
       '{LOGO_BASE}' || logo || '.png'
from nb;

-- 4. Their 100 coupons
with d(name, p_title, p_desc, d_type, d_value, orig, t_start, t_end, days, max_total, max_user, photo) as (
  values
{',\n'.join(pd)}
)
insert into promotions (business_id, title, description, discount_type, discount_value, original_price,
                        status, starts_at, ends_at, active_days, active_time_start, active_time_end,
                        max_total_redemptions, max_per_user, image_url)
select bz.id, d.p_title, d.p_desc, d.d_type, d.d_value, d.orig,
       'active', now() - interval '1 hour', now() + interval '90 days',
       coalesce(d.days, '{{monday,tuesday,wednesday,thursday,friday,saturday,sunday}}')::day_of_week[],
       d.t_start::time, d.t_end::time, d.max_total, d.max_user,
       'https://images.unsplash.com/photo-' || d.photo || '?auto=format&fit=crop&q=80&w=1000'
from d join businesses bz on bz.name = d.name and bz.owner_id = '{OWNER3}';

commit;

-- Check: 50 places, 100 promotions
select count(distinct b.id) as places, count(p.id) as promotions
from businesses b left join promotions p on p.business_id = b.id
where b.owner_id = '{OWNER3}';
"""
open(os.path.join(ROOT, 'supabase', 'seed_demo_polanco_100.sql'), 'w').write(polanco_sql)

# ── 100 more promotions around Valencia (scripts/demo-data/valencia_100.py),
# in their own file and under their own placeholder owner.
from valencia_100 import PLACES as VALENCIA_100
assert len(VALENCIA_100) == 50 and all(len(x[10]) == 2 for x in VALENCIA_100)
_known = {p['name'] for p in places}
assert not ({x[0] for x in VALENCIA_100} & _known), 'name clash'
for x in VALENCIA_100:
    assert x[9] in P, x[9]
    for d in x[10]:
        assert d[10] in P, d[10]
        assert d[2] in ('percentage', 'fixed', 'bogo', 'free_item', 'custom')
        assert (d[3] is not None) == (d[2] in ('percentage', 'fixed')), d[0]
places += [{'name': x[0], 'category': x[1], 'city': 'Valencia', 'slug': slug(x[0])} for x in VALENCIA_100]
OWNER4 = 'd3110000-0000-4000-8000-000000000004'
pv, pd = [], []
for (name, cat, desc, addr, postal, lat, lng, radius, hrs, cover, deals) in VALENCIA_100:
    pv.append('  (' + ', '.join(q(x) for x in [name, cat, desc, addr, postal]) + f', {lat}, {lng}, {radius},\n   '
              + ', '.join(q(x) for x in [json.dumps(hrs, ensure_ascii=False), P[cover], slug(name)]) + ')')
    for (t, d, dt, dv, orig, t1, t2, days, mt, mu, ph) in deals:
        pd.append('  (' + ', '.join(q(x) for x in [name, t, d, dt, dv, orig, t1, t2, days, mt, mu, P[ph]]) + ')')
_types = _C(d[2] for x in VALENCIA_100 for d in x[10])
valencia_sql = f"""-- Promofy demo: 50 more places around Valencia, Spain (Russafa, el Carme,
-- Ciutat Vella, l'Eixample, Benimaclet, el Cabanyal, la Malva-rosa, Campanar…)
-- with two coupons each: 100 promotions
-- ({', '.join(f'{n} {t}' for t, n in _types.most_common())}),
-- some limited to certain days, hours or a number of coupons. Every place has
-- its own logo (supabase/demo-logos).
-- Generated by scripts/demo-data/gen_seed.py from valencia_100.py; edit those.
-- All businesses are fictional ("demo" in the description) and belong to one
-- placeholder owner with no password (nobody can sign in as it).
-- Run in Supabase → SQL Editor. Safe to run more than once. Works on its own,
-- next to the other seed_demo_*.sql files.
-- To remove everything later:
--   delete from auth.users where id = '{OWNER4}';

begin;

-- 1. Placeholder owner (the signup trigger creates its profile)
insert into auth.users (instance_id, id, aud, role, email, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values ('00000000-0000-0000-0000-000000000000', '{OWNER4}',
        'authenticated', 'authenticated', 'demo-places-4@promofy.invalid',
        '{{"provider":"email","providers":["email"]}}',
        '{{"full_name":"Promofy Demo","role":"business_owner"}}', now(), now())
on conflict (id) do nothing;

insert into profiles (id, full_name, role)
values ('{OWNER4}', 'Promofy Demo', 'business_owner')
on conflict (id) do nothing;

-- 2. Start clean (re-running replaces these demo places)
delete from businesses where owner_id = '{OWNER4}';

-- 3. The places
with nb(name, category, descr, addr, postal, lat, lng, radius, hours, cover, logo) as (
  values
{',\n'.join(pv)}
)
insert into businesses (owner_id, name, description, category, address_line1, city, state, postal_code, country,
                        location, geofence_radius_meters, operating_hours, subscription_tier, is_verified, is_active,
                        cover_image_url, logo_url)
select '{OWNER4}', name, descr || ' (demo)', category::business_category, addr,
       'Valencia', 'Comunitat Valenciana', postal, 'ES',
       st_setsrid(st_makepoint(lng, lat), 4326)::geography, radius, hours::jsonb, 'premium', true, true,
       'https://images.unsplash.com/photo-' || cover || '?auto=format&fit=crop&q=80&w=1200',
       '{LOGO_BASE}' || logo || '.png'
from nb;

-- 4. Their 100 coupons
with d(name, p_title, p_desc, d_type, d_value, orig, t_start, t_end, days, max_total, max_user, photo) as (
  values
{',\n'.join(pd)}
)
insert into promotions (business_id, title, description, discount_type, discount_value, original_price,
                        status, starts_at, ends_at, active_days, active_time_start, active_time_end,
                        max_total_redemptions, max_per_user, image_url)
select bz.id, d.p_title, d.p_desc, d.d_type, d.d_value, d.orig,
       'active', now() - interval '1 hour', now() + interval '90 days',
       coalesce(d.days, '{{monday,tuesday,wednesday,thursday,friday,saturday,sunday}}')::day_of_week[],
       d.t_start::time, d.t_end::time, d.max_total, d.max_user,
       'https://images.unsplash.com/photo-' || d.photo || '?auto=format&fit=crop&q=80&w=1000'
from d join businesses bz on bz.name = d.name and bz.owner_id = '{OWNER4}';

commit;

-- Check: 50 places, 100 promotions
select count(distinct b.id) as places, count(p.id) as promotions
from businesses b left join promotions p on p.business_id = b.id
where b.owner_id = '{OWNER4}';
"""
open(os.path.join(ROOT, 'supabase', 'seed_demo_valencia_100.sql'), 'w').write(valencia_sql)

# ── One place for every kind of business, on the gold plan, in central
# Valencia (scripts/demo-data/valencia_gold.py), under its own placeholder owner.
from valencia_gold import PLACES as VALENCIA_GOLD, PHOTOS as GOLD_PHOTOS
assert not (set(GOLD_PHOTOS) & set(P)), 'photo key clash'
P.update(GOLD_PHOTOS)
GOLD_CATEGORIES = ['restaurant', 'bar', 'cafe', 'food_truck', 'bakery', 'pastry', 'ice_cream', 'supermarket', 'grocery',
                   'pharmacy', 'spa', 'massage', 'beauty', 'chiropractor', 'dentist', 'gym', 'womens_fashion',
                   'mens_fashion', 'perfumery', 'retail', 'attraction', 'hotel', 'other']
assert sorted(x[1] for x in VALENCIA_GOLD) == sorted(GOLD_CATEGORIES), 'one place per kind of business'
assert all(len(x[10]) == 2 for x in VALENCIA_GOLD)
_known = {p['name'] for p in places}
assert not ({x[0] for x in VALENCIA_GOLD} & _known), 'name clash'
for x in VALENCIA_GOLD:
    assert x[9] in P, x[9]
    for d in x[10]:
        assert d[10] in P, d[10]
        assert d[2] in ('percentage', 'fixed', 'bogo', 'free_item', 'custom')
        assert (d[3] is not None) == (d[2] in ('percentage', 'fixed')), d[0]
places += [{'name': x[0], 'category': x[1], 'city': 'Valencia', 'slug': slug(x[0])} for x in VALENCIA_GOLD]
OWNER5 = 'd3110000-0000-4000-8000-000000000005'
pv, pd = [], []
for (name, cat, desc, addr, postal, lat, lng, radius, hrs, cover, deals) in VALENCIA_GOLD:
    pv.append('  (' + ', '.join(q(x) for x in [name, cat, desc, addr, postal]) + f', {lat}, {lng}, {radius},\n   '
              + ', '.join(q(x) for x in [json.dumps(hrs, ensure_ascii=False), P[cover], slug(name)]) + ')')
    for (t, d, dt, dv, orig, t1, t2, days, mt, mu, ph) in deals:
        pd.append('  (' + ', '.join(q(x) for x in [name, t, d, dt, dv, orig, t1, t2, days, mt, mu, P[ph]]) + ')')
_types = _C(d[2] for x in VALENCIA_GOLD for d in x[10])
gold_sql = f"""-- Promofy demo: 23 places in central Valencia, one for every kind of business
-- in the app (restaurants to hotels, spas, dentists, shops…), all on the gold
-- plan (Ciudad), with two coupons each: 46 promotions
-- ({', '.join(f'{n} {t}' for t, n in _types.most_common())}).
-- Every place has its own logo (supabase/demo-logos).
-- Generated by scripts/demo-data/gen_seed.py from valencia_gold.py; edit those.
-- All businesses are made up ("demo" in the description) and belong to one
-- placeholder owner with no password (nobody can sign in as it).
-- Needs the newer kinds of business: run supabase/apply_pending.sql first.
-- Run in Supabase → SQL Editor. Safe to run more than once. Works on its own,
-- next to the other seed_demo_*.sql files.
-- To remove everything later:
--   delete from auth.users where id = '{OWNER5}';

-- 0. Stop early if apply_pending.sql (migration 012) hasn't been run yet
do $$
begin
  if not exists (select 1 from pg_enum e join pg_type t on t.oid = e.enumtypid
                 where t.typname = 'business_category' and e.enumlabel = 'hotel') then
    raise exception 'Run supabase/apply_pending.sql first: it adds the newer kinds of business (spa, dentist, hotel…).';
  end if;
end $$;

begin;

-- 1. Placeholder owner (the signup trigger creates its profile)
insert into auth.users (instance_id, id, aud, role, email, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values ('00000000-0000-0000-0000-000000000000', '{OWNER5}',
        'authenticated', 'authenticated', 'demo-places-5@promofy.invalid',
        '{{"provider":"email","providers":["email"]}}',
        '{{"full_name":"Promofy Demo","role":"business_owner"}}', now(), now())
on conflict (id) do nothing;

insert into profiles (id, full_name, role)
values ('{OWNER5}', 'Promofy Demo', 'business_owner')
on conflict (id) do nothing;

-- 2. Start clean (re-running replaces these demo places)
delete from businesses where owner_id = '{OWNER5}';

-- 3. The places
with nb(name, category, descr, addr, postal, lat, lng, radius, hours, cover, logo) as (
  values
{',\n'.join(pv)}
)
insert into businesses (owner_id, name, description, category, address_line1, city, state, postal_code, country,
                        location, geofence_radius_meters, operating_hours, subscription_tier, is_verified, is_active,
                        cover_image_url, logo_url)
select '{OWNER5}', name, descr || ' (demo)', category::business_category, addr,
       'Valencia', 'Comunitat Valenciana', postal, 'ES',
       st_setsrid(st_makepoint(lng, lat), 4326)::geography, radius, hours::jsonb, 'gold', true, true,
       'https://images.unsplash.com/photo-' || cover || '?auto=format&fit=crop&q=80&w=1200',
       '{LOGO_BASE}' || logo || '.png'
from nb;

-- 4. Their 46 coupons
with d(name, p_title, p_desc, d_type, d_value, orig, t_start, t_end, days, max_total, max_user, photo) as (
  values
{',\n'.join(pd)}
)
insert into promotions (business_id, title, description, discount_type, discount_value, original_price,
                        status, starts_at, ends_at, active_days, active_time_start, active_time_end,
                        max_total_redemptions, max_per_user, image_url)
select bz.id, d.p_title, d.p_desc, d.d_type, d.d_value::numeric, d.orig::numeric,
       'active', now() - interval '1 hour', now() + interval '90 days',
       coalesce(d.days, '{{monday,tuesday,wednesday,thursday,friday,saturday,sunday}}')::day_of_week[],
       d.t_start::time, d.t_end::time, d.max_total::int, d.max_user::int,
       'https://images.unsplash.com/photo-' || d.photo || '?auto=format&fit=crop&q=80&w=1000'
from d join businesses bz on bz.name = d.name and bz.owner_id = '{OWNER5}';

commit;

-- Check: 23 places, 46 promotions
select count(distinct b.id) as places, count(p.id) as promotions
from businesses b left join promotions p on p.business_id = b.id
where b.owner_id = '{OWNER5}';
"""
open(os.path.join(ROOT, 'supabase', 'seed_demo_valencia_gold.sql'), 'w').write(gold_sql)

assert len({p['slug'] for p in places}) == len(places), 'duplicate logo slug'
json.dump(places, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'places.json'), 'w'), ensure_ascii=False, indent=1)

OWNER = 'd3110000-0000-4000-8000-000000000002'
evals = []
for e in extras:
    (name,title,deal,dtype,dval,orig,t1,t2,photo) = e
    evals.append('  (' + ', '.join(q(x) for x in [name,title,deal,dtype,dval,orig,t1,t2,P[photo]]) + ')')
sql = f"""-- Promofy demo places: 45 in Valencia, 5 on the road from Valencia to France
-- (Castellón, Tarragona, Barcelona, Girona, Perpignan) and 45 in Mexico City,
-- spread over many neighbourhoods. 125 live deals in all: percentages, fixed
-- amounts, 2x1, free items and set prices, some limited to certain days,
-- hours or a number of coupons. Every place has its own logo
-- (supabase/demo-logos, made by scripts/demo-data/logos.js).
-- Generated by scripts/demo-data/gen_seed.py; edit that, not this file.
-- All businesses are fictional ("demo" in the description) and belong to one
-- placeholder owner with no password (nobody can sign in as it).
-- Run in Supabase → SQL Editor. Safe to run more than once.
-- To remove everything later:
--   delete from auth.users where id = '{OWNER}';

begin;

-- 1. Placeholder owner (the signup trigger creates its profile)
insert into auth.users (instance_id, id, aud, role, email, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values ('00000000-0000-0000-0000-000000000000', '{OWNER}',
        'authenticated', 'authenticated', 'demo-places-2@promofy.invalid',
        '{{"provider":"email","providers":["email"]}}',
        '{{"full_name":"Promofy Demo","role":"business_owner"}}', now(), now())
on conflict (id) do nothing;

insert into profiles (id, full_name, role)
values ('{OWNER}', 'Promofy Demo', 'business_owner')
on conflict (id) do nothing;

-- 2. Start clean (re-running replaces the demo data)
delete from businesses where owner_id = '{OWNER}';

-- 3. Businesses, photos and one live promotion each
with b(name, category, descr, addr, city, state, postal, country, lat, lng,
       p_title, p_desc, d_type, d_value, orig, t_start, t_end, photo, cover, logo) as (
  values
{',\n'.join(vals)}
),
new_b as (
  insert into businesses (owner_id, name, description, category, address_line1, city, state, postal_code, country,
                          location, geofence_radius_meters, subscription_tier, is_verified, is_active,
                          cover_image_url, logo_url)
  select '{OWNER}', name, descr || ' (demo)', category::business_category, addr,
         city, state, postal, country,
         st_setsrid(st_makepoint(lng, lat), 4326)::geography, 150, 'premium', true, true,
         'https://images.unsplash.com/photo-' || cover || '?auto=format&fit=crop&q=80&w=1200',
         '{LOGO_BASE}' || logo || '.png'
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
{',\n'.join(evals)}
)
insert into promotions (business_id, title, description, discount_type, discount_value, original_price,
                        status, starts_at, ends_at, active_time_start, active_time_end, max_per_user, image_url)
select bz.id, e.p_title, e.p_desc, e.d_type, e.d_value, e.orig,
       'active', now() - interval '1 hour', now() + interval '90 days',
       e.t_start::time, e.t_end::time, 1,
       'https://images.unsplash.com/photo-' || e.photo || '?auto=format&fit=crop&q=80&w=1000'
from e join businesses bz on bz.name = e.name and bz.owner_id = '{OWNER}';

-- 5. Ten more places, two per category, with opening hours
with nb(name, category, descr, addr, city, state, postal, country, lat, lng, radius, hours, cover, logo) as (
  values
{',\n'.join(nvals)}
)
insert into businesses (owner_id, name, description, category, address_line1, city, state, postal_code, country,
                        location, geofence_radius_meters, operating_hours, subscription_tier, is_verified, is_active,
                        cover_image_url, logo_url)
select '{OWNER}', name, descr || ' (demo)', category::business_category, addr,
       city, state, postal, country,
       st_setsrid(st_makepoint(lng, lat), 4326)::geography, radius, hours::jsonb, 'premium', true, true,
       'https://images.unsplash.com/photo-' || cover || '?auto=format&fit=crop&q=80&w=1200',
       '{LOGO_BASE}' || logo || '.png'
from nb;

-- 6. Their coupons: two different kinds per place
with d(name, p_title, p_desc, d_type, d_value, orig, t_start, t_end, days, max_total, max_user, photo) as (
  values
{',\n'.join(dvals)}
)
insert into promotions (business_id, title, description, discount_type, discount_value, original_price,
                        status, starts_at, ends_at, active_days, active_time_start, active_time_end,
                        max_total_redemptions, max_per_user, image_url)
select bz.id, d.p_title, d.p_desc, d.d_type, d.d_value, d.orig,
       'active', now() - interval '1 hour', now() + interval '90 days',
       coalesce(d.days, '{{monday,tuesday,wednesday,thursday,friday,saturday,sunday}}')::day_of_week[],
       d.t_start::time, d.t_end::time, d.max_total, d.max_user,
       'https://images.unsplash.com/photo-' || d.photo || '?auto=format&fit=crop&q=80&w=1000'
from d join businesses bz on bz.name = d.name and bz.owner_id = '{OWNER}';

commit;

-- Check: 125 deals (Valencia 60, CDMX 60, one each on the route)
select b.city, count(distinct b.id) as places, count(*) as deals
from promotions p join businesses b on b.id = p.business_id
where b.owner_id = '{OWNER}'
group by b.city order by deals desc;

-- ─────────────────────────────────────────────────────────────────────────────
-- Optional, to test the QR flow with your own business account: move one demo
-- place to your account (put your sign-in email in place of the example).
-- Do this only for an account that does not have a business yet.
--
-- update businesses
--    set owner_id = (select id from auth.users where email = 'tu-correo@ejemplo.com')
--  where name = 'Café Russafa Lab' and owner_id = '{OWNER}';
-- update profiles set role = 'business_owner'
--  where id = (select id from auth.users where email = 'tu-correo@ejemplo.com');
"""
open(os.path.join(ROOT, 'supabase', 'seed_demo_spain_mexico.sql'), 'w').write(sql)
print('ok', len(rows))
