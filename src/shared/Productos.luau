--!strict
-- Entrega 8 · Lo que se compra con Robux y con gemas.
-- Los «id» de Roblox (productId / passId) los llena herramientas/crear_productos.py al crearlos en Roblox;
-- mientras estén en 0, ese producto no aparece en el juego.
local Productos = {}

-- 💠 Gemas: la moneda que se compra con Robux (productos de desarrollador: se pueden comprar varias veces)
Productos.GEMAS = {
	{ id = "gemas100", nombre = "100 gemas", gemas = 100, robux = 25, productId = 3746912410 },
	{ id = "gemas450", nombre = "450 gemas", gemas = 450, robux = 99, productId = 3746912414, etiqueta = "+12 % extra" },
	{ id = "gemas1000", nombre = "1,000 gemas", gemas = 1000, robux = 199, productId = 3746912421, etiqueta = "+25 % extra" },
	{ id = "gemas2800", nombre = "2,800 gemas", gemas = 2800, robux = 499, productId = 3746912427, etiqueta = "¡El mejor precio!" },
}

-- 🎁 Paquete de inicio: solo se puede comprar una vez por jugador
Productos.INICIO = {
	id = "inicio", nombre = "Paquete de inicio", robux = 99, productId = 3746912430,
	dinero = 2500, premium = 5, gemas = 300,
	desc = "$2,500 + 5 sobres Premium + 300 gemas (solo una vez)",
}

-- 🎫 Pases: se compran una vez y son para siempre
Productos.PASES = {
	{ id = "vip", nombre = "VIP 👑", robux = 249, passId = 2126518991,
		desc = "+20 % de dinero en cada venta, un sobre Premium de regalo cada día y la etiqueta 👑 VIP" },
	{ id = "xp2", nombre = "Experiencia x2 🚀", robux = 199, passId = 2126550965,
		desc = "Ganas el doble de experiencia en todo: subes de nivel el doble de rápido" },
	{ id = "gradeador", nombre = "Gradeador Pro 🏅", robux = 149, passId = 2124189158,
		desc = "Todos tus sobres de gradeo regresan al día siguiente, sin pagar el servicio Exprés" },
}

-- 💠 Lo que se compra con gemas dentro del juego.
-- aleatorio = es un objeto al azar (sobre). restringido = con él se compran sobres (dinero).
-- En los países donde la ley no permite objetos al azar pagados (PolicyService), ninguno de los dos se vende.
Productos.TIENDA_GEMAS = {
	{ id = "premium", nombre = "Sobre Premium", gemas = 25, sobre = "premium", aleatorio = true, desc = "Va a tus sobres de regalo" },
	{ id = "premium5", nombre = "5 sobres Premium", gemas = 110, sobre = "premium", cantidad = 5, aleatorio = true, desc = "Ahorras 15 gemas" },
	{ id = "dinero", nombre = "$500 para tu tienda", gemas = 40, dinero = 500, restringido = true, desc = "Dinero al instante" },
	{ id = "dinero5", nombre = "$3,000 para tu tienda", gemas = 200, dinero = 3000, restringido = true, desc = "Ahorras 40 gemas" },
	{ id = "gradeoYa", nombre = "Gradeo ya", gemas = 15, gradeoYa = true, restringido = true, desc = "Tu sobre de gradeo más próximo regresa hoy" },
}

-- Búsquedas rápidas
Productos.porProducto = {} :: { [number]: any }
Productos.porPase = {} :: { [string]: any }
Productos.porGemas = {} :: { [string]: any }
function Productos.indexar()
	table.clear(Productos.porProducto)
	for _, g in ipairs(Productos.GEMAS) do if g.productId ~= 0 then Productos.porProducto[g.productId] = g end end
	if Productos.INICIO.productId ~= 0 then Productos.porProducto[Productos.INICIO.productId] = Productos.INICIO end
	for _, p in ipairs(Productos.PASES) do Productos.porPase[p.id] = p end
	for _, x in ipairs(Productos.TIENDA_GEMAS) do Productos.porGemas[x.id] = x end
end
Productos.indexar()

return Productos
