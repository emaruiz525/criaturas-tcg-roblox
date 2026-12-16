--!nocheck
-- Entrega 5: niveles y experiencia, misiones del día, recompensas diarias (racha de 7 días), logros,
-- sobres de regalo, exclusivo del día, empleado, decoración (ambiente) y calificación de la tienda.
-- Reglas copiadas de la web: Game.js (addXP, xpNeeded, LOGROS, EXCLUSIVOS, empleado), data/retencion.js,
-- data/mejoras.js (DECOR, ambiente) y data/cards.js (UNLOCKS). La calificación es nueva (idea de My Trading Card Shop).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sobres = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Sobres"))

local P = {}

local function r2(v) return math.floor(v * 100 + 0.5) / 100 end

-- ===== Niveles =====
function P.xpNecesaria(l) return 40 + 30 * l + 8 * l * l end -- web: xpNeeded
P.DESBLOQUEOS = { -- web: UNLOCKS (adaptado a lo que ya existe en Roblox)
	[2] = "Entregas más rápidas · decoración en 🛠️ Construir",
	[3] = "Sobre Premium (mejores probabilidades)",
	[4] = "Gradeo exprés",
	[5] = "Contratar empleados: Toño surte los estantes · vitrina de colección personal (clientes VIP 💎)",
	[6] = "Más clientes al mismo tiempo · contratar a Lupita, la cajera",
	[7] = "Más decoración para tu tienda · contratar a Beto, surtidor veloz",
	[8] = "Coleccionistas VIP: vienen más seguido y pagan más por tus gradeadas · contratar a Sofi, la promotora",
	[9] = "Contratar a Renata (repone tu mesa de sueltas) y a Gabo (cajero exprés)",
}

-- ===== Misiones (web: retencion.js) =====
-- Misiones diarias: duran un día real (cambian a las 00:00 UTC), así que piden ~20-30 minutos de juego
-- (unos 5 días de tienda de 4 minutos). Un día de tienda da más o menos 10 + 2×nivel clientes atendidos.
P.MISIONES_VERSION = 3 -- 3: misión extra con amigos (7.13)
P.MISIONES = {
	{ id = "packs", txt = "Vende {n} sobres", key = "packs", meta = function(l) return 60 + 12 * l end },
	{ id = "served", txt = "Atiende a {n} clientes", key = "served", meta = function(l) return 45 + 9 * l end },
	{ id = "exact", txt = "Da el cambio exacto {n} veces", key = "exact", meta = function(l) return 20 + 4 * l end },
	{ id = "income", txt = "Cobra ${n} en ventas", key = "income", meta = function(l) return 400 + 120 * l end },
	{ id = "abiertos", txt = "Abre {n} sobres para tu colección", key = "abiertos", meta = function(l) return math.min(20, 8 + l) end },
	{ id = "singles", txt = "Vende {n} cartas sueltas en la mesa", key = "singles", meta = function(l) return math.min(15, 5 + l) end },
	{ id = "grade", txt = "Manda a gradear {n} cartas", key = "gradeados", meta = function(l) return math.min(5, 2 + math.floor(l / 3)) end, min = 2 },
	{ id = "duelos", txt = "Gana {n} duelos (práctica, torneo o contra otros)", key = "duelosGanados", meta = function() return 3 end, min = 2 },
	{ id = "reciclar", txt = "Recicla {n} cajas vacías", key = "cajasTiradas", meta = function(l) return 6 + math.floor(l / 2) end },
}
-- Misión extra con amigos (7.13): una al día desde el nivel 2; no cuenta para el sobre de regalo de las 3
P.MISIONES_AMIGO = {
	{ id = "jugarAmigo", txt = "👫 Extra: juega un duelo contra un amigo", key = "duelosAmigo", meta = function() return 1 end },
	{ id = "ganarAmigo", txt = "👫 Extra: gana un duelo contra un amigo", key = "duelosAmigoGanados", meta = function() return 1 end },
}
-- 7.16 · Misiones de bienvenida: el primer día de un jugador nuevo son cortitas (la primera misión normal
-- tardaba ~20 minutos y un niño se iba antes). Desde el día siguiente vuelven las normales de 20–30 minutos.
P.MISIONES_BIENVENIDA = {
	{ id = "b_packs", txt = "🎁 Bienvenida: vende {n} sobres", key = "packs", meta = function() return 5 end },
	{ id = "b_abiertos", txt = "🎁 Bienvenida: abre {n} sobres para tu colección", key = "abiertos", meta = function() return 2 end },
	{ id = "b_exact", txt = "🎁 Bienvenida: da el cambio exacto {n} veces", key = "exact", meta = function() return 3 end },
}
P.XP_SOBRE = 3 -- 7.16: experiencia por cada sobre que abres para tu colección
local MISION = {}; for _, m in ipairs(P.MISIONES) do MISION[m.id] = m end
for _, m in ipairs(P.MISIONES_BIENVENIDA) do MISION[m.id] = m end
for _, m in ipairs(P.MISIONES_AMIGO) do MISION[m.id] = m end -- se borró por error en 85ebdc4 y rompía «ver»
function P.premioMision(l) return { dinero = 40 + 12 * l, xp = 25 + 8 * l } end -- más premio porque piden más juego

-- ===== Recompensas diarias (web: RACHA; se repite cada 7 días) =====
P.RACHA = {
	{ dinero = 25, txt = "$25" }, { origen = 1, txt = "1 sobre Origen" }, { dinero = 50, txt = "$50" }, { origen = 2, txt = "2 sobres Origen" },
	{ dinero = 80, txt = "$80" }, { premium = 1, txt = "1 sobre Premium" }, { premium = 2, dinero = 100, txt = "2 Premium + $100" },
}

-- ===== Logros (web: LOGROS; «Buen trato» es nuevo, para el multijugador) =====
P.LOGROS = {
	{ id = "clientes", tit = "Tendero", txt = "Atiende {m} clientes", metas = { 25, 150, 600 }, premio = { 40, 150, 500 }, v = function(p) return p.acum.served or 0 end },
	{ id = "ventas", tit = "Buen negocio", txt = "Vende ${m} en total", metas = { 500, 5000, 25000 }, premio = { 50, 200, 800 }, v = function(p) return math.floor(p.acum.income or 0) end },
	{ id = "sobres", tit = "Abridor de sobres", txt = "Abre {m} sobres", metas = { 10, 60, 250 }, premio = { 30, 120, 400 }, v = function(p) return p.sobresAbiertos or 0 end },
	{ id = "album", tit = "Coleccionista", txt = "Ten {m} cartas distintas del Set Origen", metas = { 30, 120, 206 }, premio = { 60, 250, 1500 }, v = function(p, unicas) return unicas or 0 end },
	{ id = "exacto", tit = "Cajero estrella", txt = "Cobra {m} veces sin errores", metas = { 20, 120, 500 }, premio = { 30, 120, 400 }, v = function(p) return p.acum.exact or 0 end },
	{ id = "gradeo", tit = "Ojo de experto", txt = "Manda a gradear {m} cartas", metas = { 1, 10, 40 }, premio = { 25, 120, 450 }, v = function(p) return p.acum.gradeados or 0 end },
	{ id = "duelos", tit = "Duelista", txt = "Gana {m} duelos", metas = { 3, 20, 80 }, premio = { 30, 150, 500 }, v = function(p) return p.acum.duelosGanados or 0 end },
	{ id = "intercambios", tit = "Buen trato", txt = "Haz {m} intercambios con otros jugadores", metas = { 1, 10, 40 }, premio = { 25, 120, 400 }, v = function(p) return p.acum.intercambios or 0 end },
	{ id = "reciclar", tit = "Tienda limpia", txt = "Recicla {m} cajas vacías", metas = { 5, 30, 120 }, premio = { 20, 80, 300 }, v = function(p) return p.acum.cajasTiradas or 0 end },
}
P.MEDALLA = { "Bronce", "Plata", "Oro" }

-- ===== Exclusivo del día (web: EXCLUSIVOS) =====
P.EXCLUSIVOS = {
	{ id = "premium25", tit = "Caja Premium con 25 % de descuento", tipo = "premium", cajas = 1, n = 10, desc = 0.25, nivel = 3 },
	{ id = "origen12", tit = "Caja Origen con 12 sobres al precio de 10", tipo = "origen", cajas = 1, n = 12, desc = 1 - 10 / 12 },
	{ id = "lote3", tit = "3 cajas Origen con 15 % de descuento", tipo = "origen", cajas = 3, n = 10, desc = 0.15 },
	{ id = "temporada20", tit = "Caja Navideña con 20 % de descuento", tipo = "navidad", cajas = 1, n = 10, desc = 0.2, temporada = true },
}

-- ===== Decoración (web: DECOR; sin las de la Sala 2, que no existe en Roblox) =====
P.DECOR = {
	{ id = "poster_set", nombre = "Póster «Set Origen»", desc = "La portada del set en la pared", costo = 15, nivel = 1, amb = 1 },
	{ id = "tapete", nombre = "Tapete de bienvenida", desc = "Recibe a tus clientes en la entrada", costo = 30, nivel = 2, amb = 1 },
	{ id = "plantas", nombre = "Plantas en la entrada", desc = "Dos macetas grandes junto a la puerta", costo = 50, nivel = 2, amb = 1 },
	{ id = "poster_despertar", nombre = "Póster «Despertar»", desc = "Para presumir las cartas Despertar", costo = 20, nivel = 2, amb = 1 },
	{ id = "bocina", nombre = "Bocina con música", desc = "Música tranquila en la tienda", costo = 80, nivel = 3, amb = 2 },
	{ id = "banca", nombre = "Banca para la fila", desc = "Los clientes aguantan más esperando en la caja", costo = 90, nivel = 3, amb = 2 },
	{ id = "poster_premium", nombre = "Póster «Sobre Premium»", desc = "Anuncia el sobre Premium", costo = 25, nivel = 3, amb = 1 },
	{ id = "neon", nombre = "Letrero de neón", desc = "Un neón que brilla en el ventanal", costo = 140, nivel = 4, amb = 2 },
	{ id = "figura", nombre = "Figura gigante de criatura", desc = "Una figura tamaño real de una Mítica", costo = 220, nivel = 5, amb = 3 },
	{ id = "arcade", nombre = "Máquina de arcade", desc = "A los niños les encanta", costo = 300, nivel = 6, amb = 3 },
}
local DECOR = {}; for _, d in ipairs(P.DECOR) do DECOR[d.id] = d end

-- ===== Ampliación y muebles (idea de My Trading Card Shop) =====
-- La ampliación abre una Sala de juego al fondo del local (puerta al fondo a la derecha). Ahí van las mesas
-- de juego (los clientes pagan por jugar) y dos estantes más.
P.AMPLIACION = { id = "sala", nombre = "Sala de juego (ampliación)", desc = "Abre un cuarto al fondo del local: caben 4 mesas de juego y 2 estantes más", costo = 1500, nivel = 4 }
P.MUEBLES = {
	{ id = "mesa1", tipo = "mesa", nombre = "Mesa de juego 1", desc = "Los clientes pagan por jugar cartas aquí y tú te quedas con la tarifa", costo = 400, nivel = 4 },
	{ id = "mesa2", tipo = "mesa", nombre = "Mesa de juego 2", desc = "Otra mesa: más gente jugando al mismo tiempo", costo = 500, nivel = 4, requiere = "mesa1" },
	{ id = "mesa3", tipo = "mesa", nombre = "Mesa de juego 3", desc = "Más mesas, más tarifas", costo = 650, nivel = 6, requiere = "mesa2" },
	{ id = "mesa4", tipo = "mesa", nombre = "Mesa de juego 4", desc = "La sala llena de jugadores", costo = 800, nivel = 8, requiere = "mesa3" },
	{ id = "estante5", tipo = "estante", nombre = "Estante 5 (en la sala)", desc = "16 sobres más a la venta", costo = 450, nivel = 5 },
	{ id = "estante6", tipo = "estante", nombre = "Estante 6 (en la sala)", desc = "Otros 16 sobres a la venta", costo = 600, nivel = 7, requiere = "estante5" },
	{ id = "vitrina2", tipo = "vitrina", nombre = "Vitrina 2 (zona de coleccionistas)", desc = "6 gradeadas más a la venta para los coleccionistas", costo = 900, nivel = 7, zona = true },
	{ id = "mesaSueltas2", tipo = "sueltas", nombre = "Mesa de sueltas 2 (zona de coleccionistas)", desc = "8 cartas sueltas más a la venta", costo = 600, nivel = 7, zona = true },
	-- 7.16: va en el local principal (no necesita la Sala de juego)
	{ id = "coleccion", tipo = "coleccion", nombre = "Vitrina de colección personal", desc = "Presume hasta 6 gradeadas que NO están a la venta; de vez en cuando llega un cliente VIP 💎 que te ofrece comprarte una", costo = 600, nivel = 5, sinSala = true },
}
-- Segunda ampliación (7.11b): un cuarto al fondo de la Sala de juego para coleccionistas
P.AMPLIACION2 = { id = "zona", nombre = "Zona de coleccionistas (2ª ampliación)", desc = "Un cuarto al fondo de la Sala de juego: caben una vitrina y una mesa de sueltas más", costo = 3000, nivel = 7 }
-- Al vender un mueble o adorno te regresan la mitad de lo que costó
function P.reembolso(costo) return math.floor(costo * 0.5) end

-- ===== Torneos en tu tienda (7.11b): 8 jugadores pagan inscripción; tú pagas el premio al campeón =====
P.TORNEOS = {
	{ id = "barrio", nombre = "Torneo de barrio", insc = 6, premio = 30, nivel = 4, mesas = 1, xp = 25, desc = "Para empezar: los vecinos del barrio" },
	{ id = "semanal", nombre = "Torneo semanal", insc = 15, premio = 80, nivel = 6, mesas = 2, xp = 40, desc = "Jugadores de toda la ciudad" },
	{ id = "gran", nombre = "Gran torneo", insc = 30, premio = 150, nivel = 8, mesas = 3, cal = 4, xp = 60, desc = "Solo para tiendas con buena fama (4 ★ o más)" },
}
P.TORNEO = {}; for _, t in ipairs(P.TORNEOS) do P.TORNEO[t.id] = t end
-- Torneo personalizado: tú pones inscripción y premio (dinero y, si quieres, una gradeada de tu vitrina).
-- No se llena de inmediato: los jugadores se van inscribiendo mientras tu tienda está abierta, y qué tan
-- rápido depende de qué tan buen negocio es para ellos (premio total contra lo que pagan entre los 8).
P.TORNEO_PERSONAL = {
	nivel = 4, mesas = 1,
	inscripciones = { 1, 2, 3, 5, 8, 10, 15, 20, 30, 40, 50, 75, 100, 150, 200, 300, 500, 750 }, -- 7.16: para premios grandes
	premios = { 0, 5, 10, 20, 30, 50, 75, 100, 150, 200, 300, 400, 500, 750, 1000, 1500, 2000, 3000, 5000 }, -- 7.16: hasta $5,000
}
-- Cuántos jugadores se inscriben por segundo de tienda abierta (14 dic, regla de Emmanuel):
-- el torneo sirve para mover cartas caras con una ganancia razonable, máximo ~20 % sobre el premio.
--   ganancia = (inscripción × 8 − premio total) ÷ premio total
--   0 % o menos → se llena en medio día · hasta 20 % → en un día · 35 % → varios días · 50 % o más → nadie
function P.margenTorneo(atractivo) return 1 / math.max(atractivo, 0.001) - 1 end
function P.ritmoInscripcion(atractivo, cal)
	local m = P.margenTorneo(atractivo)
	local dia = 8 / 240
	local r
	if m <= 0 then r = dia * 2
	elseif m <= 0.2 then r = dia * (2 - m / 0.2)
	elseif m < 0.5 then local x = (0.5 - m) / 0.3; r = dia * x * x
	else r = 0 end
	return r * (1 + ((cal or 3) - 3) * 0.08)
end
function P.textoAtractivo(atractivo)
	local m = P.margenTorneo(atractivo)
	if m <= 0 then return "🔥 Se llena en medio día (no ganas, pero mueves la carta rápido)" end
	if m <= 0.2 then return string.format("😀 Ganancia sana (%d %%): se llena en un día", math.floor(m * 100 + 0.5)) end
	if m <= 0.35 then return string.format("😐 Ganancia alta (%d %%): tarda varios días", math.floor(m * 100 + 0.5)) end
	if m < 0.5 then return string.format("🥶 Ganancia muy alta (%d %%): casi nadie se inscribe", math.floor(m * 100 + 0.5)) end
	return "🚫 Nadie se inscribe: quieres ganar más de la mitad del premio (lo sano es hasta 20 %)"
end
P.NOMBRES_TORNEO = { "Leo", "Vale", "Iker", "Ximena", "Toto", "Renata", "Mateo", "Sofía", "Emi", "Dani", "Santi", "Regina", "Bruno", "Camila", "Diego", "Ana Pau", "Chuy", "Fer", "Moni", "Rodri" }

-- ===== Mercancía para la caja (7.12): los clientes la agregan a su compra al pagar =====
-- costo = lo que te cuesta cada pieza; precio = lo que paga el cliente; prob = qué tanto se antoja
P.MAX_MERCANCIA = 40
P.MERCANCIA = {
	{ id = "botanas", nombre = "Botanas", emoji = "🍿", costo = 1, precio = 2.5, lote = 20, nivel = 1, prob = 0.16 },
	{ id = "refrescos", nombre = "Refrescos", emoji = "🥤", costo = 1.5, precio = 3.5, lote = 20, nivel = 2, prob = 0.16 },
	{ id = "micas", nombre = "Micas protectoras", emoji = "🛡️", costo = 0.5, precio = 1.5, lote = 20, nivel = 3, prob = 0.06, probCarta = 0.45, desc = "Quien compra una carta suelta o gradeada casi siempre se lleva una" },
	{ id = "fundas", nombre = "Fundas (paquete)", emoji = "🗂️", costo = 2, precio = 5, lote = 20, nivel = 4, prob = 0.04, probSobres = 0.14, desc = "Se las llevan los que compran sobres" },
	{ id = "carpetas", nombre = "Carpetas para colección", emoji = "📒", costo = 5, precio = 12, lote = 10, nivel = 5, prob = 0.05 },
	{ id = "ciegas", nombre = "Cajas ciegas", emoji = "🎁", costo = 4, precio = 9, lote = 10, nivel = 6, prob = 0.05, probNino = 0.3, desc = "Una figura sorpresa de criatura; a los niños les encantan" },
}
P.MERC = {}; for _, m in ipairs(P.MERCANCIA) do P.MERC[m.id] = m end
P.FIGURAS = { "el Dragón de Ceniza 🐉", "la Zorra Lunar 🦊", "el Tiburón Voltio 🦈", "el Búho Arcano 🦉", "la Tortuga Volcán 🐢", "el Lobo de Escarcha 🐺", "¡la DORADA! ✨" }

-- ===== Habilidades por colección (7.12) =====
-- Ganas experiencia de una colección al vender sus sobres (1 por sobre) y al abrirlos (3 por sobre).
-- Cada 30 de experiencia = 1 punto; los puntos se gastan en 3 mejoras de esa colección (2 niveles cada una).
P.GRUPOS = {
	{ id = "origen", tipos = { "origen", "premium" } }, { id = "anime", tipos = { "anime" } }, { id = "futbol", tipos = { "futbol" } },
	{ id = "basquet", tipos = { "basquet" } }, { id = "navidad", tipos = { "navidad" } },
}
local GRUPO_DE = {}; for _, g in ipairs(P.GRUPOS) do for _, t in ipairs(g.tipos) do GRUPO_DE[t] = g.id end end
function P.grupoDe(tipo) return GRUPO_DE[tipo] end
P.XP_PUNTO = 30
P.MEJORAS = {
	{ id = "mayoreo", nombre = "Mayoreo", txt = "Cajas de esta colección %d %% más baratas", por = 8 },
	{ id = "fans", nombre = "Fans", txt = "Los clientes aguantan precios %d %% más altos en estos sobres", por = 10 },
	{ id = "extra", nombre = "Cajas extra", txt = "Cada caja trae %d sobre(s) de más", por = 1 },
}
P.COSTO_MEJORA = { 1, 2 } -- puntos para el nivel 1 y el nivel 2
function P.hab(p)
	p.hab = p.hab or {}
	p.hab.xp = p.hab.xp or {}; p.hab.gastados = p.hab.gastados or {}; p.hab.niv = p.hab.niv or {}
	return p.hab
end
function P.nivelMejora(p, tipo, mejora)
	local g = GRUPO_DE[tipo]; if not g then return 0 end
	local h = P.hab(p)
	return (h.niv[g] and h.niv[g][mejora]) or 0
end
function P.puntos(p, g)
	local h = P.hab(p)
	return math.floor((h.xp[g] or 0) / P.XP_PUNTO) - (h.gastados[g] or 0)
end
-- suma experiencia de una colección; avisa si ganaste un punto
function P.xpColeccion(p, tipo, n, avisar, nombre)
	local g = GRUPO_DE[tipo]; if not g then return end
	local h = P.hab(p)
	local antes = math.floor((h.xp[g] or 0) / P.XP_PUNTO)
	h.xp[g] = (h.xp[g] or 0) + n
	if math.floor(h.xp[g] / P.XP_PUNTO) > antes and avisar then avisar("⭐ ¡Ganaste un punto de habilidad de " .. (nombre or g) .. "! Úsalo en ⭐ Progreso → Habilidades") end
end
function P.mejorar(p, g, mejora)
	local h = P.hab(p)
	local def; for _, m in ipairs(P.MEJORAS) do if m.id == mejora then def = m end end
	if not def then return false, "Mejora inválida" end
	local ok = false; for _, x in ipairs(P.GRUPOS) do if x.id == g then ok = true end end
	if not ok then return false, "Colección inválida" end
	h.niv[g] = h.niv[g] or {}
	local nivel = h.niv[g][mejora] or 0
	if nivel >= #P.COSTO_MEJORA then return false, "Ya está al máximo" end
	local costo = P.COSTO_MEJORA[nivel + 1]
	if P.puntos(p, g) < costo then return false, string.format("Necesitas %d punto%s de esa colección", costo, costo > 1 and "s" or "") end
	h.gastados[g] = (h.gastados[g] or 0) + costo
	h.niv[g][mejora] = nivel + 1
	return true
end

-- ===== Clientes regulares (7.12): regresan si los tratas bien =====
P.REGULARES = {
	{ nombre = "Doña Mari", fav = "origen", emoji = "👵" }, { nombre = "Don Pepe", fav = "futbol", emoji = "👴" }, { nombre = "Lalo", fav = "anime", emoji = "🧑" },
	{ nombre = "Fer", fav = "basquet", emoji = "👩" }, { nombre = "El Profe", fav = "origen", emoji = "🧔" }, { nombre = "Karla", fav = "anime", emoji = "👧" },
	{ nombre = "Memo", fav = "futbol", emoji = "👦" }, { nombre = "Tía Lucha", fav = "navidad", emoji = "👩‍🦳" },
}

-- ===== Pintar la tienda (7.11b) =====
P.COSTO_PINTAR = 20
P.SUPERFICIES = { { id = "paredes", nombre = "Paredes" }, { id = "piso", nombre = "Piso" }, { id = "fachada", nombre = "Fachada" }, { id = "toldo", nombre = "Toldo" } }
P.COLORES = {
	{ "Crema", 255, 240, 220 }, { "Blanco", 250, 250, 250 }, { "Menta", 190, 235, 215 }, { "Cielo", 190, 220, 250 }, { "Lavanda", 220, 205, 250 },
	{ "Durazno", 255, 215, 185 }, { "Amarillo", 255, 230, 150 }, { "Gris", 200, 200, 210 }, { "Madera", 235, 220, 190 }, { "Café", 150, 105, 70 },
	{ "Morado", 70, 45, 140 }, { "Marino", 40, 50, 110 }, { "Bosque", 40, 110, 70 }, { "Rojo", 190, 60, 60 }, { "Naranja", 255, 122, 61 }, { "Carbón", 45, 45, 55 },
}
P.MUEBLE = {}; for _, m in ipairs(P.MUEBLES) do P.MUEBLE[m.id] = m end
-- Tarifa que paga cada jugador por usar una mesa (sube con tu calificación)
function P.tarifaMesa(p) return 2 + math.floor((p.nivel or 1) / 3) end
P.DECOR_ID = DECOR
P.SUELDO = 40 -- sueldo de Toño, por día (web)
-- Empleados (como en My Trading Card Shop): cada uno es mejor para algo. Se pueden contratar varios.
P.EMPLEADOS = {
	{ id = "tono", nombre = "Toño", genero = "hombre", nivel = 5, sueldo = 40, rol = "surtidor", velocidad = 1, txt = "Surtidor: va por las cajas de la plataforma y acomoda los sobres en los estantes" },
	{ id = "lupita", nombre = "Lupita", genero = "mujer", nivel = 6, sueldo = 55, rol = "cajera", velocidad = 1, txt = "Cajera: cobra en la caja con el cambio exacto (unos 2 segundos por cliente)" },
	{ id = "beto", nombre = "Beto", genero = "hombre", nivel = 7, sueldo = 60, rol = "surtidor", velocidad = 2, txt = "Surtidor veloz: acomoda el doble de rápido que Toño" },
	{ id = "sofi", nombre = "Sofi", genero = "mujer", nivel = 8, sueldo = 70, rol = "promotora", txt = "Promotora: invita gente desde la banqueta; llegan más clientes y aguantan más en la fila" },
	{ id = "renata", nombre = "Renata", genero = "mujer", nivel = 9, sueldo = 65, rol = "sueltas", txt = "Repone la mesa de sueltas con tus cartas repetidas, con las reglas que tú le pongas (de qué valor, cuántas copias dejar y a qué precio)" },
	{ id = "gabo", nombre = "Gabo", genero = "hombre", nivel = 9, sueldo = 90, rol = "cajera", velocidad = 3, txt = "Cajero exprés: cobra tres veces más rápido que Lupita. Si tienes a los dos, se turnan la fila" },
}
P.EMPLEADO = {}
-- Reglas de Renata para la mesa de sueltas (las cambias en 👥 Personal)
P.REGLAS_SUELTAS = { min = 1, max = 10, copias = 1, mult = 1 }
P.LIMITES_SUELTAS = { valores = { 0.5, 1, 2, 5, 10, 20, 50, 100, 200, 500 }, copias = { 1, 2, 3, 5 }, mult = { 0.8, 1, 1.3 } }
for _, e in ipairs(P.EMPLEADOS) do P.EMPLEADO[e.id] = e end

function P.asegurar(p)
	p.nivel = p.nivel or 1; p.xp = p.xp or 0
	p.acum = p.acum or {}
	p.logros = p.logros or {}
	p.racha = p.racha or { ultimo = nil, dias = 0, cobrado = true }
	p.sobresRegalo = p.sobresRegalo or { origen = 0, premium = 0 }
	p.decor = p.decor or {}
	p.ampliado = p.ampliado == true
	p.muebles = p.muebles or {}
	p.resenas = p.resenas or {}
	p.empleados = p.empleados or {}
	if p.empleado then p.empleados.tono = true; p.empleado = nil end -- antes solo existía Toño
end
function P.tiene(p, rol)
	for id in pairs(p.empleados or {}) do if P.EMPLEADO[id] and P.EMPLEADO[id].rol == rol then return true end end
	return false
end

function P.ambiente(p)
	local a = 0
	for _, id in ipairs(p.decor or {}) do a += (DECOR[id] and DECOR[id].amb or 0) end
	return a
end

-- ===== Experiencia =====
-- alSubir(nivel, premio, desbloqueo) lo pone init.server para avisar al jugador
function P.darXP(p, n, alSubir)
	if p.pases and p.pases.xp2 then n *= 2 end -- entrega 8 · pase Experiencia x2
	p.xp += n
	while p.xp >= P.xpNecesaria(p.nivel) and p.nivel < 40 do
		p.xp -= P.xpNecesaria(p.nivel); p.nivel += 1
		local premio = 15 * p.nivel
		p.dinero = r2(p.dinero + premio)
		p.sobresRegalo.origen = (p.sobresRegalo.origen or 0) + 1
		if alSubir then alSubir(p.nivel, premio, P.DESBLOQUEOS[p.nivel]) end
	end
end

-- ===== Días reales (00:00 UTC = 6 PM en CDMX, ver Reloj): misiones diarias y recompensas diarias =====
local Reloj = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Reloj"))
function P.hoyReal(segundos) return Reloj.fecha(segundos) end
-- Segundos que faltan para el cambio de día (00:00 UTC): ahí cambian las misiones
function P.faltaMedianoche() return Reloj.faltaMedianoche() end
-- Misiones nuevas cada día real (no cada día de la tienda). Regresa true si las cambió.
function P.revisarMisiones(p)
	local hoy = P.hoyReal()
	if not p.misiones or p.misiones.dia ~= hoy or (p.misiones.v or 1) < P.MISIONES_VERSION then P.nuevasMisiones(p, hoy); return true end
	-- 7.16: si ya cobró las 3 de bienvenida, ese mismo día le tocan las normales
	local ms = p.misiones
	if ms.lista[1] and string.sub(ms.lista[1].id, 1, 2) == "b_" then
		local todas = true
		for _, m in ipairs(ms.lista) do if not m.cobrada then todas = false end end
		if todas then P.nuevasMisiones(p, hoy); return true end
	end
	return false
end

-- ===== Misiones =====
function P.nuevasMisiones(p, dia)
	if not p.bienvenidaMisiones and (p.nivel or 1) <= 2 and (p.sobresAbiertos or 0) <= 4 then
		p.bienvenidaMisiones = true
		local lista = {}
		for _, m in ipairs(P.MISIONES_BIENVENIDA) do table.insert(lista, { id = m.id, meta = m.meta(p.nivel), hecha = false, cobrada = false }) end
		p.misiones = { dia = dia, lista = lista, bono = false, cont = {}, v = P.MISIONES_VERSION }
		return
	end
	p.bienvenidaMisiones = true
	local pool = {}
	for _, m in ipairs(P.MISIONES) do if (m.min or 1) <= p.nivel then table.insert(pool, m) end end
	local lista = {}
	while #lista < 3 and #pool > 0 do
		local m = table.remove(pool, math.random(1, #pool))
		table.insert(lista, { id = m.id, meta = m.meta(p.nivel), hecha = false, cobrada = false })
	end
	if p.nivel >= 2 then
		local m = P.MISIONES_AMIGO[math.random(1, #P.MISIONES_AMIGO)]
		table.insert(lista, { id = m.id, meta = m.meta(p.nivel), hecha = false, cobrada = false, extra = true })
	end
	p.misiones = { dia = dia, lista = lista, bono = false, cont = {}, v = P.MISIONES_VERSION }
end
function P.textoMision(m)
	local d = MISION[m.id]
	local t = string.gsub(d.txt, "{n}", tostring(m.meta))
	if m.meta > 1 and string.sub(t, -5) == "carta" then t ..= "s" end
	return t
end

-- Suma a un contador (del día y acumulado) y avisa misiones cumplidas
function P.sumar(p, key, n, avisar)
	p.acum[key] = (p.acum[key] or 0) + n
	local ms = p.misiones
	if not ms then return end
	ms.cont[key] = (ms.cont[key] or 0) + n
	for _, m in ipairs(ms.lista) do
		if not m.hecha and MISION[m.id].key == key and ms.cont[key] >= m.meta then
			m.hecha = true
			if avisar then avisar("🎯 ¡Misión cumplida! " .. P.textoMision(m) .. " · cóbrala en 🎯 Misiones") end
		end
	end
end

function P.cobrarMision(p, i, alSubir, avisar)
	local ms = p.misiones
	local m = ms and ms.lista[i]
	if not m or not m.hecha or m.cobrada then return false end
	local pr = P.premioMision(p.nivel)
	m.cobrada = true
	p.dinero = r2(p.dinero + pr.dinero)
	P.darXP(p, pr.xp, alSubir)
	local todas = true
	for _, x in ipairs(ms.lista) do if not x.cobrada and not x.extra then todas = false end end
	if todas and not ms.bono and not m.extra then
		ms.bono = true
		local t = p.nivel >= 3 and "premium" or "origen"
		p.sobresRegalo[t] = (p.sobresRegalo[t] or 0) + 1
		if avisar then avisar("🎁 ¡Completaste las 3 misiones! Bono: 1 sobre " .. (t == "premium" and "Premium" or "Origen") .. " de regalo en 📦 Sobres") end
	end
	return true, pr
end

-- ===== Recompensas diarias (días reales, 00:00 UTC) =====
function P.revisarRacha(p)
	local ahora = os.time()
	local hoy, ayer = P.hoyReal(ahora), P.hoyReal(ahora - 86400)
	local r = p.racha
	-- por si una fecha guardada quedó adelante (cambio de regla), se toma como hoy para no romper la racha
	if r.ultimo and r.ultimo > hoy then r.ultimo = hoy end
	if r.ultimo ~= hoy then
		r.dias = (r.ultimo == ayer) and (r.dias + 1) or 1
		r.ultimo = hoy; r.cobrado = false
	end
	return not r.cobrado
end
function P.premioRacha(dias) return P.RACHA[((math.max(1, dias) - 1) % 7) + 1] end
function P.cobrarRacha(p)
	local r = p.racha
	if r.cobrado then return false end
	local pr = P.premioRacha(r.dias)
	r.cobrado = true
	if pr.dinero then p.dinero = r2(p.dinero + pr.dinero) end
	if pr.origen then p.sobresRegalo.origen += pr.origen end
	if pr.premium then p.sobresRegalo.premium += pr.premium end
	return true, pr
end

-- ===== Logros =====
local function nivelLogro(L, p, unicas)
	local v, n = L.v(p, unicas), 0
	for _, m in ipairs(L.metas) do if v >= m then n += 1 end end
	return n, v
end
function P.listaLogros(p, unicas)
	local out = {}
	for _, L in ipairs(P.LOGROS) do
		local n, v = nivelLogro(L, p, unicas)
		local k = p.logros[L.id] or 0
		local sig = L.metas[math.min(3, k + 1)]
		table.insert(out, { id = L.id, tit = L.tit, txt = string.gsub(L.txt, "{m}", tostring(sig)), valor = v, meta = sig, cobrados = k, alcanzados = n,
			premio = L.premio[math.min(3, k + 1)], medalla = P.MEDALLA[math.min(3, k + 1)] })
	end
	return out
end
function P.logrosPorCobrar(p, unicas)
	local t = 0
	for _, L in ipairs(P.LOGROS) do local n = nivelLogro(L, p, unicas); t += math.max(0, n - (p.logros[L.id] or 0)) end
	return t
end
function P.cobrarLogro(p, id, unicas, alSubir)
	for _, L in ipairs(P.LOGROS) do
		if L.id == id then
			local n = nivelLogro(L, p, unicas)
			local k = p.logros[id] or 0
			if n <= k then return false end
			p.logros[id] = k + 1
			p.dinero = r2(p.dinero + L.premio[k + 1])
			P.darXP(p, 10 + k * 15, alSubir)
			return true, L.premio[k + 1], L.tit .. " " .. P.MEDALLA[k + 1]
		end
	end
	return false
end

-- ===== Exclusivo del día =====
local function temporadaHoy()
	local hoy = Reloj.hoy(); local t = Sobres.temporadaActiva(hoy.month, hoy.day); return t and t.sobre or nil
end
function P.exclusivoHoy(p)
	local ok = {}
	for _, e in ipairs(P.EXCLUSIVOS) do
		if (not e.nivel or p.nivel >= e.nivel) and (not e.temporada or temporadaHoy() == e.tipo) then table.insert(ok, e) end
	end
	local dia = (p.tienda and p.tienda.dia) or 1
	local e = ok[(dia % #ok) + 1]
	local costoSobre = Sobres.datos.sobres[e.tipo].costo
	return { id = e.id, tit = e.tit, tipo = e.tipo, cajas = e.cajas, n = e.n, costo = r2(costoSobre * e.n * e.cajas * (1 - e.desc)), normal = r2(costoSobre * e.n * e.cajas), comprado = p.exclusivoDia == dia }
end

-- ===== Calificación de la tienda (reseñas de los clientes, últimas 40) =====
P.RESENAS = {
	barato = { 5, "¡Precios geniales!" }, rapido = { 5, "¡Proceso de pago rápido!" }, bien = { 4, "Buena tienda" },
	coleccion = { 5, "¡Gran vitrina!" }, caro = { 2, "Muy caro" }, sinStock = { 2, "No había lo que buscaba" }, espera = { 1, "Esperé demasiado" },
}
function P.resena(p, tipo)
	local r = P.RESENAS[tipo]; if not r then return end
	table.insert(p.resenas, { tipo })
	while #p.resenas > 40 do table.remove(p.resenas, 1) end
end
-- Qué hacer para mejorar cada reseña mala (y qué celebrar de las buenas)
P.CONSEJOS = {
	caro = "Baja tus precios en 🏪 Tienda → Precios: si cobras mucho más que el mercado, se van sin comprar",
	sinStock = "Surte más: pide cajas en 🏪 Tienda → Pedido, llena todos los estantes o contrata a Toño",
	espera = "Cobra más rápido o contrata a Lupita (cajera); la banca para la fila y la promotora también ayudan",
	barato = "Tus precios encantan: sigue cerca del precio del mercado",
	rapido = "Cobras rápido: sigue así",
	coleccion = "Tu vitrina luce: pon tus mejores gradeadas",
	bien = "Buena tienda: decoración y estantes llenos suben la calificación",
}
local NOMBRES_RESENA = { "Mía", "Leo", "Valeria", "Toñito", "Sofía R.", "Iker", "Renata", "Emi", "Dani", "Fer", "Luz", "Santi", "Paola", "Beto G.", "Ximena", "Joaquín", "Camila", "Mateo", "Regina", "Abril" }
-- Lista para la ventana de reseñas: conteo por tipo (de las últimas 40) y las más recientes con nombre
function P.vistaResenas(p)
	local conteo = {}
	for _, r in ipairs(p.resenas) do conteo[r[1]] = (conteo[r[1]] or 0) + 1 end
	local lista = {}
	for tipo, n in pairs(conteo) do
		local d = P.RESENAS[tipo]
		if d then table.insert(lista, { tipo = tipo, n = n, estrellas = d[1], txt = d[2], consejo = P.CONSEJOS[tipo] }) end
	end
	table.sort(lista, function(a, b) if (a.estrellas <= 2) ~= (b.estrellas <= 2) then return a.estrellas <= 2 end return a.n > b.n end)
	local recientes = {}
	for i = #p.resenas, math.max(1, #p.resenas - 11), -1 do
		local r = p.resenas[i]; local d = P.RESENAS[r[1]]
		if d then table.insert(recientes, { nombre = NOMBRES_RESENA[(i * 7) % #NOMBRES_RESENA + 1], estrellas = d[1], txt = d[2] }) end
	end
	local cal, n = P.calificacion(p)
	return { calificacion = cal, n = n, conteo = lista, recientes = recientes }
end
function P.calificacion(p)
	if #p.resenas == 0 then return nil, 0 end
	local s = 0
	for _, r in ipairs(p.resenas) do s += (P.RESENAS[r[1]] and P.RESENAS[r[1]][1] or 3) end
	return math.floor(s / #p.resenas * 10 + 0.5) / 10, #p.resenas
end

return P
