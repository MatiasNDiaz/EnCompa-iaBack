-- =============================================================================
-- En Compañía · Carta impresa del local (27-11-2026)
--
-- Fuente: fotos de la carta impresa que mandó Mati (assets-fuente/WhatsApp Unknown
-- 2026-11-27 at 20.47.06). Generada por scripts/carta-impresa.mjs: nombres, precios y
-- descripciones copiados de la carta, sin inventar.
-- - Secciones nuevas: Bebidas (Sin alcohol · Cervezas) y Destilados (shot 45 ml, por tipo).
-- - Productos que ya existían se actualizan por slug (conservan su foto e ingredientes).
-- - Lo que NO está en la carta impresa no se borra: queda oculto (is_available = false /
--   is_active = false) y se puede volver a mostrar desde el panel.
-- - Penicillin: en la carta dice "$1.5000"; se carga $15.000 (a confirmar con el local).
-- Idempotente: se puede volver a correr.
-- =============================================================================

-- 1. Secciones (raíz) y subsecciones.
create temporary table _carta_cat (slug text, parent text, name text, description text, set_description boolean, moments public.day_moment[], sort int) on commit drop;
insert into _carta_cat values
  ('cafeteria', null, null, null, false, null, 0),
  ('cafes-clasicos', 'cafeteria', 'Café', null, false, null, 0),
  ('cafes-especiales', 'cafeteria', 'Especiales', null, false, null, 1),
  ('cafes-frios', 'cafeteria', 'Café frío', null, false, null, 2),
  ('chocolatada', 'cafeteria', 'Chocolatada', null, false, null, 3),
  ('te', 'cafeteria', 'Té', null, false, null, 4),
  ('sandwiches', null, null, null, false, null, 1),
  ('desayunos-y-brunch', null, null, null, false, null, 2),
  ('pasteleria', null, null, 'Opciones fuera de carta. Disponibles de jueves a domingo.', true, null, 3),
  ('tapeo-y-para-compartir', null, null, null, false, null, 4),
  ('cocteleria', null, null, null, false, null, 5),
  ('bebidas', null, 'Bebidas', null, false, '{morning,midday,evening}', 6),
  ('bebidas-sin-alcohol', 'bebidas', 'Sin alcohol', null, false, null, 0),
  ('cervezas', 'bebidas', 'Cervezas', null, false, null, 1),
  ('destilados', null, 'Destilados', 'Shot (45 ml).', true, '{evening}', 7),
  ('destilados-vermouth', 'destilados', 'Vermouth', null, false, null, 0),
  ('destilados-gin', 'destilados', 'Gin', null, false, null, 1),
  ('destilados-rum', 'destilados', 'Rum', null, false, null, 2),
  ('destilados-pisco', 'destilados', 'Pisco', null, false, null, 3),
  ('destilados-whisky', 'destilados', 'Whisky', null, false, null, 4),
  ('destilados-tequila', 'destilados', 'Tequila', null, false, null, 5),
  ('destilados-vodka', 'destilados', 'Vodka', null, false, null, 6),
  ('destilados-liqueur', 'destilados', 'Liqueur', null, false, null, 7),
  ('destilados-cachaca', 'destilados', 'Cachaça', null, false, null, 8);

-- Raíces nuevas al final de la carta (después de las existentes).
insert into public.categories (name, slug, description, is_active, sort_order, moments)
select c.name, c.slug, c.description, true,
       (select coalesce(max(sort_order), 0) from public.categories where parent_id is null) + c.sort,
       coalesce(c.moments, '{}')
from _carta_cat c
where c.parent is null and c.name is not null
  and not exists (select 1 from public.categories x where x.slug = c.slug);

-- Raíces existentes: activas; descripción solo donde la carta la trae.
update public.categories x
set is_active = true,
    description = case when c.set_description then c.description else x.description end
from _carta_cat c
where c.parent is null and x.slug = c.slug;

-- Subsecciones: se crean o se actualizan (nombre, padre, orden), activas.
insert into public.categories (name, slug, parent_id, is_active, sort_order)
select c.name, c.slug, p.id, true, c.sort
from _carta_cat c join public.categories p on p.slug = c.parent
where c.parent is not null
on conflict (slug) do update
set name = excluded.name, parent_id = excluded.parent_id, is_active = true,
    sort_order = excluded.sort_order;

-- 2. Productos: se crean o se actualizan por slug, disponibles.
create temporary table _carta_prod (slug text, category text, name text, description text, price numeric, sort int) on commit drop;
insert into _carta_prod values
  ('americano', 'cafes-clasicos', 'Americano', 'Espresso diluido en agua caliente. Suave y equilibrado.', 4200, 0),
  ('espresso', 'cafes-clasicos', 'Espresso', 'Café concentrado, intenso y aromático.', 3500, 1),
  ('doppio', 'cafes-clasicos', 'Doppio', 'Doble espresso. Más intensidad y cuerpo.', 4500, 2),
  ('cortado', 'cafes-clasicos', 'Cortado', 'Espresso con un toque de leche caliente.', 3700, 3),
  ('flat-white', 'cafes-clasicos', 'Flat White', 'Espresso doble con leche vaporizada y una fina capa de microespuma.', 4500, 4),
  ('cappuccino', 'cafes-clasicos', 'Cappuccino', 'Espresso, leche vaporizada y abundante espuma de leche.', 4700, 5),
  ('latte', 'cafes-clasicos', 'Latte', 'Espresso combinado con leche vaporizada y una fina capa de espuma.', 4700, 6),
  ('mocha', 'cafes-especiales', 'Moccha', 'Espresso, chocolate y leche vaporizada. Una combinación cremosa e intensa.', 5500, 0),
  ('en-compania-coffee', 'cafes-especiales', 'En Compañía Coffee', 'Una creación especial de la casa.', 8500, 1),
  ('irish-coffee', 'cafes-especiales', 'Irish Coffee', 'Café caliente con whisky, azúcar y una capa de crema.', 8500, 2),
  ('matcha-latte', 'cafes-especiales', 'Matcha Latte', 'Té verde japonés en polvo, preparado con leche vaporizada. Suave y cremoso.', 6000, 3),
  ('golden-milk', 'cafes-especiales', 'Golden Milk', 'Bebida a base de leche y cúrcuma, con notas especiadas de jengibre y canela.', 6000, 4),
  ('iced-coffee', 'cafes-frios', 'Iced Coffee', 'Café servido con hielo, refrescante y aromático.', 5700, 0),
  ('frappuccino', 'cafes-frios', 'Frappuccino', 'Bebida fría de café, leche y hielo, de textura cremosa y frappé.', 7000, 1),
  ('cold-brew', 'cafes-frios', 'Cold Brew', 'Café infusionado en agua fría durante varias horas. Suave y refrescante.', 6000, 2),
  ('iced-latte', 'cafes-frios', 'Iced Latte', 'Espresso con leche fría y hielo.', 5700, 3),
  ('chocolatada', 'chocolatada', 'Leche con chocolate', 'Servida fría o caliente.', 4800, 0),
  ('adicional-de-leche-vegetal', 'chocolatada', 'Adicional de leche vegetal', null, 1500, 1),
  ('tes', 'te', 'Variedades de té', 'Consultar variedades disponibles.', 4700, 0),
  ('te-frio', 'te', 'Té frío', 'Infusión de té servida fría, ideal para refrescarse.', 4700, 1),
  ('jamon-y-queso', 'sandwiches', 'J&Q En Compañía', 'Jamón y queso en pan brioche.', 9800, 0),
  ('mortadella', 'sandwiches', 'Mortadella', 'Mortadela con pistachos, pesto de albahaca, rúcula y cremoso de ricota.', 16500, 1),
  ('opcion-vegetariana', 'sandwiches', 'Opción vegetariana', 'Tomate seco confitado, pesto de albahaca, rúcula y cremoso de ricota.', 14500, 2),
  ('bowl-de-yogur', 'desayunos-y-brunch', 'Bowl de yogurt, granola y fruta fresca', 'Yogurt casero y granola casera.', 9500, 0),
  ('desayuno-en-compania', 'desayunos-y-brunch', 'Desayuno En Compañía', 'Pan de molde, palta, queso, jamón, fruta, infusión a elección y jugo.', 19500, 1),
  ('french-toast', 'desayunos-y-brunch', 'French toast', 'Crema batida y fruta de estación.', 14500, 2),
  ('huevos-benedictinos', 'desayunos-y-brunch', 'Huevos benedictinos en pan brioche', 'Panceta, huevos poché y salsa holandesa.', 17000, 3),
  ('tostadas', 'desayunos-y-brunch', 'Tostadas', 'Con mermelada, queso crema o manteca.', 5000, 4),
  ('budin', 'pasteleria', 'Budines', 'Variedades del día.', 6500, 0),
  ('cardamom-bun', 'pasteleria', 'Cardamom Bun', 'Bollo de cardamomo y azúcar morena.', 6500, 1),
  ('cookie', 'pasteleria', 'Cookie de chocolate', 'Con interior de ganache de chocolate.', 5500, 2),
  ('croissant', 'pasteleria', 'Croissant', 'Clásico hojaldre de masa laminada, dorado y crocante por fuera, suave y aireado por dentro.', 4000, 3),
  ('pain-au-chocolat', 'pasteleria', 'Pain au Chocolat', 'Masa hojaldrada de manteca, rellena de chocolate, con exterior crocante y corazón suave.', 5000, 4),
  ('torta', 'pasteleria', 'Torta del día', 'Consultar variedad.', 6000, 5),
  ('falafel-bowl', 'tapeo-y-para-compartir', 'Bowl de falafel con labneh', 'Hummus de garbanzo, pickles, pepino fresco y hierbas.', 17500, 0),
  ('pinchos-rotativos', 'tapeo-y-para-compartir', 'Pincho', 'Consultar variedad.', 16000, 1),
  ('platito-charcutero', 'tapeo-y-para-compartir', 'Platito charcutero', 'Combinado con frutas, frutos secos, pickles.', 20000, 2),
  ('alitas', 'tapeo-y-para-compartir', 'Chicken Wings', 'Salsa buffalo, teriyaki o salsa sweet and sour, sésamo y verdeo.', 18500, 3),
  ('croquetas', 'tapeo-y-para-compartir', 'Croquetas', 'Con alioli de sriracha, hechas a base de salsa blanca y queso tybo.', 14500, 4),
  ('negroni', 'cocteleria', 'Negroni', 'Cinzano 30 ml · Beefeater 30 ml · Campari 30 ml. Garnish: piel de naranja exprimida.', 12000, 0),
  ('coffee-negroni', 'cocteleria', 'Coffee Negroni', 'Cinzano 30 ml · Beefeater 30 ml · Campari infusionado 30 ml. Garnish: piel de naranja exprimida.', 15000, 1),
  ('mr-negroni', 'cocteleria', 'Mr Negroni', 'La Fuerza Sideral 30 ml · Monkey 47 30 ml · Campari 30 ml. Garnish: piel de naranja exprimida.', 22000, 2),
  ('old-fashioned', 'cocteleria', 'Old Fashioned', 'Wild Turkey 60 ml · almíbar 5 ml · Angostura 2 dashes. Garnish: piel de naranja exprimida.', 15000, 3),
  ('manhattan', 'cocteleria', 'Manhattan', 'Wild Turkey 50 ml · Punt e Mes 20 ml · Angostura 2 dashes. Garnish: piel de naranja exprimida.', 14000, 4),
  ('penicillin', 'cocteleria', 'Penicillin', 'Red Label 60 ml · jugo de limón 25 ml · jarabe de jengibre y miel 25 ml. Garnish: terminar con láminas de jengibre.', 15000, 5),
  ('paloma', 'cocteleria', 'Paloma', 'José Cuervo Añejo 60 ml · jugo de lima 15 ml · pomelo 75 ml · soda 15 ml. Garnish: chili rim y rodaja de pomelo.', 13000, 6),
  ('margarita', 'cocteleria', 'Margarita clásica', 'José Cuervo Silver 50 ml · triple sec 25 ml · jugo de lima 25 ml. Garnish: salt rim.', 13500, 7),
  ('daiquiri', 'cocteleria', 'Daiquiri clásico', 'Havana Club 3 años 60 ml · jugo de lima 25 ml · sirope simple 15 ml.', 12000, 8),
  ('mint-julep', 'cocteleria', 'Mint Julep', 'Wild Turkey 60 ml · sirope simple 10 ml · menta 8 hojas. Garnish: menta y hielo picado.', 13500, 9),
  ('cynar-julep', 'cocteleria', 'Cynar Julep', 'Cynar 60 ml · sirope simple 10 ml · menta 8 hojas · pomelo. Garnish: menta y hielo picado.', 11000, 10),
  ('mojito-cubano', 'cocteleria', 'Mojito cubano', 'Havana Club 3 años 45 ml · jugo de lima 20 ml · sirope simple 15 ml · soda 60 ml. Garnish: menta y rodaja de lima.', 12000, 11),
  ('whiskey-sour', 'cocteleria', 'Whisky Sour', 'Wild Turkey 60 ml · jugo de limón 25 ml · sirope simple 15 ml · clara de huevo 20 ml. Garnish: 2 dashes de Angostura.', 14000, 12),
  ('new-york-sour', 'cocteleria', 'New York Sour', 'Wild Turkey 60 ml · jugo de limón 25 ml · sirope simple 15 ml · clara de huevo 20 ml. Garnish: float de vermut Punt e Mes 25 ml.', 15500, 13),
  ('pisco-sour', 'cocteleria', 'Pisco Sour', 'Pisco Quebranta 60 ml · jugo de lima 25 ml · sirope simple 15 ml · clara de huevo 20 ml. Garnish: 2 dashes de Angostura.', 14000, 14),
  ('moscow-mule', 'cocteleria', 'Moscow Mule', 'Absolut 45 ml · jugo de lima 25 ml · ginger beer 100 ml. Garnish: hojas de menta y rodaja de lima.', 13000, 15),
  ('aperol-spritz', 'cocteleria', 'Aperol Spritz', 'Aperol 50 ml · Prosecco 90 ml · soda 15 ml. Garnish: rodaja de naranja.', 13000, 16),
  ('hugo', 'cocteleria', 'Hugo', 'St-Germain 50 ml · Prosecco 90 ml · soda 15 ml. Garnish: punta de menta y menta en el vaso.', 14000, 17),
  ('martini', 'cocteleria', 'Martini', 'Martini Extra Dry 25 ml · Bombay Sapphire 75 ml. Garnish: aceitunas verdes.', 15000, 18),
  ('espresso-martini', 'cocteleria', 'Espresso Martini', 'Absolut 45 ml · licor Tía María 25 ml · espresso 30 ml · sirope simple 5 ml. Garnish: 3 granos de café.', 15000, 19),
  ('bloody-mary', 'cocteleria', 'Bloody Mary', 'Absolut 50 ml · limón 25 ml · Bloody Mary mix 10 ml · Britvic Tomato. Garnish: aceituna en palillo, pickle de zanahoria y dashes de celery.', 13000, 20),
  ('en-compania-sour', 'cocteleria', 'En Compañía Sour', 'Wild Turkey 60 ml · jugo de limón 15 ml · jugo de naranja 15 ml · clara de huevo 25 ml · La Fuerza 25 ml (vermouth float).', 16000, 21),
  ('fernet', 'cocteleria', 'Fernet con coca', 'Fernet Branca 60 ml · top off Coca-Cola.', 9200, 22),
  ('britvic-ginger-ale', 'bebidas-sin-alcohol', 'Britvic Ginger Ale', null, 5000, 0),
  ('britvic-ginger-beer', 'bebidas-sin-alcohol', 'Britvic Ginger Beer', null, 6200, 1),
  ('britvic-tomato-juice', 'bebidas-sin-alcohol', 'Britvic Tomato Juice', null, 8600, 2),
  ('britvic-tonic-water', 'bebidas-sin-alcohol', 'Britvic Tonic Water', null, 4400, 3),
  ('britvic-tonic-water-low-calorie', 'bebidas-sin-alcohol', 'Britvic Tonic Water Low Calorie', null, 3300, 4),
  ('coca-cola', 'bebidas-sin-alcohol', 'Coca-Cola', null, 4700, 5),
  ('coca-cola-zero', 'bebidas-sin-alcohol', 'Coca-Cola Zero', null, 4700, 6),
  ('fanta-naranja', 'bebidas-sin-alcohol', 'Fanta Naranja', null, 4700, 7),
  ('red-bull', 'bebidas-sin-alcohol', 'Red Bull', null, 7800, 8),
  ('schweppes-ginger-ale', 'bebidas-sin-alcohol', 'Schweppes Ginger Ale', null, 4700, 9),
  ('schweppes-pomelo-zero', 'bebidas-sin-alcohol', 'Schweppes Pomelo Zero', null, 4700, 10),
  ('schweppes-tonica', 'bebidas-sin-alcohol', 'Schweppes Tónica', null, 4700, 11),
  ('sprite', 'bebidas-sin-alcohol', 'Sprite', null, 4700, 12),
  ('sprite-zero', 'bebidas-sin-alcohol', 'Sprite Zero', null, 4700, 13),
  ('red-bull-summer-edition-white-peach', 'bebidas-sin-alcohol', 'Red Bull Summer Edition White Peach', null, 9300, 14),
  ('heineken-cero', 'cervezas', 'Heineken Cero', null, 6800, 0),
  ('stella-artois', 'cervezas', 'Stella Artois', null, 7700, 1),
  ('patagonia-amber-lager-473-ml', 'cervezas', 'Patagonia Amber Lager (473 ml)', null, 7700, 2),
  ('stella-artois-pure-gold-473-ml', 'cervezas', 'Stella Artois Pure Gold (473 ml)', null, 7700, 3),
  ('stella-artois-noire-473-ml', 'cervezas', 'Stella Artois Noire (473 ml)', null, 7700, 4),
  ('corona-473-ml', 'cervezas', 'Corona (473 ml)', null, 8300, 5),
  ('corona-0-0-473-ml', 'cervezas', 'Corona 0.0 (473 ml)', null, 8300, 6),
  ('vermouth-antica-formula', 'destilados-vermouth', 'Antica Formula', null, 19000, 0),
  ('vermouth-carpano-rosso', 'destilados-vermouth', 'Carpano Rosso', null, 6000, 1),
  ('vermouth-cinzano', 'destilados-vermouth', 'Cinzano', null, 6000, 2),
  ('vermouth-la-fuerza-blanco', 'destilados-vermouth', 'La Fuerza Blanco', null, 5200, 3),
  ('vermouth-la-fuerza-rojo', 'destilados-vermouth', 'La Fuerza Rojo', null, 5200, 4),
  ('vermouth-la-fuerza-sideral', 'destilados-vermouth', 'La Fuerza Sideral', null, 7100, 5),
  ('vermouth-martini-bianco', 'destilados-vermouth', 'Martini Bianco', null, 6000, 6),
  ('vermouth-martini-extra-dry', 'destilados-vermouth', 'Martini Extra Dry', null, 6500, 7),
  ('vermouth-martini-rosso', 'destilados-vermouth', 'Martini Rosso', null, 6000, 8),
  ('vermouth-punt-e-mes', 'destilados-vermouth', 'Punt e Mes', null, 7000, 9),
  ('vermouth-vermut-del-infinito-blanco', 'destilados-vermouth', 'Vermut del Infinito Blanco', null, 5000, 10),
  ('vermouth-vermut-del-infinito-rojo', 'destilados-vermouth', 'Vermut del Infinito Rojo', null, 5000, 11),
  ('gin-beefeater', 'destilados-gin', 'Beefeater', null, 7000, 0),
  ('gin-bombay-sapphire', 'destilados-gin', 'Bombay Sapphire', null, 10500, 1),
  ('gin-gin-mare', 'destilados-gin', 'Gin Mare', null, 23000, 2),
  ('gin-hendricks', 'destilados-gin', 'Hendricks', null, 17000, 3),
  ('gin-malfy-gin-rosa', 'destilados-gin', 'Malfy Gin Rosa', null, 12500, 4),
  ('gin-malfy-originale', 'destilados-gin', 'Malfy Originale', null, 12500, 5),
  ('gin-monkey-47', 'destilados-gin', 'Monkey 47', null, 23000, 6),
  ('gin-tanqueray-london-dry', 'destilados-gin', 'Tanqueray London Dry', null, 9800, 7),
  ('gin-tanqueray-sevilla', 'destilados-gin', 'Tanqueray Sevilla', null, 10000, 8),
  ('gin-the-botanist', 'destilados-gin', 'The Botanist', null, 17000, 9),
  ('rum-bacardi-carta-blanca', 'destilados-rum', 'Bacardí Carta Blanca', null, 8000, 0),
  ('rum-bacardi-carta-oro', 'destilados-rum', 'Bacardí Carta Oro', null, 8000, 1),
  ('rum-diplomatico-reserva-exclusiva', 'destilados-rum', 'Diplomático Reserva Exclusiva', null, 29000, 2),
  ('rum-havana-club-3-anos', 'destilados-rum', 'Havana Club 3 años', null, 4400, 3),
  ('rum-havana-club-7-anos', 'destilados-rum', 'Havana Club 7 años', null, 9300, 4),
  ('rum-planteray-3-stars', 'destilados-rum', 'Planteray 3 Stars', null, 16000, 5),
  ('rum-planteray-original-dark', 'destilados-rum', 'Planteray Original Dark', null, 16000, 6),
  ('rum-planteray-stiggins-pineapple', 'destilados-rum', 'Planteray Stiggins Pineapple', null, 20000, 7),
  ('pisco-pisco-1615-acholado', 'destilados-pisco', 'Pisco 1615 Acholado', null, 19000, 0),
  ('pisco-pisco-1615-quebranta', 'destilados-pisco', 'Pisco 1615 Quebranta', null, 19000, 1),
  ('whisky-glenfiddich-12', 'destilados-whisky', 'Glenfiddich 12', null, 31500, 0),
  ('whisky-glenfiddich-15-solera', 'destilados-whisky', 'Glenfiddich 15 Solera', null, 46000, 1),
  ('whisky-glenfiddich-18', 'destilados-whisky', 'Glenfiddich 18', null, 58000, 2),
  ('whisky-glenlivet-12', 'destilados-whisky', 'Glenlivet 12', null, 18000, 3),
  ('whisky-glenlivet-15', 'destilados-whisky', 'Glenlivet 15', null, 29500, 4),
  ('whisky-hibiki-suntory', 'destilados-whisky', 'Hibiki Suntory', null, 53500, 5),
  ('whisky-jack-daniel-s-blackberry', 'destilados-whisky', 'Jack Daniel''s Blackberry', null, 11000, 6),
  ('whisky-jack-daniel-s-fire-red', 'destilados-whisky', 'Jack Daniel''s Fire Red', null, 11000, 7),
  ('whisky-jack-daniel-s-old-no-7', 'destilados-whisky', 'Jack Daniel''s Old No. 7', null, 11000, 8),
  ('whisky-jameson', 'destilados-whisky', 'Jameson', null, 7400, 9),
  ('whisky-jim-beam-black', 'destilados-whisky', 'Jim Beam Black', null, 14500, 10),
  ('whisky-jim-beam-white-label', 'destilados-whisky', 'Jim Beam White Label', null, 11500, 11),
  ('whisky-johnnie-walker-black-label-12', 'destilados-whisky', 'Johnnie Walker Black Label 12', null, 11000, 12),
  ('whisky-johnnie-walker-red-label', 'destilados-whisky', 'Johnnie Walker Red Label', null, 6600, 13),
  ('whisky-lagavulin-16', 'destilados-whisky', 'Lagavulin 16', null, 54500, 14),
  ('whisky-macallan-triple-cask-12-anos', 'destilados-whisky', 'Macallan Triple Cask 12 Años', null, 37500, 15),
  ('whisky-maker-s-mark', 'destilados-whisky', 'Maker''s Mark', null, 17000, 16),
  ('tequila-1800-reserva-silver', 'destilados-tequila', '1800 Reserva Silver', null, 7000, 0),
  ('tequila-1800-reserva-reposado', 'destilados-tequila', '1800 Reserva Reposado', null, 10000, 1),
  ('tequila-1800-reserva-anejo', 'destilados-tequila', '1800 Reserva Añejo', null, 11000, 2),
  ('tequila-1800-reserva-cristalino', 'destilados-tequila', '1800 Reserva Cristalino', null, 24000, 3),
  ('tequila-clase-azul', 'destilados-tequila', 'Clase Azul', null, 83000, 4),
  ('tequila-don-julio-1942-anejo', 'destilados-tequila', 'Don Julio 1942 Añejo', null, 85500, 5),
  ('tequila-jose-cuervo-reposado', 'destilados-tequila', 'José Cuervo Reposado', null, 12500, 6),
  ('tequila-jose-cuervo-silver', 'destilados-tequila', 'José Cuervo Silver', null, 12500, 7),
  ('vodka-absolut', 'destilados-vodka', 'Absolut', null, 6500, 0),
  ('vodka-grey-goose', 'destilados-vodka', 'Grey Goose', null, 23000, 1),
  ('vodka-vodka-beluga-noble', 'destilados-vodka', 'Vodka Beluga Noble', null, 19000, 2),
  ('liqueur-jagermeister', 'destilados-liqueur', 'Jägermeister', null, 8200, 0),
  ('cachaca-velho-barreiro', 'destilados-cachaca', 'Velho Barreiro', null, 7000, 0);

insert into public.products (category_id, name, slug, description, price, is_available, sort_order)
select k.id, p.name, p.slug, p.description, p.price, true, p.sort
from _carta_prod p join public.categories k on k.slug = p.category
on conflict (slug) do update
set category_id = excluded.category_id, name = excluded.name,
    description = excluded.description, price = excluded.price,
    is_available = true, sort_order = excluded.sort_order;

-- 3. Lo que no está en la carta impresa: oculto (no se borra).
update public.products set is_available = false
where slug not in (select slug from _carta_prod) and is_available;

update public.categories set is_active = false
where slug not in (select slug from _carta_cat) and is_active;
