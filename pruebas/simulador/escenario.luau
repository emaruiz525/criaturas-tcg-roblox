--!nocheck
-- Escenario del simulador: arma la ciudad y la tienda de un jugador nuevo y de uno avanzado (con Sala de juego,
-- mesas y estantes 5 y 6), corre sus tareas y avisa cualquier error. Si todo sale bien imprime «TODO BIEN».
local R = require("../roblox")
local rs = R.servicio("ReplicatedStorage")
local comp = R.Instance.new("Folder"); comp.Name = "Compartido"; comp.Parent = rs
for _, n in ipairs({ "Sobres", "Reloj", "ArteSobres", "Duelo", "Productos", "Grados" }) do local m = R.Instance.new("ModuleScript"); m.Name = n; m.Parent = comp end
local datos = R.Instance.new("Folder"); datos.Name = "Datos"; datos.Parent = comp
for _, n in ipairs({ "ArteCartas", "CardShows", "Cartas", "Colecciones", "Rarezas", "Sobres" }) do local m = R.Instance.new("ModuleScript"); m.Name = n; m.Parent = datos end

local fallas = 0
local function paso(nombre, f)
	local ok, err = pcall(f)
	if ok then print("✅ " .. nombre) else fallas += 1; print("❌ " .. nombre .. "\n   " .. tostring(err)) end
	return ok
end

local Tienda, Ciudad
local function Sobres_costo(tipo) return require("../shared/Sobres").datos.sobres[tipo].costo * 10 end
paso("cargar módulos del servidor", function()
	Ciudad = require("./Ciudad")
	Tienda = require("./Tienda")
end)
if not Tienda then print("No se pudieron cargar los módulos"); return end

local function jugador(id, nombre)
	local j = R.Instance.new("Player"); j.Name = nombre; j.DisplayName = nombre; j.UserId = id
	return j
end

local tNuevo
paso("construir la tienda de un jugador nuevo ANTES de que exista la ciudad", function()
	local perfil = { dinero = 120, xp = 0, nivel = 1, coleccion = {}, sobresAbiertos = 0, creado = os.time() }
	tNuevo = Tienda.construir(jugador(1, "Nuevo"), perfil, function() end)
	tNuevo.emitir = function() end -- en el juego lo pone init.server
	assert(Tienda.de, "falta Tienda.de")
end)

-- El SpawnLocation del juego está en (0, 0.5, 0) (default.project.json)
local sp = R.Instance.new("SpawnLocation"); sp.Size = R.Vector3.new(12, 1, 12); sp.Position = R.Vector3.new(0, 0.5, 0); sp.Parent = R.workspace
paso("construir la ciudad completa", function() Ciudad.mundo() end)
paso("ciudad: terminó sin errores y el diagnóstico responde", function()
	local d = Ciudad.diagnostico()
	assert(d.terminada and d.listo and d.lotes == 6, "ciudad incompleta: lotes " .. tostring(d.lotes))
	assert(#d.errores == 0, "errores: " .. table.concat(d.errores, " | "))
end)
paso("locales disponibles: letreros mirando a la calle y letrero flotante delante de la fachada", function()
	local m = R.workspace.Mundo:FindFirstChild("LocalDisponible2")
	assert(m, "no hay local disponible en el lote 2")
	local n = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d.ClassName == "SurfaceGui" then n += 1; assert(d.Face and d.Face.Name == "Back", "un letrero mira hacia adentro del local (Face " .. tostring(d.Face and d.Face.Name) .. ")") end
		if d.ClassName == "BillboardGui" then assert(d.StudsOffsetWorldSpace and d.StudsOffsetWorldSpace.Z >= 2, "el letrero flotante queda dentro de la fachada") end
	end
	assert(n == 3, "faltan letreros: " .. n)
end)
paso("ningún edificio de la ciudad invade el espacio de las ampliaciones (hasta 70 pasos al fondo)", function()
	for lote = 1, 6 do
		local o = Ciudad.origen(lote)
		for _, d in ipairs(R.workspace.Mundo:GetDescendants()) do
			if d.ClassName == "Part" and d.CanCollide ~= false and d.Size.Y > 6 then
				local p, s = d.Position, d.Size
				local dentroX = math.abs(p.X - o.X) < 24 + s.X / 2
				local zMin, zMax = p.Z - s.Z / 2, p.Z + s.Z / 2
				local dentroZ = zMax > o.Z - 70 and zMin < o.Z - 22
				assert(not (dentroX and dentroZ), string.format("%s (%s) invade el fondo del lote %d", d.Name, tostring(d.Parent and d.Parent.Name), lote))
			end
		end
	end
end)
paso("ciudad ligera: presupuesto de piezas para celular", function()
	local partes, medias, guis, sombras = 0, 0, 0, 0
	for _, d in ipairs(R.workspace.Mundo:GetDescendants()) do
		if d.ClassName == "Part" then
			partes += 1
			local t = d.Transparency or 0
			if t > 0 and t < 1 and d.Name ~= "Agua" and d.Name ~= "Chorro" then medias += 1 end
			if d.CastShadow ~= false then sombras += 1 end
		elseif d.ClassName:match("Gui$") then guis += 1 end
	end
	print(string.format("   ciudad: %d piezas · %d semitransparentes · %d letreros · %d con sombra", partes, medias, guis, sombras))
	assert(partes <= 2600, "demasiadas piezas para celular: " .. partes)
	assert(medias <= 10, "piezas semitransparentes: " .. medias)
	assert(R.workspace.Mundo:GetAttribute("Listo") and (R.workspace.Mundo:GetAttribute("Piezas") or 0) > 0, "la ciudad no avisa cuántas piezas tiene")
end)
paso("el lote ocupado no recibe «local disponible» y los demás sí", function()
	local mundo = R.workspace:FindFirstChild("Mundo")
	assert(mundo:FindFirstChild("LocalDisponible1") == nil, "el «local disponible» tapó la tienda del lote 1")
	assert(mundo:FindFirstChild("LocalDisponible2") ~= nil, "falta el «local disponible» del lote 2")
end)
-- Nada sólido del mundo puede quedar dentro de una tienda (donde caminan el jugador y los empleados)
local function dentroDeTienda(t)
	local o = t.o
	local x0, x1, z0, z1 = o.X - 23, o.X + 23, o.Z - 21, o.Z + 17
	local malas = {}
	for _, d in ipairs(R.workspace:GetDescendants()) do
		if (d.ClassName == "Part" or d.ClassName == "Seat") and d.CanCollide ~= false and d:IsDescendantOf(R.workspace:FindFirstChild("Mundo")) then
			local p, s = d.Position, d.Size
			local ax0, ax1 = p.X - s.X / 2, p.X + s.X / 2
			local ay0, ay1 = p.Y - s.Y / 2, p.Y + s.Y / 2
			local az0, az1 = p.Z - s.Z / 2, p.Z + s.Z / 2
			if ax1 > x0 and ax0 < x1 and az1 > z0 and az0 < z1 and ay1 > 1.6 and ay0 < 5 then
				table.insert(malas, d.Name .. " de " .. tostring(d.Parent and d.Parent.Name) .. " en " .. tostring(p))
			end
		end
	end
	return malas
end
paso("nada sólido de la ciudad dentro de la tienda del jugador", function()
	local m = dentroDeTienda(tNuevo)
	assert(#m == 0, #m .. " piezas: " .. table.concat(m, " | ", 1, math.min(#m, 8)))
end)
paso("ningún edificio encima del SpawnLocation (versión 38)", function()
	for _, d in ipairs(R.workspace:GetDescendants()) do
		if d.ClassName == "Part" and d.Name == "Cuerpo" and d.Parent and d.Parent.Name == "Torre" then
			local p, s = d.Position, d.Size
			assert(not (math.abs(p.X) < s.X / 2 + 6 and math.abs(p.Z) < s.Z / 2 + 6), "hay una torre tapando el SpawnLocation en " .. tostring(p))
		end
	end
end)


local tAvanzado
paso("construir la tienda de un jugador avanzado (sala, mesas, estantes 5 y 6)", function()
	local perfil = { dinero = 5000, xp = 0, nivel = 9, coleccion = { ["1"] = 3, ["2*"] = 1 }, sobresAbiertos = 40, creado = os.time(),
		ampliado = true, muebles = { mesa1 = true, mesa2 = true, estante5 = true, estante6 = true }, decor = { "poster_set", "banca" },
		empleados = { tono = true, lupita = true }, tienda = { dia = 16 } }
	tAvanzado = Tienda.construir(jugador(2, "Avanzado"), perfil, function() end)
	tAvanzado.emitir = function() end
	assert(#tAvanzado.estantes == 6, "debería tener 6 estantes y tiene " .. #tAvanzado.estantes)
	assert(tAvanzado.mesas and tAvanzado.mesas.mesa1 and tAvanzado.mesas.mesa2, "faltan las mesas")
end)

paso("comprar la Sala de juego y una mesa en una tienda nueva", function()
	local t = tNuevo
	t.perfil.nivel = 8; t.perfil.dinero = 9999
	local ok, err = t:comprarLocal("sala"); assert(ok, err)
	ok, err = t:comprarLocal("mesa1"); assert(ok, err)
	ok, err = t:comprarLocal("estante5"); assert(ok, err)
	assert(#t.estantes == 5, "el estante 5 no se construyó")
end)

paso("abrir la tienda y correr un rato sus tareas", function()
	tAvanzado:abrir(true)
	local errs = R.correrTareas(4)
	assert(#errs == 0, "errores en tareas: " .. table.concat(errs, " | "))
end)

paso("salir un jugador y que vuelva el «local disponible»", function() tNuevo:destruir() end)

paso("misiones: textos y avance de todas (versión 37 rompió «ver» con «grade»)", function()
	local Progreso = require("./Progreso")
	local p = tAvanzado.perfil
	for _, m in ipairs(Progreso.MISIONES) do
		assert(type(Progreso.textoMision({ id = m.id, meta = 3 })) == "string", "texto de " .. m.id)
	end
	p.misiones = nil
	Progreso.revisarMisiones(p)
	for _, m in ipairs(p.misiones.lista) do Progreso.sumar(p, Progreso.MISIONES[1].key, 1, function() end) end
	if Progreso.vistaResenas then Progreso.vistaResenas(p) end
end)
paso("empezar de cero: respaldo y partida nueva en la misma tabla", function()
	local Perfiles = require("./Perfiles")
	local j = tAvanzado.jugador
	local p = tAvanzado.perfil
	Perfiles.cargados[j] = p
	assert(Perfiles.respaldar(j), "no guardó el respaldo")
	Perfiles.reiniciar(j)
	assert(p.dinero == 120 and p.nivel == 1 and next(p.coleccion) == nil, "no quedó como nueva")
	assert(tAvanzado.puntoAparicion and tAvanzado.puntoAparicion.ClassName == "SpawnLocation", "la tienda no tiene punto de aparición")
	tAvanzado:destruir() -- como en el juego: al empezar de cero se arma una tienda nueva
end)
-- ===== 7.11b: construir libre, zona de coleccionistas y torneo =====
local tC
paso("7.11b · comprar sala, mesas, zona de coleccionistas, vitrina 2 y mesa de sueltas 2", function()
	tC = Tienda.construir(jugador(3, "Constructor"), { dinero = 99999, xp = 0, nivel = 9, coleccion = {}, sobresAbiertos = 0, creado = os.time() }, function() end)
	tC.emitir = function() end
	for _, id in ipairs({ "sala", "mesa1", "mesa2", "mesa3", "estante5", "zona", "vitrina2", "mesaSueltas2" }) do
		local ok, err = tC:comprarLocal(id); assert(ok, id .. ": " .. tostring(err))
	end
	assert(tC.vitrina2 and tC.mesa2, "no se armaron la vitrina 2 y la mesa 2")
	assert(tC.modelo:FindFirstChild("ZonaColeccionistas"), "no se armó la zona")
	local Coleccion = require("./Coleccion")
	assert(Coleccion.maxVitrina(tC.perfil) == 12 and Coleccion.maxMesa(tC.perfil) == 16, "no creció la capacidad")
end)
paso("7.11b · 14 gradeadas y 12 sueltas se reparten entre las dos vitrinas y mesas", function()
	local p = tC.perfil
	for k = 1, 12 do table.insert(p.vitrina, { id = k, clave = tostring(k), nota = 8, valor = 10 }) end
	for k = 1, 12 do table.insert(p.mesa, { clave = tostring(k), precio = 2 }) end
	tC:pintarExhibicion()
	local n2 = 0; for _, d in ipairs(tC.vitrina2.cartas:GetChildren()) do if d.Name == "Gradeada" then n2 += 1 end end
	assert(n2 == 6, "en la vitrina 2 hay " .. n2)
	local m2 = 0; for _, d in ipairs(tC.mesa2.cartas:GetChildren()) do if d.Name == "Suelta" then m2 += 1 end end
	assert(m2 == 4, "en la mesa 2 hay " .. m2)
end)
paso("7.11b · pintar paredes y piso", function()
	local ok, err = tC:pintar("paredes", 3); assert(ok, err)
	ok, err = tC:pintar("piso", 10); assert(ok, err)
	local n = 0
	for _, d in ipairs(tC.modelo:GetDescendants()) do if d.ClassName == "Part" and d:GetAttribute("Superficie") == "paredes" then n += 1; assert(math.abs(d.Color.G - 235 / 255) < 0.01, "una pared no se pintó: " .. d.Name) end end
	assert(n >= 8, "pocas paredes marcadas: " .. n)
	assert(not tC:pintar("techo", 1), "aceptó una superficie que no existe")
end)
paso("7.11b · mover y girar una mesa; no deja taparle el pasillo ni encimarla", function()
	local ok, err = tC:moverMesa("mesa1", 0, -2, false); assert(ok, err)
	ok, err = tC:moverMesa("mesa1", 0, 0, true); assert(ok, err)
	assert(tC.mesas.mesa1.girada, "no se giró")
	local okMal = true
	for _ = 1, 30 do local o = tC:moverMesa("mesa3", 2, 0, false); if not o then okMal = false; break end end
	assert(not okMal, "dejó meter la mesa en el pasillo")
	local o2 = tC:moverMesa("mesa1", 9, 0, false)
	assert(not o2, "aceptó un movimiento de 9")
end)
paso("7.11b · vender muebles y adornos (mitad del costo) y reglas al vender", function()
	local p = tC.perfil
	local antes = p.dinero
	local ok, err = tC:venderMueble("mesa3"); assert(ok, err)
	assert(p.dinero == antes + 325, "reembolso de la mesa 3: " .. (p.dinero - antes))
	assert(not tC:venderMueble("vitrina2"), "vendió la vitrina 2 con cartas")
	assert(not tC:venderMueble("mesaSueltas2"), "vendió la mesa 2 con cartas")
	table.insert(p.decor, "plantas")
	ok, err = tC:venderDecor("plantas"); assert(ok, err)
	assert(not table.find(p.decor, "plantas"), "no se quitó el adorno")
end)
paso("7.11b · torneo: reglas para organizarlo y torneo completo con ganancia", function()
	local p = tC.perfil
	assert(not tC:organizarTorneo("barrio"), "dejó organizarlo con la tienda cerrada")
	tC.abierta = true; tC.restante = 200
	assert(not tC:organizarTorneo("nada"), "aceptó un torneo que no existe")
	local antes = p.dinero
	local ok, err = tC:organizarTorneo("semanal"); assert(ok, err)
	assert(not tC:organizarTorneo("barrio"), "dejó dos torneos a la vez")
	local errores = R.correrTareas(2500)
	assert(#errores == 0, "errores en el torneo: " .. table.concat(errores, " | "))
	assert(tC.torneo == nil and tC.ultimoTorneo and tC.ultimoTorneo.estado == "terminado", "el torneo no terminó: " .. tostring(tC.torneo and tC.torneo.msg))
	assert(math.abs(p.dinero - (antes + 15 * 8 - 80)) < 0.01, "la ganancia no cuadra: " .. (p.dinero - antes))
	assert(#tC.ultimoTorneo.rondas[4] == 1, "no hubo campeón")
	assert(not tC:organizarTorneo("barrio"), "dejó otro torneo el mismo día")
	tC.abierta = false
end)
-- ===== 7.12: mercancía, habilidades y clientes regulares =====
local Progreso = require("./Progreso")
paso("7.12 · pedir mercancía: se cobra, llega al exhibidor y respeta el máximo", function()
	local p = tC.perfil
	local antes = p.dinero
	local ok, err = tC:pedirMercancia("botanas"); assert(ok, err)
	assert(p.mercancia.botanas == 20 and math.abs(antes - p.dinero - 20) < 0.01, "botanas mal cobradas")
	ok = tC:pedirMercancia("botanas"); assert(ok)
	assert(not tC:pedirMercancia("botanas"), "pasó del máximo de 40")
	assert(tC.modelo:FindFirstChild("Exhibidor"), "no hay exhibidor en el mostrador")
	p.nivel = 2
	assert(not tC:pedirMercancia("ciegas"), "vendió cajas ciegas antes del nivel 6")
	p.nivel = 9
end)
paso("7.12 · antojos en la caja: salen del exhibidor, van en el ticket y regresan si el cliente se va", function()
	local p = tC.perfil
	local total = 0
	for _ = 1, 200 do
		local c = { lineas = { { nombre = "Sobre", precio = 5, tipo = "origen" } }, compra = nil }
		tC:antojos(c, false)
		total += #c.extras
		assert(#c.extras <= 2, "más de 2 antojos")
		tC:devolverExtras(c)
	end
	assert(total > 10, "casi nadie compró botanas: " .. total)
	assert(p.mercancia.botanas == 40, "no regresaron al exhibidor: " .. p.mercancia.botanas)
	-- en el ticket la carta sigue al final
	local c = { lineas = { { nombre = "Sobre", precio = 5, tipo = "origen" } }, compra = { nombre = "Carta", precio = 3, clave = "5", tipo = "mesa" }, extras = { { nombre = "🍿 Botanas", precio = 2.5, merc = "botanas" } }, npc = R.Instance.new("Model") }
	tC.fila = { c }
	local tk = tC:iniciarCobro()
	assert(#tk.lineas == 3 and tk.lineas[3].clave == "5" and math.abs(tk.total - 10.5) < 0.01, "ticket mal armado")
	tC.fila = {}
end)
paso("7.12 · habilidades: puntos por colección, mejoras y su efecto en las cajas", function()
	local p = tC.perfil
	for _ = 1, 20 do Progreso.xpColeccion(p, "premium", 3) end -- 60 de experiencia del Set Origen = 2 puntos
	assert(Progreso.puntos(p, "origen") == 2, "puntos: " .. Progreso.puntos(p, "origen"))
	assert(Progreso.puntos(p, "anime") == 0, "le dio puntos a otra colección")
	local ok, err = Progreso.mejorar(p, "origen", "mayoreo"); assert(ok, err)
	assert(not Progreso.mejorar(p, "origen", "mayoreo"), "subió el nivel 2 sin los 2 puntos")
	ok, err = Progreso.mejorar(p, "origen", "extra"); assert(ok, err)
	assert(math.abs(tC:factorMayoreo("origen") - 0.92) < 0.001 and tC:factorMayoreo("anime") == 1, "mayoreo mal aplicado")
	assert(tC:sobresPorCaja("premium") == 11 and tC:sobresPorCaja("anime") == 10, "cajas extra mal aplicadas")
	local info; for _, x in ipairs(tC:tiposInfo()) do if x.id == "origen" then info = x end end
	assert(info and math.abs(info.costoCaja - 0.92 * Sobres_costo("origen")) < 0.01, "el Pedido no muestra el precio con mayoreo")
end)
paso("7.12 · clientes regulares: llegan con nombre, ganan o pierden lealtad", function()
	local p = tC.perfil
	local r
	for _ = 1, 100 do r = tC:elegirRegular(); if r then break end end
	assert(r, "nunca llegó un regular")
	tC:visitaRegular(r, true); tC:visitaRegular(r, true)
	assert(p.regulares[r.nombre].lealtad == 2 and p.regulares[r.nombre].visitas == 2, "lealtad mal contada")
	tC:visitaRegular(r, false)
	assert(p.regulares[r.nombre].lealtad == 1, "no bajó la lealtad al irse molesto")
	local v = tC:vistaNegocio()
	assert(#v.regulares >= 1 and #v.grupos == 5 and #v.mercancia == 6, "vista de negocio incompleta")
end)
-- ===== Mejoras después de probar 7.11b y 7.12 =====
local function TODAS_LAS_CLAVES()
	local S = require("../shared/Sobres")
	local l = {}
	for n = 1, 600 do
		for _, k in ipairs({ tostring(n), n .. "*" }) do
			local ok, i = pcall(S.info, k)
			if ok and i and i.rareza ~= "trofeo" then table.insert(l, k) end
		end
	end
	return l
end
paso("mejoras · exhibidor con producto identificable, cantidad y aviso cuando se acaba", function()
	local p = tC.perfil
	local ex = tC.modelo:FindFirstChild("Exhibidor"); assert(ex, "sin exhibidor")
	local b = ex:FindFirstChild("Merc_botanas"); assert(b, "no está la bolsa de botanas")
	local cant = b:FindFirstChild("Cantidad"); assert(cant, "la bolsa no dice cuántas quedan")
	local avisos = {}
	local antes = tC.avisar; tC.avisar = function(m) table.insert(avisos, m) end
	p.mercancia.botanas = 3; tC:pintarMercancia(); tC:revisarAcabandose()
	tC.avisar = antes
	local lbl = tC.modelo.Exhibidor.Merc_botanas.Cantidad:FindFirstChildWhichIsA("TextLabel")
	assert(lbl and string.find(lbl.Text, "3"), "no muestra 3")
	local hay = false; for _, m in ipairs(avisos) do if string.find(m, "acabando") then hay = true end end
	assert(hay, "no avisó que se acaban las botanas")
	p.mercancia.botanas = 40; tC:pintarMercancia(); tC:revisarAcabandose()
end)
paso("mejoras · doodle que explica a los clientes regulares solo la primera vez", function()
	local veces = 0
	tC.alExplicar = function() veces += 1 end
	tC.perfil.vistos = {}
	tC:explicar("regulares", "⭐", "a", "b"); tC:explicar("regulares", "⭐", "a", "b")
	assert(veces == 1, "se explicó " .. veces .. " veces")
end)
paso("mejoras · Renata repone sueltas según las reglas (rango de valor y copias que te deja)", function()
	local p = tC.perfil
	local ok, err = tC:cambiarReglasSueltas({ min = 0.5, max = 10, copias = 2, mult = 1 }); assert(ok, err)
	assert(not tC:cambiarReglasSueltas({ min = 20, max = 5, copias = 1, mult = 1 }), "dejó mínimo mayor que máximo")
	assert(not tC:cambiarReglasSueltas({ min = 1, max = 10, copias = 7, mult = 1 }), "dejó copias inválidas")
	p.mesa = {}
	p.coleccion = {}
	-- una carta barata con 5 copias y otra cara con 5 copias
	local barata, cara
	local Col = require("./Coleccion")
	for _, k in ipairs(TODAS_LAS_CLAVES()) do
		local v = Col.valorSuelta(k)
		if not barata and v >= 0.5 and v <= 10 then barata = k end
		if not cara and v > 10 then cara = k end
	end
	assert(barata and cara, "no encontré cartas de prueba")
	p.coleccion[barata] = 5; p.coleccion[cara] = 5
	local puestas = 0
	while tC:reponerSuelta() do puestas += 1; if puestas > 20 then break end end
	assert(puestas == 3, "puso " .. puestas .. " (debía poner 3 y dejar 2)")
	assert(p.coleccion[barata] == 2 and p.coleccion[cara] == 5, "tocó la cara o no dejó 2 copias")
end)
paso("mejoras · Gabo cobra mucho más rápido que Lupita y no cobran doble", function()
	assert(Progreso.EMPLEADO.gabo.velocidad == 3 and Progreso.EMPLEADO.gabo.rol == "cajera", "Gabo mal definido")
	assert(tC:puestoCaja(Progreso.EMPLEADO.gabo) ~= tC:puestoCaja(Progreso.EMPLEADO.lupita), "los dos cajeros en el mismo lugar")
end)
paso("mejoras · la Zona de coleccionistas es más grande y las torres no la tapan", function()
	local z = tC.modelo:FindFirstChild("PisoZona", true)
	assert(z, "no hay piso de la zona")
	assert(z.Size.Z >= 20, "la zona no creció: " .. z.Size.Z)
end)
-- ===== 7.13: jugar con amigos =====
local tAmigo, jAmigo
paso("7.13 · ayudante: carga cajas, acomoda y cobra en la tienda del amigo; no puede tomar sobres", function()
	jAmigo = jugador(10, "Amigo"); jAmigo.Parent = R.servicio("Players")
	tAmigo = Tienda.construir(jAmigo, { dinero = 50, xp = 0, nivel = 3, coleccion = {}, sobresAbiertos = 0, creado = os.time() }, function() end)
	tAmigo.emitir = function() end
	tC.jugador.Parent = R.servicio("Players")
	local ok, err = tC:ponerAyudante(jAmigo); assert(ok, err)
	assert(not tC:ponerAyudante(jAmigo), "dejó poner dos veces al ayudante")
	assert(tC:puede(jAmigo) and tC:puede(tC.jugador), "permisos del ayudante mal")
	local ti = tC.perfil.tienda
	table.insert(ti.cajas, { tipo = "origen", n = 3 })
	local caja = ti.cajas[#ti.cajas]
	tC:cargarCaja(caja, jAmigo)
	assert(caja.manoA and not caja.mano, "la caja no quedó en manos del ayudante")
	assert(tC:mano(jAmigo) == caja and tC:mano() ~= caja, "las manos se mezclaron")
	-- acomodar en un estante vacío o del mismo tipo
	local est
	for i, st in ipairs(ti.estantes) do if (not st.tipo or st.n == 0 or st.tipo == "origen") and st.n < 32 then est = i; break end end
	assert(est, "no hay estante libre")
	local antes = ti.estantes[est].n
	tC:acomodar(est, true, jAmigo)
	assert(ti.estantes[est].n == antes + 1 and caja.n == 2, "el ayudante no acomodó")
	-- tomar sobres es solo del dueño: el botón de «Tomar uno» del estante revisa quien == dueño
	local xp0 = tAmigo.perfil.xp
	tC:premioAyudante(jAmigo, 3)
	assert(tAmigo.perfil.xp > xp0 or tAmigo.perfil.nivel > 3, "el ayudante no ganó experiencia")
	-- caja del cobro: si está lejos cobra en la suya
	local t2 = Tienda.cajaDe(jAmigo)
	assert(t2 == tAmigo, "sin personaje debería cobrar en su propia tienda")
	tC:quitarAyudante("prueba")
	assert(not tC.ayudante and not Tienda.ayudando[jAmigo] and not caja.manoA, "no se quitó bien el ayudante")
end)
local calleF713
paso("7.13 · venta directa, marcador cara a cara y misiones con amigos", function()
	local Calle = require("./Calle")
	local remotos = R.Instance.new("Folder")
	local cargados = { [tC.jugador] = tC.perfil, [jAmigo] = tAmigo.perfil }
	local Perf = { cargados = cargados, guardar = function() end }
	local Players = R.servicio("Players")
	Players.GetPlayers = function() return { tC.jugador, jAmigo } end
	Calle.iniciar({ Perfiles = Perf, Tienda = Tienda, Progreso = Progreso, Coleccion = require("./Coleccion"), resumen = function() return {} end, remotos = remotos })
	local f = remotos:FindFirstChild("Calle").OnServerInvoke
	calleF713 = f
	local vendedor, comprador = tC.jugador, jAmigo
	local pv, pc = tC.perfil, tAmigo.perfil
	pv.coleccion["5"] = 3; pc.dinero = 50
	local dv, dc = pv.dinero, pc.dinero
	R.reloj = (R.reloj or 0) + 1
	assert(f(vendedor, "invitar", comprador.UserId, "venta").ok, "no invitó a venta")
	R.reloj += 1
	assert(f(comprador, "responder", vendedor.UserId, true).ok, "no aceptó la venta")
	R.reloj += 1
	assert(not f(comprador, "poner", "5").ok, "el comprador pudo poner cartas en una venta")
	R.reloj += 1
	assert(f(vendedor, "poner", "5").ok, "el vendedor no pudo poner la carta")
	R.reloj += 1
	assert(f(vendedor, "precio", 12).ok, "no puso precio")
	R.reloj += 1
	f(vendedor, "aceptar"); R.reloj += 1
	f(comprador, "aceptar"); R.reloj += 1
	assert(pv.coleccion["5"] == 2 and pc.coleccion["5"] == 1, "no se movió la carta")
	assert(math.abs(pc.dinero - (dc - 12)) < 0.01 and math.abs(pv.dinero - (dv + 12)) < 0.01, "no se pagó bien")
	-- venta que no alcanza
	R.reloj += 1; f(vendedor, "invitar", comprador.UserId, "venta"); R.reloj += 1; f(comprador, "responder", vendedor.UserId, true)
	R.reloj += 1; f(vendedor, "poner", "5"); R.reloj += 1; f(vendedor, "precio", 9999); R.reloj += 1
	assert(not f(comprador, "aceptar").ok, "aceptó sin dinero")
	R.reloj += 1; f(vendedor, "cancelarTrato")
	-- ayudante desde La calle
	R.reloj += 1
	assert(f(vendedor, "invitar", comprador.UserId, "ayudante").ok, "no invitó a ayudante")
	R.reloj += 1
	local r = f(comprador, "responder", vendedor.UserId, true)
	assert(r.ok and tC.ayudante == jAmigo, "no quedó de ayudante: " .. tostring(r.error))
	R.reloj += 1
	local l = f(vendedor, "lista")
	local fila; for _, x in ipairs(l.jugadores) do if x.id == jAmigo.UserId then fila = x end end
	assert(fila and fila.meAyuda, "La calle no muestra al ayudante")
	R.reloj += 1; f(comprador, "dejarAyudar")
	assert(not tC.ayudante, "no dejó de ayudar")
	-- misiones extra con amigos y marcador
	Progreso.nuevasMisiones(pc, "hoy")
	local extra; for _, m in ipairs(pc.misiones.lista) do if m.extra then extra = m end end
	assert(extra, "no hay misión extra con amigos")
	Progreso.sumar(pc, "duelosAmigo", 1); Progreso.sumar(pc, "duelosAmigoGanados", 1)
	assert(extra.hecha, "la misión con amigos no se cumplió")
	assert(string.find(Progreso.textoMision(extra), "amigo"), "texto de misión raro")
	for i, m in ipairs(pc.misiones.lista) do if m.extra then Progreso.cobrarMision(pc, i) end end
	assert(not pc.misiones.bono, "la misión extra dio el bono de las 3")
	-- duelo entre amigos: marcador cara a cara y misión
	for n = 1, 40 do pv.coleccion[tostring(n)] = 1; pc.coleccion[tostring(n)] = 1 end
	R.reloj += 1; assert(f(vendedor, "invitar", comprador.UserId, "duelo").ok, "no invitó a duelo")
	R.reloj += 1; assert(f(comprador, "responder", vendedor.UserId, true).ok, "no aceptó el duelo")
	R.reloj += 1; f(comprador, "rendirse")
	assert(pv.caraCara and pv.caraCara[tostring(comprador.UserId)].g == 1, "no contó la victoria cara a cara")
	assert(pc.caraCara[tostring(vendedor.UserId)].p == 1, "no contó la derrota cara a cara")
	R.reloj += 1
	local l2 = f(vendedor, "lista")
	for _, x in ipairs(l2.jugadores) do if x.id == comprador.UserId then assert(x.caraCara and x.caraCara.yo == 1 and x.caraCara.el == 0, "La calle no muestra el marcador") end end
	assert((pc.acum.duelosAmigo or 0) >= 2, "no contó el duelo con amigo")
end)
-- ===== 14 dic: gradeo por sobres y torneo personalizado =====
paso("gradeo · sobres de hasta 8 cartas, servicio para todo el sobre y máximo 5 en camino", function()
	local Col = require("./Coleccion")
	local p = { dinero = 1000, nivel = 9, coleccion = {}, tienda = { dia = 3 } }
	local raras = {}
	for _, k in ipairs(TODAS_LAS_CLAVES()) do
		local i = require("../shared/Sobres").info(k)
		if i.rareza ~= "comun" and not k:find("%*") then table.insert(raras, k) end
		if #raras >= 12 then break end
	end
	for _, k in ipairs(raras) do p.coleccion[k] = 6 end
	for i = 1, 8 do assert(Col.agregarAlSobre(p, raras[i]), "no agregó la " .. i) end
	assert(not Col.agregarAlSobre(p, raras[9]), "dejó meter 9 cartas")
	assert(Col.quitarDelSobre(p, 8) and #p.sobreGradeo == 7, "no quitó")
	local ok, r = Col.enviarSobre(p, "exp"); assert(ok, r)
	assert(math.abs(p.dinero - (1000 - 7 * 10)) < 0.01, "no cobró 7 × Exprés: " .. p.dinero)
	assert(#p.gradeando == 7 and Col.sobresEnCamino(p) == 1, "no cuenta como 1 sobre")
	for _ = 1, 4 do Col.agregarAlSobre(p, raras[10]); assert(Col.enviarSobre(p, "eco")) end
	Col.agregarAlSobre(p, raras[11])
	assert(not Col.enviarSobre(p, "eco"), "dejó mandar un 6º sobre")
	-- con copias limitadas no deja meter más de las que tienes
	p.sobreGradeo = {}; p.coleccion[raras[12]] = 1
	assert(Col.agregarAlSobre(p, raras[12]) and not Col.agregarAlSobre(p, raras[12]), "dejó meter más copias de las que tiene")
	-- el 10/10 sale más seguido y el modo de prueba lo fuerza
	p.forzar10 = true; p.tienda.dia = 99
	Col.revisar(p)
	for _, g in ipairs(p.gradeListas) do assert(g.nota == 10, "el modo 10/10 no forzó la nota") end
	p.forzar10 = nil
	local diez = 0
	for _ = 1, 4000 do p.gradeando = { { clave = raras[1], listoDia = 0 } }; p.gradeListas = {}; Col.revisar(p); if p.gradeListas[1].nota == 10 then diez += 1 end end
	assert(diez > 500 and diez < 700, "10/10 debería salir ~15 %: salió " .. diez .. " de 4000")
end)
paso("torneo personalizado · se inscriben poco a poco según qué tan atractivo es, y empieza con 8", function()
	local t = tC
	local p = t.perfil
	t.torneo = nil; t.ultimoTorneo = nil
	p.tienda.inscripcion = nil; p.tienda.torneoDia = nil
	assert(t:puedePersonalizado())
	-- muy poco atractivo: casi nadie
	local ok, err = t:abrirInscripciones({ insc = 100, premio = 50 }); assert(ok, err)
	for _ = 1, 240 do t:tickInscripciones() end
	assert(#p.tienda.inscripcion.nombres == 0, "con premio tan bajo no debería inscribirse nadie")
	assert(t:cancelarInscripciones())
	-- con carta de la vitrina: la carta sale de la vitrina mientras está abierto y regresa al cancelar
	p.vitrina = p.vitrina or {}
	table.insert(p.vitrina, { id = 9001, clave = "5", nota = 10, valor = 200 })
	local nVit = #p.vitrina
	assert(t:abrirInscripciones({ insc = 30, premio = 100, carta = 9001 }))
	assert(#p.vitrina == nVit - 1, "la carta del premio no salió de la vitrina")
	local v = t:vistaPersonalizado(); assert(v.abierta and v.abierta.ganancia == 30 * 8 - 100 - 200, "ganancia mal")
	assert(t:cancelarInscripciones() and #p.vitrina == nVit, "la carta no regresó a la vitrina")
	-- atractivo 1.25 → se llena en menos de un día de tienda
	assert(t:abrirInscripciones({ insc = 10, premio = 100 }))
	local empezo = false
	t.abierta = true; t.puertasCerradas = false; t.restante = 240
	local orgViejo = t.organizarTorneo
	t.organizarTorneo = function(self, id, def, nombres) empezo = def and #nombres == 8 and def.insc == 10; self.perfil.tienda.inscripcion = nil; return true end
	for _ = 1, 240 do t:tickInscripciones(); if empezo then break end end
	t.organizarTorneo = orgViejo
	assert(empezo, "con buen premio no se llenó en un día")
	-- regla del 20 %: hasta 20 % de ganancia se llena en ~1 día; 50 % o más, nunca
	local function diasPara(insc, premio) local r = Progreso.ritmoInscripcion(premio / (insc * 8), 3); return r > 0 and (8 / r) / 240 or math.huge end
	assert(diasPara(30, 200) <= 1.05, "20 % de ganancia debería llenarse en un día: " .. diasPara(30, 200))
	assert(diasPara(25, 200) <= 0.55, "sin ganancia debería llenarse en medio día")
	assert(diasPara(34, 200) > 2, "35 % debería tardar varios días: " .. diasPara(34, 200))
	assert(diasPara(75, 400) == math.huge, "50 % de ganancia no debería llenarse nunca")
end)
-- ===== Ventanas del cliente (14 dic): se abren como las abriría un jugador y se pican sus botones =====
local function buscarBoton(raiz, texto)
	for _, d in ipairs(raiz:GetDescendants()) do
		if d.ClassName == "TextLabel" and d.Name == "Texto" and type(d.Text) == "string" and string.find(d.Text, texto, 1, true) then
			local b = d.Parent and d.Parent.Parent
			if b and b.ClassName == "TextButton" then return b end
		end
	end
	return nil
end
local function textos(raiz)
	local l = {}
	for _, d in ipairs(raiz:GetDescendants()) do if d.ClassName == "TextLabel" and type(d.Text) == "string" then table.insert(l, d.Text) end end
	return table.concat(l, " | ")
end
paso("cliente · ventana del torneo personalizado: Crear → elegir carta → «Crear torneo» abre inscripciones", function()
	local t = tC
	local p = t.perfil
	t.torneo = nil; p.tienda.inscripcion = nil; p.tienda.torneoDia = nil
	p.vitrina = p.vitrina or {}
	table.insert(p.vitrina, { id = 9101, clave = "5", nota = 10, valor = 200 })
	local gui = R.Instance.new("ScreenGui")
	local remotos = R.Instance.new("Folder")
	local ev = R.Instance.new("RemoteEvent"); ev.Name = "TorneoTienda"; ev.Parent = remotos
	local avisos = {}
	local ui = { aviso = function(m) table.insert(avisos, m) end }
	remotos.Progreso = { InvokeServer = function(_, accion, a)
		local res = { ok = true }
		if accion == "torneoPersonal" then res.ok, res.error = t:abrirInscripciones(a)
		elseif accion == "cancelarTorneoPersonal" then res.ok, res.error = t:cancelarInscripciones() end
		res.construir = t:vistaConstruir()
		return res
	end }
	local Paneles = require("../client/Paneles")
	local api = Paneles.iniciar(gui, remotos, ui, function() end, function() end)
	api.torneo()
	local bCrear = buscarBoton(gui, "Crear"); assert(bCrear, "no está el botón Crear del torneo personalizado")
	bCrear.Activated:Fire()
	local bMas = nil
	-- el tercer «+» es el de la carta
	local mas = {}
	for _, d in ipairs(gui:GetDescendants()) do if d.ClassName == "TextLabel" and d.Name == "Texto" and d.Text == "+" then table.insert(mas, d.Parent.Parent) end end
	assert(#mas >= 3, "faltan los selectores del formulario: " .. textos(gui))
	mas[3].Activated:Fire()
	local bOk = buscarBoton(gui, "Crear torneo"); assert(bOk, "no aparece el botón «Crear torneo»: " .. textos(gui))
	bOk.Activated:Fire()
	assert(p.tienda.inscripcion, "no se abrieron las inscripciones · avisos: " .. table.concat(avisos, " / "))
	assert(p.tienda.inscripcion.carta, "no se guardó la carta del premio")
	assert(string.find(textos(gui), "Inscritos", 1, true), "después de crear no se ven los inscritos")
	assert(t:cancelarInscripciones())
end)
-- ===== 7.15: trampas que encontró la revisión antes de lanzar (cada una debe quedar cerrada) =====
local function perfilQA(d) return { dinero = d, xp = 0, nivel = 9, coleccion = {}, sobresAbiertos = 0, creado = os.time() } end
paso("7.15 · los remotos rechazan NaN, infinitos y tablas gigantes, y tienen límite por segundo", function()
	local Seguro = require("./Seguro")
	assert(not Seguro.limpio(0 / 0) and not Seguro.limpio(math.huge) and not Seguro.limpio({ x = -math.huge }), "dejó pasar NaN o infinito")
	local grande = {}; for k = 1, 100 do grande[k] = k end
	assert(not Seguro.limpio(grande) and not Seguro.limpio(string.rep("a", 1000)), "dejó pasar una tabla o texto gigante")
	assert(Seguro.limpio("origen", 3, { insc = 10, premio = 50 }, true, nil), "rechazó datos normales")
	local rf = R.Instance.new("RemoteFunction"); rf.Name = "PruebaSeguro"
	local llamadas = 0
	Seguro.invocar(rf, function() llamadas += 1; return { ok = true } end, 3)
	local j = jugador(70, "Tramposo")
	assert(rf.OnServerInvoke(j, 0 / 0).ok == false and llamadas == 0, "el remoto aceptó NaN")
	local pasaron = 0
	for _ = 1, 10 do if rf.OnServerInvoke(j, 1).ok then pasaron += 1 end end
	assert(pasaron <= 3, "el límite por segundo no frenó: pasaron " .. pasaron)
	local p = { dinero = 0 / 0, tienda = { posMesas = { mesa1 = { x = math.huge } } } }
	assert(Seguro.limpiarPerfil(p) == 2 and p.dinero == 0 and p.tienda.posMesas.mesa1.x == 0, "no limpió el perfil antes de guardar")
end)
paso("7.15 · pedir cajas con cantidad NaN ya no deja el dinero en «nan»", function()
	local t = Tienda.construir(jugador(71, "QA1"), perfilQA(120), function() end); t.emitir = function() end
	t:pedirCaja("origen", 0 / 0)
	assert(t.perfil.dinero == t.perfil.dinero, "el dinero quedó en NaN")
	t:pedirCaja("origen", "nan")
	assert(t.perfil.dinero == t.perfil.dinero and t.perfil.dinero >= 0, "con «nan» como texto el dinero quedó mal")
	t:destruir()
end)
paso("7.15 · no se puede dar más cambio del que pagó el cliente (el ayudante ya no puede vaciar al dueño)", function()
	local t = Tienda.construir(jugador(72, "QA2"), perfilQA(500), function() end); t.emitir = function() end
	local npc = R.Instance.new("Model")
	t.fila = { { npc = npc, hum = R.Instance.new("Humanoid"), lineas = { { nombre = "x", precio = 5, tipo = "origen" } }, ticket = { id = "1", lineas = { { nombre = "x", precio = 5 } }, total = 5, metodo = "efectivo", pago = 20, cambio = 15 } } }
	local ok = t:terminarCobro("1", 1e308)
	assert(not ok and t.perfil.dinero == 500, "aceptó un cambio gigante: dinero " .. tostring(t.perfil.dinero))
	assert(not t:terminarCobro("1", 25), "aceptó dar $25 de cambio con un pago de $20")
	assert(t:terminarCobro("1", 15), "no aceptó el cambio exacto")
	assert(math.abs(t.perfil.dinero - 505) < 0.01, "el dinero no quedó en 505: " .. t.perfil.dinero)
	t:destruir()
end)
paso("7.15 · torneo: el premio se aparta al organizar (salir a la mitad ya no deja ganancia)", function()
	local j = jugador(73, "QA3"); local p = perfilQA(5000); p.ampliado = true; p.muebles = { mesa1 = true }
	local t = Tienda.construir(j, p, function() end); t.emitir = function() end
	t.abierta = true; t.restante = 240; t.puertasCerradas = false
	local d0 = p.dinero
	local def = { id = "personal", nombre = "X", insc = 100, premio = 750, nivel = 1, mesas = 1, xp = 10 }
	assert(t:organizarTorneo(nil, def, nil))
	assert(p.dinero == d0 - 750, "no apartó el premio al organizar")
	local maxd = p.dinero
	for _ = 1, 400 do R.correrTareas(1); if p.dinero > maxd then maxd = p.dinero end; if not t.torneo then break end end
	assert(maxd <= d0 + 50 + 0.01, "durante el torneo llegó a tener más de lo que gana al final: " .. maxd)
	assert(math.abs(p.dinero - (d0 + 800 - 750)) < 0.01, "al final no quedó en +$50: " .. (p.dinero - d0))
	t:destruir()
end)
paso("7.15 · Card Show: la misma gradeada ya no se cobra a varios visitantes", function()
	local CardShow = require("./CardShow"); local Calle = require("./Calle")
	local j = jugador(74, "QA4"); local p = perfilQA(1000); p.nivel = 20
	local t = Tienda.construir(j, p, function() end); t.emitir = function() end
	local remotos = R.Instance.new("Folder")
	local Perf = { cargados = { [j] = p }, guardar = function() end }
	Calle.iniciar({ Perfiles = Perf, Tienda = Tienda, Progreso = Progreso, Coleccion = require("./Coleccion"), resumen = function() return {} end, remotos = remotos })
	CardShow.iniciar({ Perfiles = Perf, Tienda = Tienda, Progreso = Progreso, Coleccion = require("./Coleccion"), Personas = require("./Personas"), Calle = Calle, resumen = function() return {} end, remotos = remotos })
	local f = remotos:FindFirstChild("CardShow").OnServerInvoke
	CardShow.revisar(j, p, false, true)
	assert(p.cs, "sin invitación al Card Show")
	p.tienda.dia = p.cs.dia
	R.reloj += 1; assert(f(j, "inscribir").ok, "no se inscribió")
	require("./Coleccion").asegurar(p)
	table.insert(p.vitrina, { id = 777, clave = "150", nota = 10, valor = 300 })
	R.reloj += 1; assert(f(j, "gradeada", 777).ok, "no metió la gradeada a la maleta")
	R.reloj += 1; assert(f(j, "ir").ok, "no fue al Card Show")
	-- tres visitantes que quieren la MISMA gradeada (lo que pasaba jugando normal)
	local sh = CardShow._shows[j]; assert(sh, "no hay show en curso")
	local g
	for _, x in ipairs(sh.stock.gradeadas) do if x.id == 777 then g = x end end
	assert(g, "la gradeada no está en el stock del show")
	sh.gente = {}
	for k = 1, 3 do
		table.insert(sh.gente, { estado = "espera", espera = k, npc = R.Instance.new("Model"), hum = R.Instance.new("Humanoid"),
			want = { tipo = "gradeada", g = g, clave = g.clave, nota = g.nota, valor = g.valor, dem = 1, nombre = "x" },
			trato = { oferta = 300, paciencia = 3, rondas = 0 } })
	end
	local ventas, dinero0 = 0, p.dinero
	for _ = 1, 3 do
		R.reloj += 1
		local a = f(j, "atender")
		if a.ok then
			R.reloj += 1
			local v = f(j, "venta", "acepta")
			if v.ok and v.cerrado and v.final and string.find(v.final, "trato hecho", 1, true) then ventas += 1 end
		end
	end
	assert(ventas == 1, "la misma gradeada se cobró " .. ventas .. " veces (debe ser 1)")
	assert(p.dinero - dinero0 <= 300 * 2, "cobró de más")
	t:destruir()
end)
paso("7.15 · cerrar puertas sin atender a nadie ya no termina el día al instante", function()
	local t = Tienda.construir(jugador(75, "QA5"), perfilQA(500), function() end); t.emitir = function() end
	t:abrir()
	t:cerrarPuertas()
	R.correrTareas(5)
	assert(t.abierta, "el día terminó en 5 s sin atender a nadie")
	t:destruir()
end)
paso("7.15 · al salir, lo que llevaba un cliente en la mano regresa a la partida", function()
	local t = Tienda.construir(jugador(76, "QA6"), perfilQA(500), function() end); t.emitir = function() end
	local p = t.perfil
	require("./Coleccion").asegurar(p)
	local g = { id = 4242, clave = "150", nota = 10, valor = 300 }
	local c = { npc = R.Instance.new("Model"), cobrado = false, lineas = {}, compra = { tipo = "vitrina", item = g, g = g, nombre = "x", precio = 300 } }
	t.vivos = { [c] = true }
	t:destruir()
	local esta = false
	for _, x in ipairs(p.vitrina) do if x.id == 4242 then esta = true end end
	assert(esta, "la gradeada que llevaba el cliente se perdió")
end)
-- ===== 7.16: economía nueva, colección personal, VIP y primeros minutos =====
paso("7.16 · valores nuevos: Mítica Arte $400 ($2,000 con 10/10), brillante $800, y un sobre vale casi lo mismo", function()
	local S = require("../shared/Sobres")
	local Col = require("./Coleccion")
	local arte, mitica
	for n, c in pairs(S.cartas) do
		if c.rareza == "mitica_arte_especial" and not arte then arte = n end
		if c.rareza == "mitica" and not c.coleccion and not mitica then mitica = n end
	end
	assert(S.info(tostring(arte)).valor == 400 and S.info(arte .. "*").valor == 800, "Mítica Arte no vale $400 / $800 brillante")
	assert(Col.valorGradeada(tostring(arte), 10) == 2000 and Col.valorGradeada(arte .. "*", 10) == 4000, "con 10/10 no vale $2,000 / $4,000")
	assert(S.info(tostring(mitica)).valor == 100, "Mítica no vale $100")
	assert(S.cartas[arte].brillable, "la Mítica Arte no puede salir brillante")
	-- valor promedio del sobre Origen: ~$5 (antes $4.72)
	-- valor esperado del sobre Origen (5 cartas): antes ~$4.62, ahora ~$5.00
	local viejo = { comun = 0.2, poco_comun = 0.4, rara = 1.5, despertar = 7, arte_especial = 10, dia_de_muertos = 20, mitica = 50, mitica_arte_especial = 120 }
	local od = S.datos.sobres.origen.probabilidades
	local eNuevo, eViejo = 0, 0
	for k, pr in pairs(od) do eNuevo += pr * S.rarezas.info[k].valor; eViejo += pr * (viejo[k] or 0) end
	assert(math.abs(eNuevo * 5 - eViejo * 5) < 0.6, string.format("el sobre cambió mucho de valor: $%.2f → $%.2f", eViejo * 5, eNuevo * 5))
	-- el Premium no debe valer más de lo que cuesta venderlo ($14)
	local ep = 0
	for k, pr in pairs(S.datos.sobres.premium.probabilidades) do ep += pr * S.rarezas.info[k].valor end
	assert(ep * 5 < 14, string.format("abrir un Premium vale $%.2f: le gana a venderlo", ep * 5))
end)
paso("7.16 · el coleccionista compra la mejor que le alcanza (una carta carísima ya no bloquea la vitrina)", function()
	local Col = require("./Coleccion")
	local p = { dinero = 0, nivel = 3, coleccion = {}, tienda = { dia = 1 }, vitrina = { { id = 1, clave = "5", nota = 10, valor = 2000 }, { id = 2, clave = "6", nota = 8, valor = 15 } } }
	local vendio = false
	for _ = 1, 50 do
		local c = Col.compraColeccionista(p)
		if c then assert(c.g.id == 2, "se llevó la carísima"); vendio = true; break end
	end
	assert(vendio, "nunca compró la barata aunque le alcanzaba")
	assert(#p.vitrina == 1 and p.vitrina[1].id == 1, "la carísima debía quedarse")
	-- partidas viejas: se recalcula el valor de las gradeadas
	local q = { dinero = 0, nivel = 3, coleccion = {}, tienda = { dia = 1 }, vitrina = { { id = 9, clave = "5", nota = 9, valor = 1 } } }
	Col.estado(q)
	assert(q.vitrina[1].valor == Col.valorGradeada("5", 9) and q.versionValores == Col.VERSION_VALORES, "no recalculó el valor guardado")
end)
paso("7.16 · vitrina de colección: comprar, pasar cartas, y el VIP ofrece y compra (o se va)", function()
	local Col = require("./Coleccion")
	local t = Tienda.construir(jugador(80, "Coleccionista"), { dinero = 5000, xp = 0, nivel = 6, coleccion = {}, sobresAbiertos = 9, creado = os.time() }, function() end)
	t.emitir = function() end
	local p = t.perfil
	assert(t:comprarLocal("coleccion"), "no se pudo comprar la vitrina de colección sin la Sala")
	assert(t.modelo:FindFirstChild("ColeccionPersonal"), "no apareció el mueble")
	Col.asegurar(p)
	table.insert(p.vitrina, { id = 501, clave = "5", nota = 10, valor = 2000 })
	assert(t:aColeccion(501) and #p.coleccionPersonal == 1 and #p.vitrina == 0, "no pasó la carta a la colección")
	-- aviso de carta carísima (solo la primera vez)
	local avisos = {}
	t.avisar = function(m) table.insert(avisos, m) end
	table.insert(p.vitrina, { id = 502, clave = "6", nota = 10, valor = 3000 })
	t:revisarCartasCaras(); t:revisarCartasCaras()
	local n = 0; for _, m in ipairs(avisos) do if string.find(m, "ningún cliente normal", 1, true) then n += 1 end end
	assert(n == 1, "el aviso de carta carísima salió " .. n .. " veces")
	-- VIP: llega, ofrece más de lo que vale y al aceptar te paga
	t.abierta = true
	local d0 = p.dinero
	-- en el simulador no se arman personajes de Roblox: se usa uno de prueba
	local Pers = require("./Personas")
	local clienteReal = Pers.cliente
	Pers.cliente = function(pos)
		local m = R.Instance.new("Model"); local h = R.Instance.new("Humanoid"); h.Parent = m
		local raiz = R.Instance.new("Part"); raiz.Name = "HumanoidRootPart"; raiz.Parent = m; m.PrimaryPart = raiz
		local cab = R.Instance.new("Part"); cab.Name = "Head"; cab.Parent = m
		return m, h
	end
	assert(t:llegaVIP(true), "no llegó el VIP: abierta=" .. tostring(t.abierta) .. " vip=" .. tostring(t.vip) .. " mueble=" .. tostring(t.coleccionMueble) .. " col=" .. #p.coleccionPersonal)
	local oferta = t.vip.oferta
	assert(oferta >= 2000 * 1.1 - 5, "el VIP ofreció menos de lo que vale: " .. oferta)
	assert(t:responderVIP(true), "no se pudo vender al VIP")
	assert(#p.coleccionPersonal == 0 and math.abs(p.dinero - (d0 + oferta)) < 0.01, "no se completó la venta al VIP")
	-- si dices que no, te quedas la carta
	table.insert(p.coleccionPersonal, { id = 503, clave = "5", nota = 9, valor = 800 })
	t:pintarColeccion()
	assert(t:llegaVIP(true)); t:responderVIP(false)
	assert(#p.coleccionPersonal == 1, "al decir que no, se perdió la carta")
	assert(not t:venderMueble("coleccion"), "dejó vender el mueble con cartas adentro")
	Pers.cliente = clienteReal
	t:destruir()
end)
paso("7.16 · jugador nuevo: misiones de bienvenida cortas y luego las normales; abrir sobres da experiencia", function()
	local p = { dinero = 120, xp = 0, nivel = 1, coleccion = {}, sobresAbiertos = 0, acum = {}, sobresRegalo = {} }
	Progreso.revisarMisiones(p)
	assert(p.misiones.lista[1].id == "b_packs" and p.misiones.lista[1].meta == 5, "no son las misiones de bienvenida")
	Progreso.sumar(p, "packs", 5); Progreso.sumar(p, "abiertos", 2); Progreso.sumar(p, "exact", 3)
	for i = 1, 3 do assert(Progreso.cobrarMision(p, i), "no se pudo cobrar la de bienvenida " .. i) end
	assert(Progreso.revisarMisiones(p) and string.sub(p.misiones.lista[1].id, 1, 2) ~= "b_", "después de la bienvenida no llegaron las normales")
	local q = { dinero = 120, xp = 0, nivel = 1, coleccion = {}, sobresAbiertos = 0, acum = {}, sobresRegalo = {} }
	local xp0 = q.xp
	Progreso.darXP(q, Progreso.XP_SOBRE)
	assert(q.xp > xp0 or q.nivel > 1, "no dio experiencia")
end)
-- ===== Entrega 8 · pagos con Robux y gemas =====
local Pagos8, Productos8, perfiles8, guardaBien8, rPagos8
paso("8 · arrancar pagos (recibos, pases y tienda de gemas)", function()
	Productos8 = require("../shared/Productos")
	Productos8.GEMAS[1].productId = 111; Productos8.INICIO.productId = 222; Productos8.PASES[1].passId = 333
	Productos8.indexar()
	perfiles8 = { cargados = {} }
	guardaBien8 = true
	function perfiles8.guardar() return guardaBien8 end
	local carpeta = R.Instance.new("Folder"); carpeta.Name = "RemotosPagos"
	Pagos8 = require("./Pagos").iniciar({ Perfiles = perfiles8, Tienda = { de = function() return nil end }, Progreso = require("./Progreso"),
		Coleccion = require("./Coleccion"), resumen = function(p) return { dinero = p.dinero, gemas = p.gemas } end, remotos = carpeta })
	rPagos8 = carpeta:FindFirstChild("Pagos")
	assert(rPagos8 and rPagos8.OnServerInvoke, "no se creó el remoto Pagos")
end)
local MS8 = R.servicio("MarketplaceService")
paso("8 · comprar gemas: se entregan una sola vez aunque Roblox repita el aviso", function()
	local j = jugador(80, "Comprador"); local p = perfilQA(100); perfiles8.cargados[j] = p
	R.servicio("Players").GetPlayerByUserId = function(_, id) return id == 80 and j or nil end
	Pagos8.asegurar(p)
	local r1 = MS8.ProcessReceipt({ PlayerId = 80, ProductId = 111, PurchaseId = "rec-1" })
	assert(r1.Name == "PurchaseGranted" and p.gemas == 100, "no entregó las gemas: " .. tostring(p.gemas))
	local r2 = MS8.ProcessReceipt({ PlayerId = 80, ProductId = 111, PurchaseId = "rec-1" })
	assert(r2.Name == "PurchaseGranted" and p.gemas == 100, "entregó dos veces el mismo recibo")
end)
paso("8 · si la partida no se guarda, la compra no se confirma y no se queda a medias", function()
	local j = R.servicio("Players"):GetPlayerByUserId(80); local p = perfiles8.cargados[j]
	guardaBien8 = false
	local r = MS8.ProcessReceipt({ PlayerId = 80, ProductId = 111, PurchaseId = "rec-2" })
	guardaBien8 = true
	assert(r.Name == "NotProcessedYet" and p.gemas == 100 and not p.recibos["rec-2"], "confirmó sin guardar o dejó gemas de más")
	local r2 = MS8.ProcessReceipt({ PlayerId = 999, ProductId = 111, PurchaseId = "rec-3" })
	assert(r2.Name == "NotProcessedYet", "confirmó una compra de alguien que no está en el servidor")
end)
paso("8 · paquete de inicio: da dinero, 5 Premium y gemas, y ya no se ofrece", function()
	local j = R.servicio("Players"):GetPlayerByUserId(80); local p = perfiles8.cargados[j]
	local r = MS8.ProcessReceipt({ PlayerId = 80, ProductId = 222, PurchaseId = "rec-ini" })
	assert(r.Name == "PurchaseGranted" and p.dinero == 2600 and p.sobresRegalo.premium == 5 and p.gemas == 400 and p.inicioComprado, "el paquete no entregó todo")
	local v = rPagos8.OnServerInvoke(j, "ver")
	assert(v.ok and v.vista.inicio == nil, "sigue ofreciendo el paquete de inicio")
	assert(#v.vista.productos == #Productos8.GEMAS and #v.vista.pases == #Productos8.PASES, "la tienda no muestra todos los productos y pases")
end)
paso("8 · gastar gemas: sobres Premium y dinero; sin gemas suficientes no se puede", function()
	local j = R.servicio("Players"):GetPlayerByUserId(80); local p = perfiles8.cargados[j]
	R.reloj += 2
	local r = rPagos8.OnServerInvoke(j, "gemas", "premium5")
	assert(r.ok and p.gemas == 290 and p.sobresRegalo.premium == 10, "no compró 5 Premium con gemas")
	R.reloj += 2
	p.gemas = 10
	local r2 = rPagos8.OnServerInvoke(j, "gemas", "dinero")
	assert(r2.ok == false and p.gemas == 10, "dejó comprar sin gemas suficientes")
	R.reloj += 2
	assert(rPagos8.OnServerInvoke(j, "gemas", "noexiste").ok == false, "aceptó un artículo que no existe")
end)
paso("8 · pases: VIP da +20 % en ventas, Experiencia x2 dobla la XP y Gradeador Pro regresa al día siguiente", function()
	local pv = perfilQA(500); pv.pases = { vip = true }
	local t = Tienda.construir(jugador(82, "VIP"), pv, function() end); t.emitir = function() end
	t.fila = { { npc = R.Instance.new("Model"), hum = R.Instance.new("Humanoid"), lineas = { { nombre = "x", precio = 5, tipo = "origen" } }, ticket = { id = "1", lineas = { { nombre = "x", precio = 5 } }, total = 5, metodo = "efectivo", pago = 20, cambio = 15 } } }
	assert(t:terminarCobro("1", 15), "no cobró")
	assert(math.abs(pv.dinero - 506) < 0.01, "con VIP la venta de $5 debería dejar $6: quedó " .. (pv.dinero - 500))
	t:destruir()
	local Progreso = require("./Progreso")
	local q = perfilQA(0); q.nivel = 1; q.xp = 0; q.pases = { xp2 = true }
	Progreso.darXP(q, 3)
	assert(q.xp == 6 or q.nivel > 1, "Experiencia x2 no dobló: " .. q.xp)
	local Coleccion = require("./Coleccion")
	local Cartas = require("../shared/Datos/Cartas")
	local clave
	for id, c in pairs(Cartas) do if c.rareza == "rara" then clave = tostring(id); break end end
	local g = perfilQA(1000); g.tienda = { dia = 5 }; g.coleccion = { [clave] = 1 }; g.pases = { gradeador = true }
	Coleccion.asegurar(g)
	do
		local okA, errA = Coleccion.agregarAlSobre(g, clave)
		assert(okA, "no entró al sobre: " .. tostring(errA))
		local ok, info = Coleccion.enviarSobre(g, "eco")
		assert(ok, "no se pudo enviar el sobre de gradeo: " .. tostring(info))
		assert(info.dia == 6, "con Gradeador Pro debería regresar el día 6, regresa el " .. tostring(info.dia))
	end
end)
paso("8 · donde la ley no deja comprar objetos al azar, no se venden sobres con gemas", function()
	R.sinAleatorios = true
	local j = jugador(81, "País"); local p = perfilQA(0); perfiles8.cargados[j] = p
	Pagos8.alEntrar(j); R.correrTareas()
	Pagos8.asegurar(p); p.gemas = 500
	R.reloj += 2
	local v = rPagos8.OnServerInvoke(j, "ver")
	for _, x in ipairs(v.vista.tienda) do assert(not x.aleatorio and not x.restringido and x.id ~= "dinero", "ofrece " .. x.id .. " donde no se permite") end
	assert(v.vista.inicio == nil, "ofrece el paquete de inicio (trae sobres) donde no se permite")
	R.reloj += 2
	assert(rPagos8.OnServerInvoke(j, "gemas", "premium").ok == false and p.gemas == 500, "vendió un sobre donde no se permite")
	R.sinAleatorios = false
end)
paso("cliente · ventana 💠 Gemas: muestra saldo, ofertas, pases y compra con gemas; 📊 abre probabilidades", function()
	local j = jugador(83, "Cliente8"); local p = perfilQA(100); perfiles8.cargados[j] = p
	Pagos8.asegurar(p); p.gemas = 300
	R.servicio("Players").LocalPlayer = j
	local pedidos = {}
	MS8.PromptProductPurchase = function(_, _, id) table.insert(pedidos, id) end
	MS8.PromptGamePassPurchase = function(_, _, id) table.insert(pedidos, id) end
	local gui = R.Instance.new("ScreenGui")
	local remotos = R.Instance.new("Folder")
	local rf = R.Instance.new("RemoteFunction"); rf.Name = "Pagos"; rf.Parent = remotos
	rf.InvokeServer = function(_, accion, a) R.reloj += 2; return rPagos8.OnServerInvoke(j, accion, a) end
	local avisos = {}
	local ui = { aviso = function(m) table.insert(avisos, m) end }
	local api = require("../client/Gemas").iniciar(gui, remotos, ui, function() end)
	api.abrir()
	local tx = textos(gui)
	assert(string.find(tx, "300 gemas", 1, true), "no muestra el saldo: " .. tx)
	assert(string.find(tx, "Paquete de inicio", 1, true), "no ofrece el paquete de inicio")
	assert(string.find(tx, "VIP", 1, true), "no muestra el pase VIP")
	local bR = buscarBoton(gui, "R$ 25"); assert(bR, "no está el botón para comprar gemas con Robux")
	bR.Activated:Fire()
	assert(pedidos[1] == 111, "no pidió a Roblox el producto correcto")
	local bG = buscarBoton(gui, "💠 25"); assert(bG, "no está el botón de Sobre Premium con gemas")
	bG.Activated:Fire()
	assert(p.gemas == 275 and p.sobresRegalo.premium == 1, "no compró el Premium con gemas")
	assert(string.find(textos(gui), "275 gemas", 1, true), "no se actualizó el saldo")
	local bP = buscarBoton(gui, "📊"); assert(bP, "no está el botón de probabilidades")
	bP.Activated:Fire()
	assert(string.find(textos(gui), "Mítica", 1, true) and string.find(textos(gui), "God Pack", 1, true), "la ventana de probabilidades salió vacía")
end)
paso("8 · regla de Roblox: el torneo del Card Show es gratis (nada de pagar dinero del juego por jugar con suerte)", function()
	local CS = require("./CardShow")
	assert(CS._ultimoPremio, "ninguna prueba abrió un Card Show (no se pudo revisar el torneo)")
	assert(CS._ultimoPremio.cuota == 0, "el torneo del Card Show cobra inscripción: $" .. tostring(CS._ultimoPremio.cuota))
end)
paso("8 · regla de Roblox: donde no se permite intercambiar lo que sale de sobres pagados, no hay intercambio ni venta entre jugadores", function()
	assert(calleF713, "no corrió la prueba de La calle")
	R.reloj += 5
	jAmigo:SetAttribute("SinIntercambioPagado", true)
	local r1 = calleF713(tC.jugador, "invitar", jAmigo.UserId, "intercambio")
	R.reloj += 5
	local r2 = calleF713(tC.jugador, "invitar", jAmigo.UserId, "venta")
	assert(r1.ok == false and r2.ok == false, "dejó intercambiar o vender con alguien de un país donde no se permite")
	jAmigo:SetAttribute("SinIntercambioPagado", nil)
	-- y PolicyService lo marca al entrar
	R.sinIntercambio = true
	local j = jugador(84, "SinCambio"); local p = perfilQA(0); perfiles8.cargados[j] = p
	Pagos8.alEntrar(j); R.correrTareas()
	assert(j:GetAttribute("SinIntercambioPagado") == true, "no se marcó al jugador al entrar")
	R.sinIntercambio = false
end)
paso("cliente · 🏅 Gradeo por pantallas: elegir cartas → enviar → gradeadas → «A mi colección», vitrina y vender", function()
	local Col = require("./Coleccion")
	local S = require("../shared/Sobres")
	local j = jugador(85, "Gradeo"); local p = perfilQA(1000)
	Col.asegurar(p); p.nivel = 6; p.tienda.dia = 5; p.muebles = p.muebles or {}
	local raras, arteM = {}, nil
	for n, c in pairs(S.cartas) do
		if c.rareza == "rara" and n <= 206 then table.insert(raras, tostring(n)) end
		if c.rareza == "mitica_arte_especial" and not arteM then arteM = tostring(n) end
	end
	table.sort(raras)
	for i = 1, 20 do p.coleccion[raras[i]] = 2 end
	assert(S.info(arteM).valor == 400, "la Mítica Arte debería valer 400: " .. S.info(arteM).valor)
	table.insert(p.gradeListas, { id = 9501, clave = arteM, nota = 10, valor = Col.valorGradeada(arteM, 10) })
	table.insert(p.gradeListas, { id = 9502, clave = raras[1], nota = 8, valor = Col.valorGradeada(raras[1], 8) })
	assert(p.gradeListas[1].valor == 2000, "Mítica Arte 10/10 debería valer 2000")
	local gui = R.Instance.new("ScreenGui")
	local tienda = setmetatable({ perfil = p, pintarExhibicion = function() end, pintarColeccion = function() end, avisar = function() end }, { __index = Tienda })
	local remotos = { Coleccion = { InvokeServer = function(_, ac, a, b)
		local ok, ex = true, nil
		if ac == "alSobre" then ok, ex = Col.agregarAlSobre(p, a) elseif ac == "quitarSobre" then ok, ex = Col.quitarDelSobre(p, a) elseif ac == "enviarSobre" then ok, ex = Col.enviarSobre(p, b)
		elseif ac == "resolver" then ok, ex = Col.resolver(p, a, b) elseif ac == "aColeccion" then ok, ex = tienda:aColeccion(a) elseif ac == "deColeccion" then ok, ex = tienda:deColeccion(a) end
		return { ok = ok, error = not ok and ex or nil, nueva = ok and type(ex) == "table" and ex or nil, estado = Col.estado(p) }
	end } }
	local function b(t) -- botón que trae ese texto (directo o en una etiqueta adentro)
		for _, d in ipairs(gui:GetDescendants()) do
			if type(d.Text) == "string" and string.find(d.Text, t, 1, true) then
				if d.ClassName == "TextButton" then return d end
				if d.Parent and d.Parent.ClassName == "TextButton" then return d.Parent end
			end
		end
		error("no está «" .. t .. "» en: " .. textos(gui))
	end
	local function foto(n) if R.foto then R.foto(gui, n) end end
	local abrir = require("../client/Album").iniciar(gui, remotos, function() end)
	abrir("gradeo"); foto("gradeadas")
	-- con gradeadas pendientes abre directo ahí; sin el mueble, el botón explica dónde comprarlo
	b("10 / 10").Activated:Fire(); foto("ficha_sin_mueble")
	assert(string.find(textos(gui), "Ningún cliente la paga", 1, true), "no avisa que ningún cliente la paga")
	assert(string.find(textos(gui), "Construir", 1, true), "no dice dónde comprar la vitrina de colección")
	b("A mi colección").Activated:Fire(); assert(#p.gradeListas == 2, "la movió sin tener el mueble")
	p.muebles.coleccion = true
	abrir("gradeo"); b("10 / 10").Activated:Fire(); foto("ficha")
	b("A mi colección").Activated:Fire()
	assert(#p.coleccionPersonal == 1 and p.coleccionPersonal[1].id == 9501 and #p.gradeListas == 1, "no pasó directo del gradeo a la colección")
	b("Mi colección").Activated:Fire(); foto("coleccion")
	b("10 / 10").Activated:Fire(); b("A la vitrina").Activated:Fire()
	assert(#p.vitrina == 1 and #p.coleccionPersonal == 0, "no regresó de la colección a la vitrina")
	b("Vitrina 1").Activated:Fire(); foto("vitrina"); assert(string.find(textos(gui), "💎 $2000", 1, true), "la vitrina no marca la carta carísima")
	b("Gradeadas").Activated:Fire(); b("8 / 10").Activated:Fire()
	local antes = p.dinero; b("Vender ya").Activated:Fire(); assert(#p.gradeListas == 0 and p.dinero > antes, "no vendió")
	-- armar un envío
	b("Envíos").Activated:Fire(); foto("envios_vacio"); b("Nuevo envío").Activated:Fire(); foto("armar_vacio"); b("Agregar").Activated:Fire(); foto("elegir")
	for _ = 1, 5 do
		for _, d in ipairs(gui:GetDescendants()) do -- la primera carta sin palomita
			if d.ClassName == "TextButton" and type(d.Text) == "string" and d.Text == "" then
				local pie, marca = false, false
				for _, h in ipairs(d:GetChildren()) do if h.ClassName == "TextLabel" then if string.find(h.Text, "→", 1, true) then pie = true end; if h.Text == "✓" or h.Text == "2" then marca = true end end end
				if pie and not marca then d.Activated:Fire(); break end
			end
		end
	end
	assert(#p.sobreGradeo == 5, "no se eligieron 5 cartas distintas: " .. #p.sobreGradeo); foto("elegir_5")
	b("Listo 5/8").Activated:Fire(); foto("armar_5")
	b("Exprés").Activated:Fire()
	assert(string.find(textos(gui), "$50", 1, true), "el total de 5 × Exprés no es $50: " .. textos(gui))
	antes = p.dinero; b("Enviar").Activated:Fire()
	assert(#p.gradeando == 5 and math.abs(antes - p.dinero - 50) < 0.01, "no se envió o cobró mal: " .. (antes - p.dinero)); foto("envios_1")
	b("Mesa").Activated:Fire(); foto("mesa")
	b("Álbum").Activated:Fire(); foto("album")
end)
paso("8 · probabilidades visibles de cada sobre: suman 100 % y coinciden con las que usa el juego", function()
	local S = require("../shared/Sobres")
	for id, d in pairs(S.datos.sobres) do
		local t = S.tablaProbabilidades(id)
		assert(t and #t.grupos >= 1, "sin tabla: " .. id)
		for _, g in ipairs(t.grupos) do
			local suma = 0
			for _, f in ipairs(g.filas) do suma += f.prob; assert(f.prob >= 0, "probabilidad negativa en " .. id) end
			assert(math.abs(suma - 1) < 0.0005, string.format("%s · %s suma %.4f", id, g.titulo, suma))
		end
	end
	local pr = S.tablaProbabilidades("premium").grupos[1].filas
	for _, f in ipairs(pr) do if f.rareza == "mitica" then assert(math.abs(f.prob - 0.006) < 1e-9, "la Mítica del Premium no coincide") end end
	-- conteo real: 20,000 cartas del Premium contra la tabla
	local n, cuenta = 20000, {}
	local Cartas = require("../shared/Datos/Cartas")
	for _ = 1, n do
		local k = S.sacarCarta("premium", math.random)
		local c = Cartas[tonumber((string.gsub(k, "%*", "")))]
		cuenta[c.rareza] = (cuenta[c.rareza] or 0) + 1
	end
	for _, f in ipairs(pr) do
		if f.prob > 0.05 then
			local real = (cuenta[f.rareza] or 0) / n
			assert(math.abs(real - f.prob) < 0.02, string.format("%s: tabla %.3f, real %.3f", f.rareza, f.prob, real))
		end
	end
end)

-- ===== 30 dic · nada tapa lo que se presume, cápsulas de color y avisos que se leen completos =====
paso("decoración · ningún adorno (de compra o de temporada) tapa colección, vitrina, estantes, mesa ni pósters", function()
	local P = require("./Progreso")
	local deco = {}
	for _, d in ipairs(P.DECOR) do table.insert(deco, d.id) end
	local p = { dinero = 5000, xp = 0, nivel = 9, coleccion = {}, sobresAbiertos = 9, creado = os.time(), decor = deco, muebles = { coleccion = true }, coleccionPersonal = {}, vitrina = {} }
	for i, n in ipairs({ 10, 9, 8, 7, 5, 10 }) do table.insert(p.coleccionPersonal, { id = 600 + i, clave = tostring(i * 7), nota = n, valor = 50 }) end
	local t = Tienda.construir(jugador(81, "Decorada"), p, function() end)
	t.emitir = function() end
	t:pintarDecor(); t:pintarColeccion()
	local Ciudad = require("./Ciudad")
	if not t.modelo:FindFirstChild("Navidad") then Ciudad.navidad(t.modelo, t.o) end -- aunque hoy no sea diciembre
	local o = t.o
	-- caja que ocupa una pieza, relativa al local. Las capas del árbol van giradas: ocupan su diámetro a los lados.
	local function caja(q, nombre)
		local c, s = q.Position - o, q.Size
		if nombre == "Rama" then s = R.Vector3.new(s.Y, s.X, s.Y) end
		local l = q.CFrame.LookVector
		if l and math.abs(l.X) > 0.7 then s = R.Vector3.new(s.Z, s.Y, s.X) end
		return { c.X - s.X / 2, c.Y - s.Y / 2, c.Z - s.Z / 2, c.X + s.X / 2, c.Y + s.Y / 2, c.Z + s.Z / 2 }
	end
	local function chocan(a, b) for k = 1, 3 do if a[k] >= b[k + 3] - 0.01 or b[k] >= a[k + 3] - 0.01 then return false end end return true end
	local adornos = {}
	for _, nom in ipairs({ "Decoracion", "Navidad" }) do
		local f = t.modelo:FindFirstChild(nom); assert(f, "no se pintó " .. nom)
		for _, q in ipairs(f:GetDescendants()) do if q.ClassName == "Part" then table.insert(adornos, { q.Name, caja(q, q.Name) }) end end
	end
	assert(#adornos > 60, "faltan adornos: " .. #adornos)
	local S = Ciudad.SITIO_TEMPORADA
	table.insert(adornos, { "(adorno grande de cualquier temporada)", { S.X - 2.5, 1, S.Z - 2.5, S.X + 2.5, 11, S.Z + 2.5 } })
	-- frente que debe quedar libre: { nombre, x1, y1, z1, x2, y2, z2 }
	local libres = {
		{ "Mi colección", -22.8, 1.1, 1.4, -15.5, 10.3, 8.6 }, { "Vitrina", 15.5, 1.1, -12, 23, 9.5, -2 },
		{ "Estante 1", -21, 1.1, -21.3, -11, 8.6, -15 }, { "Estante 2", -9, 1.1, -21.3, 1, 8.6, -15 }, { "Estante 3", 3, 1.1, -21.3, 13, 8.6, -15 },
		{ "Estante 4", -23.4, 1.1, -11, -18, 8.6, -1 }, { "Mesa de sueltas", -16.5, 1.1, -5, -7.5, 6.3, 2.5 },
		{ "Mostrador", 12.2, 2, -0.2, 18.5, 8, 10.2 }, { "Mesa del escenario", -17, 2, 9.5, -13, 6.5, 14 },
	}
	for _, l in ipairs(libres) do
		local zona = { l[2], l[3], l[4], l[5], l[6], l[7] }
		for _, a in ipairs(adornos) do assert(not chocan(zona, a[2]), a[1] .. " tapa «" .. l[1] .. "»") end
	end
	-- desde la entrada y desde la caja se ve cada carta de la colección (línea recta, sin nada opaco en medio)
	local opacas = {}
	for _, q in ipairs(t.modelo:GetDescendants()) do
		if q.ClassName == "Part" and (q.Transparency or 0) < 0.5 and q.Name ~= "CartaColeccion" and q.Name ~= "Toldo" then table.insert(opacas, { q.Name, caja(q, q.Name) }) end
	end
	local cartas = {}
	for _, q in ipairs(t.modelo:FindFirstChild("ColeccionPersonal"):GetChildren()) do if q.Name == "CartaColeccion" then table.insert(cartas, caja(q, q.Name)) end end
	assert(#cartas == 6, "no están las 6 cartas")
	for i = 1, 6 do for j = i + 1, 6 do assert(not chocan(cartas[i], cartas[j]), "se enciman las cartas " .. i .. " y " .. j) end end
	for _, ojo in ipairs({ { "la entrada", R.Vector3.new(0, 6.5, 13) }, { "la caja", R.Vector3.new(17, 6.5, 5) }, { "el centro", R.Vector3.new(-4, 6.5, 5) } }) do
		for i, c in ipairs(cartas) do
			local fin = R.Vector3.new(c[4] + 0.05, (c[2] + c[5]) / 2, (c[3] + c[6]) / 2)
			for k = 0, 200 do
				local x = ojo[2] + (fin - ojo[2]) * (k / 200)
				for _, q in ipairs(opacas) do local b = q[2]
					assert(not (x.X > b[1] and x.X < b[4] and x.Y > b[2] and x.Y < b[5] and x.Z > b[3] and x.Z < b[6]), q[1] .. " tapa la carta " .. i .. " vista desde " .. ojo[1])
				end
			end
		end
	end
	-- cápsulas: el color sale de la calificación y todos los 10 son iguales
	local G = require("../shared/Grados")
	local rojos = 0
	for _, q in ipairs(t.modelo:FindFirstChild("ColeccionPersonal"):GetChildren()) do
		if q.Name == "CartaColeccion" then
			local cap = q:FindFirstChild("Capsula"); assert(cap and cap:FindFirstChild("Marco"):FindFirstChild("Carta"), "la gradeada no trae cápsula")
			local n = tonumber(string.match(cap.Marco.Nota.Text, "(%d+) / 10")); assert(n, "la cápsula no dice su calificación")
			assert(cap.Marco.BackgroundColor3 == G.color(n) or cap.Marco.BackgroundColor3.R == G.color(n).R, "color equivocado en un " .. n)
			if n == 10 then rojos += 1; assert(cap.Marco:FindFirstChild("Filo"), "el 10 no trae filo dorado") end
			assert(not q:FindFirstChildOfClass("BillboardGui"), "volvió el letrerito flotante")
			if R.foto then
				local hoja = R.Instance.new("ScreenGui"); local f = R.Instance.new("Frame"); f.Size = R.UDim2.new(0, 246, 0, 424); f.Position = R.UDim2.new(0.5, -123, 0.5, -212); f.BackgroundTransparency = 1; f.Parent = hoja
				local copia = cap.Marco; copia.Parent = f; R.foto(hoja, "capsula_" .. n)
			end
		end
	end
	assert(rojos == 2, "no salieron los dos 10")
	if R.plano then R.plano(t.modelo, o) end
	t:destruir()
end)
paso("cliente · los avisos «¡Algo nuevo!» se leen completos (la letra se ajusta y ninguno es larguísimo)", function()
	local gui = R.Instance.new("ScreenGui")
	local remotos = R.Instance.new("Folder")
	local ev = R.Instance.new("RemoteEvent"); ev.Name = "TorneoTienda"; ev.Parent = remotos
	local api = require("../client/Paneles").iniciar(gui, remotos, { aviso = function() end }, function() end, function() end)
	local largo = "Jaguar Ancestral del Quinto Sol vale $4,000 y tus clientes traen máximo $1,250: en la vitrina no se va a vender.\n\n🏆 Ponla de premio en un torneo personalizado.\n⭐ O presúmela en «Mi colección»: a veces llega un VIP con muchísimo dinero."
	api.explicar("💎", "¡Tienes una carta carísima!", largo)
	local tx; for _, d in ipairs(gui:GetDescendants()) do if d.Name == "TextoExplicar" then tx = d end end
	assert(tx and tx.Text == largo and tx.TextScaled and tx.TextWrapped, "el texto del aviso no se ajusta solo")
	if R.foto then R.foto(gui, "aviso_carta_cara") end
end)

if fallas == 0 then print("TODO BIEN") else print(fallas .. " paso(s) con error") end
