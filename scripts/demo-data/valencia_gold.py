# 23 demo places in central Valencia, one for every kind of business the app
# knows, all on the top "gold" plan (Ciudad: alerts reach the whole city), with
# two coupons each: 46 promotions. All names are made up; the streets are real.
# gen_seed.py turns this into supabase/seed_demo_valencia_gold.sql.

ALL = ('monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday')
WD = '{monday,tuesday,wednesday,thursday,friday}'
WE = '{saturday,sunday}'
MON_THU = '{monday,tuesday,wednesday,thursday}'
SUN_THU = '{sunday,monday,tuesday,wednesday,thursday}'


def hours(open_, close, closed=()):
    return {d: ({'closed': True} if d in closed else {'open': open_, 'close': close}) for d in ALL}


# Photos for the kinds of business the older seeds don't cover. Each one was
# opened and checked: no brand names or logos in view.
PHOTOS = {
    'spa_oil': '1544161515-4ab6ce6db874', 'spa_towel': '1540555700478-4be289fbecef',
    'spa_stones': '1600334089648-b0d9d3028eb2', 'spa_dropper': '1515377905703-c4788e51af15',
    'massage': '1519823551278-64ac92734fb1', 'massage_stones': '1600334129128-685c5582fd35',
    'barbershop': '1585747860715-2ba37e788b70', 'barber_shave': '1503951914875-452162b0f3f1',
    'nails': '1604654894610-df63bc536371', 'stretch': '1552196563-55cd4e45efb3',
    'yoga_mat': '1600881333168-2ef49b341f30', 'dentist': '1588776814546-1ffcf47267a5',
    'dental_room': '1629909613654-28e377c37b09', 'gym': '1534438327276-14e5300c3a48',
    'gym_floor': '1571019613454-1cb2f99b2d8b', 'barbell': '1517836357463-d25dfeac3438',
    'boutique': '1441986300917-64674bd600d8', 'shopping_bags': '1483985988355-763728e1935b',
    'dress_rack': '1490481651871-ab68de25d43d', 'suit': '1507679799987-c73779587ccf',
    'blazer': '1617137968427-85924c800a22', 'makeup': '1596462502278-27bfdc403348',
    'storefront': '1528698827591-e19ccd7bc23d', 'bike': '1485965120184-e220f721d03e',
    'hotel_room': '1582719478250-c89cae4dc85b', 'hotel_pool': '1551882547-ff40c63fe5fa',
    'produce': '1542838132-92c53300491e', 'aisle': '1578916171728-46686eac8d58',
    'market': '1488459716781-31db52582fe9', 'shelves': '1534723452862-4c874018d66d',
    'pharmacy': '1576602976047-174e57a47881', 'pills': '1631549916768-4119b2e5f926',
    'pastry_case': '1517433670267-08bbd4be890f', 'cupcakes': '1486427944299-d1955d23e34d',
    'food_truck': '1565123409695-7b5ef63a2efb', 'flower_shop': '1487070183336-b863922373d4',
    'bouquet': '1563241527-3004b7be0ffd',
}

# name, category, description, address, postal code, lat, lng, radius (m), hours, cover photo,
# [(title, description, type, value, original price, from, to, days, max coupons, per person, photo), ...]
PLACES = [
 ('Arrocería Mar de Fons', 'restaurant', 'Arroces a leña y cocina de la huerta.',
  'Carrer de Russafa 22, Sant Francesc', '46004', 39.4663, -0.3745, 150, hours('13:00', '23:30', closed=('monday',)), 'paella',
  [('Paella para dos 26 €', 'Paella valenciana para dos con ensalada, de martes a viernes al mediodía.', 'custom', None, None, '13:00', '16:30', '{tuesday,wednesday,thursday,friday}', None, 1, 'paella'),
   ('Postre casero gratis', 'Uno por persona con cualquier arroz.', 'free_item', None, None, None, None, None, None, 1, 'cake')]),

 ('Vermutería Tres Gats', 'bar', 'Vermut de grifo, conservas y vinos naturales.',
  'Carrer de la Pau 28, Ciutat Vella', '46002', 39.4743, -0.3738, 150, hours('12:00', '00:30'), 'barcover',
  [('2x1 en vermut', 'De 12 a 15 h, todos los días.', 'bogo', None, 3.5, '12:00', '15:00', None, None, 1, 'cocktail2'),
   ('Tabla de quesos 20% menos', 'Con cualquier botella de vino.', 'percentage', 20, None, None, None, None, None, 1, 'wine')]),

 ('Café Nube Blanca', 'cafe', 'Café de especialidad y bollería del día.',
  "Carrer de Ciril Amorós 40, l'Eixample", '46004', 39.4675, -0.3698, 120, hours('08:00', '20:00'), 'cafecover',
  [('Café + cruasán 2,90 €', 'Hasta las 11 de la mañana.', 'custom', None, None, '08:00', '11:00', None, None, 1, 'croissant'),
   ('25% en café de especialidad', 'Cualquier bebida de la carta.', 'percentage', 25, None, None, None, None, None, 1, 'latte')]),

 ('Food Truck La Furgo Groga', 'food_truck', 'Bocatas, patatas y limonada en el jardín del Turia.',
  "Jardí del Túria, junto al Pont de l'Exposició", '46010', 39.4747, -0.3655, 200, hours('12:00', '20:00'), 'food_truck',
  [('Bocata + bebida 6 €', 'Cualquier bocata con refresco o agua.', 'custom', None, None, '12:00', '17:00', None, None, 1, 'burger'),
   ('Patatas gratis', 'Con cualquier bocata, el fin de semana.', 'free_item', None, None, None, None, WE, None, 1, 'steakfries')]),

 ('Fleca Blat i Sal', 'bakery', 'Pan de masa madre y cocas de llanda.',
  'Carrer de Cuba 30, Russafa', '46006', 39.4598, -0.3748, 120, hours('07:30', '20:30', closed=('sunday',)), 'bread',
  [('20% en pan de masa madre', 'Hogazas y barras, por la tarde.', 'percentage', 20, None, '17:00', '20:30', None, None, 1, 'sourdough'),
   ('2x1 en coca de llanda', 'El segundo trozo es gratis.', 'bogo', None, 2.2, None, None, None, None, 1, 'cake')]),

 ('Pastelería Dolç Moment', 'pastry', 'Tartas, pasteles y cupcakes por encargo.',
  'Carrer del Pintor Sorolla 15, Sant Francesc', '46002', 39.4708, -0.3738, 120, hours('09:00', '20:30'), 'cupcakes',
  [('15% en tartas por encargo', 'Encárgala con 48 horas de antelación.', 'percentage', 15, None, None, None, None, None, 1, 'cake'),
   ('Café gratis con tu pastel', 'Con cualquier pastel para tomar aquí.', 'free_item', None, None, None, None, None, None, 1, 'pastry_case')]),

 ('Gelats Mel i Llimona', 'ice_cream', 'Helado artesano y horchata.',
  'Plaça de la Reina 12, Ciutat Vella', '46003', 39.4750, -0.3757, 150, hours('11:00', '23:30'), 'icecream',
  [('2x1 en cucuruchos', 'De lunes a jueves por la tarde.', 'bogo', None, 3.5, '16:00', '20:00', MON_THU, None, 1, 'cones'),
   ('Horchata grande 2,50 €', 'Y dos fartons por 1 € más.', 'custom', None, None, None, None, None, None, 1, 'shake')]),

 ('Supermercado Verdalia', 'supermarket', 'Supermercado de barrio con producto local.',
  "Carrer de Bailén 30, l'Eixample", '46007', 39.4650, -0.3785, 200, hours('09:00', '21:30', closed=('sunday',)), 'aisle',
  [('10% en fruta y verdura', 'Producto de la huerta valenciana.', 'percentage', 10, None, None, None, None, None, 1, 'produce'),
   ('3 € menos en compras de 40 €', 'En cualquier compra desde 40 €.', 'fixed', 3, None, None, None, None, None, 1, 'shelves')]),

 ('Ultramarinos La Taronja Fina', 'grocery', 'Colmado de toda la vida: fruta, conservas y embutidos.',
  'Carrer de Dénia 50, Russafa', '46006', 39.4612, -0.3770, 120, hours('08:30', '21:00', closed=('sunday',)), 'market',
  [('2x1 en naranjas', 'La segunda malla de 2 kg es gratis.', 'bogo', None, 3, None, None, None, None, 1, 'produce'),
   ('15% en conservas y embutidos', 'Productos de la tierra.', 'percentage', 15, None, None, None, None, None, 1, 'tablespread')]),

 ('Farmacia Font Clara', 'pharmacy', 'Farmacia y parafarmacia con consejo dermatológico.',
  "Carrer de Ciscar 22, l'Eixample", '46005', 39.4655, -0.3705, 150, hours('09:00', '21:00', closed=('sunday',)), 'pharmacy',
  [('20% en protección solar', 'Parafarmacia: cremas y aceites solares.', 'percentage', 20, None, None, None, None, None, 1, 'spa_towel'),
   ('15% en vitaminas', 'Complementos y vitaminas de parafarmacia.', 'percentage', 15, None, None, None, None, None, 1, 'pills')]),

 ('Spa Aigua Clara', 'spa', 'Circuito de aguas, rituales y masajes.',
  "Carrer de Jorge Juan 30, l'Eixample", '46004', 39.4690, -0.3695, 150, hours('10:00', '21:00'), 'spa_stones',
  [('Circuito spa para dos 49 €', 'Circuito de aguas de 90 minutos, de lunes a jueves.', 'custom', None, None, None, None, MON_THU, None, 1, 'spa_oil'),
   ('20% en rituales faciales', 'Cualquier ritual facial de la carta.', 'percentage', 20, None, None, None, None, None, 1, 'spa_dropper')]),

 ('Masajes Mans de Seda', 'massage', 'Masaje relajante, deportivo y descontracturante.',
  "Carrer de Sorní 18, l'Eixample", '46004', 39.4693, -0.3680, 120, hours('10:00', '20:30', closed=('sunday',)), 'massage',
  [('Masaje de 60 min 39 €', 'Relajante o descontracturante, entre semana.', 'custom', None, None, None, None, WD, None, 1, 'massage_stones'),
   ('Primera sesión 25% menos', 'Para clientes nuevos.', 'percentage', 25, None, None, None, None, None, 1, 'spa_dropper')]),

 ('Salón Pinta i Pentina', 'beauty', 'Peluquería, barbería y uñas.',
  'Carrer del Literat Azorín 20, Russafa', '46006', 39.4612, -0.3730, 120, hours('09:30', '20:00', closed=('sunday', 'monday')), 'barbershop',
  [('Corte + barba 18 €', 'De martes a jueves.', 'custom', None, None, None, None, '{tuesday,wednesday,thursday}', None, 1, 'barber_shave'),
   ('20% en manicura', 'Semipermanente incluida.', 'percentage', 20, None, None, None, None, None, 1, 'nails')]),

 ('Quiropráctica Columna Viva', 'chiropractor', 'Ajustes, postura y espalda sana.',
  'Gran Via de Ferran el Catòlic 20, Extramurs', '46008', 39.4720, -0.3888, 150, hours('09:00', '20:00', closed=('saturday', 'sunday')), 'stretch',
  [('Primera valoración gratis', 'Revisión postural de 20 minutos.', 'free_item', None, None, None, None, WD, None, 1, 'massage'),
   ('Bono de 4 sesiones 20% menos', 'Para clientes nuevos.', 'percentage', 20, None, None, None, None, None, 1, 'yoga_mat')]),

 ('Clínica Dental Somriure', 'dentist', 'Odontología general, ortodoncia e higiene.',
  "Carrer de Pizarro 12, l'Eixample", '46004', 39.4682, -0.3718, 150, hours('09:00', '20:00', closed=('saturday', 'sunday')), 'dental_room',
  [('Primera visita gratis', 'Revisión, diagnóstico y presupuesto sin compromiso.', 'free_item', None, None, None, None, WD, None, 1, 'dentist'),
   ('Limpieza dental 35 €', 'Higiene completa con pulido.', 'custom', None, None, None, None, WD, None, 1, 'dental_room')]),

 ('Gimnàs Força Túria', 'gym', 'Sala de pesas, clases dirigidas y entrenador personal.',
  "Avinguda de Blasco Ibáñez 40, el Pla del Real", '46010', 39.4775, -0.3600, 200, hours('07:00', '22:30'), 'gym',
  [('Primer mes 50% menos', 'Cuota mensual sin permanencia.', 'percentage', 50, None, None, None, None, None, 1, 'barbell'),
   ('Clase de prueba gratis', 'Funcional, spinning o yoga.', 'free_item', None, None, None, None, None, None, 1, 'gym_floor')]),

 ('Moda Brisa de Mar', 'womens_fashion', 'Moda de mujer de diseño local.',
  'Carrer de Don Juan de Austria 20, Sant Francesc', '46002', 39.4690, -0.3735, 150, hours('10:00', '20:30', closed=('sunday',)), 'boutique',
  [('20% en vestidos', 'Toda la nueva colección.', 'percentage', 20, None, None, None, None, None, 1, 'dress_rack'),
   ('2x1 en accesorios', 'Pañuelos, bolsos y bisutería.', 'bogo', None, 15, None, None, None, None, 1, 'shopping_bags')]),

 ('Sastrería Fil i Agulla', 'mens_fashion', 'Trajes, camisas y arreglos a medida.',
  'Carrer de la Mar 40, Ciutat Vella', '46003', 39.4748, -0.3725, 150, hours('10:00', '20:30', closed=('sunday',)), 'suit',
  [('Arreglos gratis con tu traje', 'Bajos y mangas incluidos.', 'free_item', None, None, None, None, None, None, 1, 'blazer'),
   ('15% en camisas', 'Cualquier talla y color.', 'percentage', 15, None, None, None, None, None, 1, 'suit')]),

 ("Perfumería Gota d'Ambre", 'perfumery', 'Perfumes, maquillaje y cosmética.',
  'Carrer de Sant Vicent Màrtir 60, Sant Francesc', '46002', 39.4670, -0.3780, 150, hours('10:00', '21:00', closed=('sunday',)), 'makeup',
  [('20% en maquillaje', 'Bases, labiales y sombras.', 'percentage', 20, None, None, None, None, None, 1, 'makeup'),
   ('Muestra de perfume gratis', 'Con cualquier compra: elige tu fragancia.', 'free_item', None, None, None, None, None, None, 1, 'spa_towel')]),

 ('Bazar Tres Taronges', 'retail', 'Regalos, cerámica y decoración hecha en Valencia.',
  'Carrer de Cavallers 30, el Carme', '46001', 39.4774, -0.3797, 120, hours('10:00', '21:00'), 'storefront',
  [('15% en regalos y decoración', 'Cerámica, textil y papelería.', 'percentage', 15, None, None, None, None, None, 1, 'storefront'),
   ('Envoltorio de regalo gratis', 'En cualquier compra.', 'free_item', None, None, None, None, None, None, 1, 'bouquet')]),

 ('Bicirutes del Túria', 'attraction', 'Rutas guiadas en bici por el Turia, el puerto y la huerta.',
  'Jardí del Túria, junto al Pont de les Flors', '46010', 39.4733, -0.3688, 200, hours('09:00', '19:00'), 'bike',
  [('2x1 en la ruta guiada', 'Ruta de 3 horas hasta la Ciudad de las Artes y el puerto.', 'bogo', None, 25, None, None, None, None, 1, 'bike'),
   ('Alquiler de bici 8 € el día', 'Con casco y candado incluidos.', 'custom', None, None, None, None, None, None, 1, 'bike')]),

 ('Hotel Jardí de Russafa', 'hotel', 'Hotel boutique de 20 habitaciones en Russafa.',
  'Carrer de Cadis 40, Russafa', '46006', 39.4600, -0.3722, 200, hours('00:00', '23:59'), 'hotel_room',
  [('Desayuno gratis', 'Con cualquier reserva directa de una noche o más.', 'free_item', None, None, None, None, None, None, 1, 'brunch'),
   ('15% en estancias de 2 noches', 'Entrando de domingo a jueves.', 'percentage', 15, None, None, None, SUN_THU, None, 1, 'hotel_pool')]),

 ('Floristería Pètals', 'other', 'Flor fresca, plantas y ramos por encargo.',
  'Carrer de les Barques 10, Ciutat Vella', '46002', 39.4710, -0.3755, 120, hours('09:00', '20:30', closed=('sunday',)), 'flower_shop',
  [('Ramo del día 15 €', 'Flor fresca de temporada.', 'custom', None, None, None, None, None, None, 1, 'bouquet'),
   ('10% en plantas', 'De interior y de exterior.', 'percentage', 10, None, None, None, None, None, 1, 'flower_shop')]),
]
