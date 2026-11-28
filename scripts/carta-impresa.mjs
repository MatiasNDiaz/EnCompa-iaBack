// Genera la migración con la CARTA IMPRESA del local (fotos de Mati del 27-11-2026, en
// assets-fuente/WhatsApp Unknown 2026-11-27 at 20.47.06). Nombres, precios y descripciones
// copiados de la carta; no se inventa nada.
// Uso: node scripts/carta-impresa.mjs  →  supabase/migrations/20261127210000_carta_impresa.sql
import { writeFileSync } from "node:fs";

const slugify = (s) =>
  s
    .normalize("NFD")
    .replace(/\p{Diacritic}/gu, "")
    .toLowerCase()
    .replace(/&/g, " y ")
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");

// [nombre, precio, descripción?, slug existente?]  (el slug existente conserva su foto/historial)
const CARTA = [
  {
    slug: "cafeteria",
    subs: [
      {
        slug: "cafes-clasicos",
        name: "Café",
        items: [
          ["Americano", 4200, "Espresso diluido en agua caliente. Suave y equilibrado.", "americano"],
          ["Espresso", 3500, "Café concentrado, intenso y aromático.", "espresso"],
          ["Doppio", 4500, "Doble espresso. Más intensidad y cuerpo.", "doppio"],
          ["Cortado", 3700, "Espresso con un toque de leche caliente.", "cortado"],
          ["Flat White", 4500, "Espresso doble con leche vaporizada y una fina capa de microespuma.", "flat-white"],
          ["Cappuccino", 4700, "Espresso, leche vaporizada y abundante espuma de leche.", "cappuccino"],
          ["Latte", 4700, "Espresso combinado con leche vaporizada y una fina capa de espuma.", "latte"],
        ],
      },
      {
        slug: "cafes-especiales",
        name: "Especiales",
        items: [
          ["Moccha", 5500, "Espresso, chocolate y leche vaporizada. Una combinación cremosa e intensa.", "mocha"],
          ["En Compañía Coffee", 8500, "Una creación especial de la casa.", "en-compania-coffee"],
          ["Irish Coffee", 8500, "Café caliente con whisky, azúcar y una capa de crema.", "irish-coffee"],
          ["Matcha Latte", 6000, "Té verde japonés en polvo, preparado con leche vaporizada. Suave y cremoso."],
          ["Golden Milk", 6000, "Bebida a base de leche y cúrcuma, con notas especiadas de jengibre y canela."],
        ],
      },
      {
        slug: "cafes-frios",
        name: "Café frío",
        items: [
          ["Iced Coffee", 5700, "Café servido con hielo, refrescante y aromático.", "iced-coffee"],
          ["Frappuccino", 7000, "Bebida fría de café, leche y hielo, de textura cremosa y frappé.", "frappuccino"],
          ["Cold Brew", 6000, "Café infusionado en agua fría durante varias horas. Suave y refrescante.", "cold-brew"],
          ["Iced Latte", 5700, "Espresso con leche fría y hielo.", "iced-latte"],
        ],
      },
      {
        slug: "chocolatada",
        name: "Chocolatada",
        items: [
          ["Leche con chocolate", 4800, "Servida fría o caliente.", "chocolatada"],
          ["Adicional de leche vegetal", 1500],
        ],
      },
      {
        slug: "te",
        name: "Té",
        items: [
          ["Variedades de té", 4700, "Consultar variedades disponibles.", "tes"],
          ["Té frío", 4700, "Infusión de té servida fría, ideal para refrescarse.", "te-frio"],
        ],
      },
    ],
  },
  {
    slug: "sandwiches",
    items: [
      ["J&Q En Compañía", 9800, "Jamón y queso en pan brioche.", "jamon-y-queso"],
      ["Mortadella", 16500, "Mortadela con pistachos, pesto de albahaca, rúcula y cremoso de ricota."],
      ["Opción vegetariana", 14500, "Tomate seco confitado, pesto de albahaca, rúcula y cremoso de ricota."],
    ],
  },
  {
    slug: "desayunos-y-brunch",
    items: [
      ["Bowl de yogurt, granola y fruta fresca", 9500, "Yogurt casero y granola casera.", "bowl-de-yogur"],
      ["Desayuno En Compañía", 19500, "Pan de molde, palta, queso, jamón, fruta, infusión a elección y jugo."],
      ["French toast", 14500, "Crema batida y fruta de estación.", "french-toast"],
      ["Huevos benedictinos en pan brioche", 17000, "Panceta, huevos poché y salsa holandesa.", "huevos-benedictinos"],
      ["Tostadas", 5000, "Con mermelada, queso crema o manteca.", "tostadas"],
    ],
  },
  {
    slug: "pasteleria",
    description: "Opciones fuera de carta. Disponibles de jueves a domingo.",
    items: [
      ["Budines", 6500, "Variedades del día.", "budin"],
      ["Cardamom Bun", 6500, "Bollo de cardamomo y azúcar morena."],
      ["Cookie de chocolate", 5500, "Con interior de ganache de chocolate.", "cookie"],
      ["Croissant", 4000, "Clásico hojaldre de masa laminada, dorado y crocante por fuera, suave y aireado por dentro.", "croissant"],
      ["Pain au Chocolat", 5000, "Masa hojaldrada de manteca, rellena de chocolate, con exterior crocante y corazón suave.", "pain-au-chocolat"],
      ["Torta del día", 6000, "Consultar variedad.", "torta"],
    ],
  },
  {
    slug: "tapeo-y-para-compartir",
    items: [
      ["Bowl de falafel con labneh", 17500, "Hummus de garbanzo, pickles, pepino fresco y hierbas.", "falafel-bowl"],
      ["Pincho", 16000, "Consultar variedad.", "pinchos-rotativos"],
      ["Platito charcutero", 20000, "Combinado con frutas, frutos secos, pickles."],
      ["Chicken Wings", 18500, "Salsa buffalo, teriyaki o salsa sweet and sour, sésamo y verdeo.", "alitas"],
      ["Croquetas", 14500, "Con alioli de sriracha, hechas a base de salsa blanca y queso tybo."],
    ],
  },
  {
    slug: "cocteleria",
    items: [
      ["Negroni", 12000, "Cinzano 30 ml · Beefeater 30 ml · Campari 30 ml. Garnish: piel de naranja exprimida.", "negroni"],
      ["Coffee Negroni", 15000, "Cinzano 30 ml · Beefeater 30 ml · Campari infusionado 30 ml. Garnish: piel de naranja exprimida."],
      ["Mr Negroni", 22000, "La Fuerza Sideral 30 ml · Monkey 47 30 ml · Campari 30 ml. Garnish: piel de naranja exprimida."],
      ["Old Fashioned", 15000, "Wild Turkey 60 ml · almíbar 5 ml · Angostura 2 dashes. Garnish: piel de naranja exprimida.", "old-fashioned"],
      ["Manhattan", 14000, "Wild Turkey 50 ml · Punt e Mes 20 ml · Angostura 2 dashes. Garnish: piel de naranja exprimida."],
      // En la carta dice "$1.5000": se toma $15.000 (a confirmar con el local).
      ["Penicillin", 15000, "Red Label 60 ml · jugo de limón 25 ml · jarabe de jengibre y miel 25 ml. Garnish: terminar con láminas de jengibre."],
      ["Paloma", 13000, "José Cuervo Añejo 60 ml · jugo de lima 15 ml · pomelo 75 ml · soda 15 ml. Garnish: chili rim y rodaja de pomelo.", "paloma"],
      ["Margarita clásica", 13500, "José Cuervo Silver 50 ml · triple sec 25 ml · jugo de lima 25 ml. Garnish: salt rim.", "margarita"],
      ["Daiquiri clásico", 12000, "Havana Club 3 años 60 ml · jugo de lima 25 ml · sirope simple 15 ml.", "daiquiri"],
      ["Mint Julep", 13500, "Wild Turkey 60 ml · sirope simple 10 ml · menta 8 hojas. Garnish: menta y hielo picado."],
      ["Cynar Julep", 11000, "Cynar 60 ml · sirope simple 10 ml · menta 8 hojas · pomelo. Garnish: menta y hielo picado."],
      ["Mojito cubano", 12000, "Havana Club 3 años 45 ml · jugo de lima 20 ml · sirope simple 15 ml · soda 60 ml. Garnish: menta y rodaja de lima."],
      ["Whisky Sour", 14000, "Wild Turkey 60 ml · jugo de limón 25 ml · sirope simple 15 ml · clara de huevo 20 ml. Garnish: 2 dashes de Angostura.", "whiskey-sour"],
      ["New York Sour", 15500, "Wild Turkey 60 ml · jugo de limón 25 ml · sirope simple 15 ml · clara de huevo 20 ml. Garnish: float de vermut Punt e Mes 25 ml."],
      ["Pisco Sour", 14000, "Pisco Quebranta 60 ml · jugo de lima 25 ml · sirope simple 15 ml · clara de huevo 20 ml. Garnish: 2 dashes de Angostura.", "pisco-sour"],
      ["Moscow Mule", 13000, "Absolut 45 ml · jugo de lima 25 ml · ginger beer 100 ml. Garnish: hojas de menta y rodaja de lima."],
      ["Aperol Spritz", 13000, "Aperol 50 ml · Prosecco 90 ml · soda 15 ml. Garnish: rodaja de naranja.", "aperol-spritz"],
      ["Hugo", 14000, "St-Germain 50 ml · Prosecco 90 ml · soda 15 ml. Garnish: punta de menta y menta en el vaso."],
      ["Martini", 15000, "Martini Extra Dry 25 ml · Bombay Sapphire 75 ml. Garnish: aceitunas verdes.", "martini"],
      ["Espresso Martini", 15000, "Absolut 45 ml · licor Tía María 25 ml · espresso 30 ml · sirope simple 5 ml. Garnish: 3 granos de café."],
      ["Bloody Mary", 13000, "Absolut 50 ml · limón 25 ml · Bloody Mary mix 10 ml · Britvic Tomato. Garnish: aceituna en palillo, pickle de zanahoria y dashes de celery.", "bloody-mary"],
      ["En Compañía Sour", 16000, "Wild Turkey 60 ml · jugo de limón 15 ml · jugo de naranja 15 ml · clara de huevo 25 ml · La Fuerza 25 ml (vermouth float).", "en-compania-sour"],
      ["Fernet con coca", 9200, "Fernet Branca 60 ml · top off Coca-Cola.", "fernet"],
    ],
  },
  {
    slug: "bebidas",
    name: "Bebidas",
    moments: ["morning", "midday", "evening"],
    subs: [
      {
        slug: "bebidas-sin-alcohol",
        name: "Sin alcohol",
        items: [
          ["Britvic Ginger Ale", 5000], ["Britvic Ginger Beer", 6200], ["Britvic Tomato Juice", 8600],
          ["Britvic Tonic Water", 4400], ["Britvic Tonic Water Low Calorie", 3300], ["Coca-Cola", 4700],
          ["Coca-Cola Zero", 4700], ["Fanta Naranja", 4700], ["Red Bull", 7800],
          ["Schweppes Ginger Ale", 4700], ["Schweppes Pomelo Zero", 4700], ["Schweppes Tónica", 4700],
          ["Sprite", 4700], ["Sprite Zero", 4700], ["Red Bull Summer Edition White Peach", 9300],
        ],
      },
      {
        slug: "cervezas",
        name: "Cervezas",
        items: [
          ["Heineken Cero", 6800], ["Stella Artois", 7700], ["Patagonia Amber Lager (473 ml)", 7700],
          ["Stella Artois Pure Gold (473 ml)", 7700], ["Stella Artois Noire (473 ml)", 7700],
          ["Corona (473 ml)", 8300], ["Corona 0.0 (473 ml)", 8300],
        ],
      },
    ],
  },
  {
    slug: "destilados",
    name: "Destilados",
    description: "Shot (45 ml).",
    moments: ["evening"],
    subs: [
      ["destilados-vermouth", "Vermouth", [["Antica Formula", 19000], ["Carpano Rosso", 6000], ["Cinzano", 6000], ["La Fuerza Blanco", 5200], ["La Fuerza Rojo", 5200], ["La Fuerza Sideral", 7100], ["Martini Bianco", 6000], ["Martini Extra Dry", 6500], ["Martini Rosso", 6000], ["Punt e Mes", 7000], ["Vermut del Infinito Blanco", 5000], ["Vermut del Infinito Rojo", 5000]]],
      ["destilados-gin", "Gin", [["Beefeater", 7000], ["Bombay Sapphire", 10500], ["Gin Mare", 23000], ["Hendricks", 17000], ["Malfy Gin Rosa", 12500], ["Malfy Originale", 12500], ["Monkey 47", 23000], ["Tanqueray London Dry", 9800], ["Tanqueray Sevilla", 10000], ["The Botanist", 17000]]],
      ["destilados-rum", "Rum", [["Bacardí Carta Blanca", 8000], ["Bacardí Carta Oro", 8000], ["Diplomático Reserva Exclusiva", 29000], ["Havana Club 3 años", 4400], ["Havana Club 7 años", 9300], ["Planteray 3 Stars", 16000], ["Planteray Original Dark", 16000], ["Planteray Stiggins Pineapple", 20000]]],
      ["destilados-pisco", "Pisco", [["Pisco 1615 Acholado", 19000], ["Pisco 1615 Quebranta", 19000]]],
      ["destilados-whisky", "Whisky", [["Glenfiddich 12", 31500], ["Glenfiddich 15 Solera", 46000], ["Glenfiddich 18", 58000], ["Glenlivet 12", 18000], ["Glenlivet 15", 29500], ["Hibiki Suntory", 53500], ["Jack Daniel's Blackberry", 11000], ["Jack Daniel's Fire Red", 11000], ["Jack Daniel's Old No. 7", 11000], ["Jameson", 7400], ["Jim Beam Black", 14500], ["Jim Beam White Label", 11500], ["Johnnie Walker Black Label 12", 11000], ["Johnnie Walker Red Label", 6600], ["Lagavulin 16", 54500], ["Macallan Triple Cask 12 Años", 37500], ["Maker's Mark", 17000]]],
      ["destilados-tequila", "Tequila", [["1800 Reserva Silver", 7000], ["1800 Reserva Reposado", 10000], ["1800 Reserva Añejo", 11000], ["1800 Reserva Cristalino", 24000], ["Clase Azul", 83000], ["Don Julio 1942 Añejo", 85500], ["José Cuervo Reposado", 12500], ["José Cuervo Silver", 12500]]],
      ["destilados-vodka", "Vodka", [["Absolut", 6500], ["Grey Goose", 23000], ["Vodka Beluga Noble", 19000]]],
      ["destilados-liqueur", "Liqueur", [["Jägermeister", 8200]]],
      ["destilados-cachaca", "Cachaça", [["Velho Barreiro", 7000]]],
    ].map(([slug, name, items]) => ({ slug, name, items })),
  },
];

const q = (v) => (v == null ? "null" : `'${String(v).replace(/'/g, "''")}'`);
const cats = []; // [slug, parentSlug, name|null, description|undefined, moments|null, sort]
const prods = []; // [slug, categorySlug, name, description, price, sort]
const seen = new Set();
const addItems = (catSlug, items) =>
  items.forEach(([name, price, desc, existing], i) => {
    let slug = existing ?? slugify(name);
    if (catSlug.startsWith("destilados-") && !existing) slug = `${catSlug.replace("destilados-", "")}-${slugify(name)}`;
    if (seen.has(slug)) throw new Error("slug repetido " + slug);
    seen.add(slug);
    prods.push([slug, catSlug, name, desc ?? null, price, i]);
  });
CARTA.forEach((c, i) => {
  cats.push([c.slug, null, c.name ?? null, c.description, c.moments ?? null, i]);
  if (c.items) addItems(c.slug, c.items);
  (c.subs ?? []).forEach((s, j) => {
    cats.push([s.slug, c.slug, s.name, undefined, null, j]);
    addItems(s.slug, s.items);
  });
});

const sql = `-- =============================================================================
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
${cats
  .map(
    ([s, p, n, d, m, o]) =>
      `  (${q(s)}, ${q(p)}, ${q(n)}, ${q(d)}, ${d !== undefined}, ${m ? `'{${m.join(",")}}'` : "null"}, ${o})`,
  )
  .join(",\n")};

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
${prods.map(([s, c, n, d, p, o]) => `  (${q(s)}, ${q(c)}, ${q(n)}, ${q(d)}, ${p}, ${o})`).join(",\n")};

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
`;

writeFileSync("supabase/migrations/20261127210000_carta_impresa.sql", sql);
console.log(`ok: ${cats.length} secciones, ${prods.length} productos`);
