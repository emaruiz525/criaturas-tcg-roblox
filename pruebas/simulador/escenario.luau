--!nocheck
-- Escenario del simulador: arma la ciudad y la tienda de un jugador nuevo y de uno avanzado (con Sala de juego,
-- mesas y estantes 5 y 6), corre sus tareas y avisa cualquier error. Si todo sale bien imprime «TODO BIEN».
local R = require("../roblox")
local rs = R.servicio("ReplicatedStorage")
local comp = R.Instance.new("Folder"); comp.Name = "Compartido"; comp.Parent = rs
for _, n in ipairs({ "Sobres", "Reloj", "ArteSobres", "Duelo" }) do local m = R.Instance.new("ModuleScript"); m.Name = n; m.Parent = comp end
local datos = R.Instance.new("Folder"); datos.Name = "Datos"; datos.Parent = comp
for _, n in ipairs({ "ArteCartas", "CardShows", "Cartas", "Colecciones", "Rarezas", "Sobres" }) do local m = R.Instance.new("ModuleScript"); m.Name = n; m.Parent = datos end

local fallas = 0
local function paso(nombre, f)
	local ok, err = pcall(f)
	if ok then print("✅ " .. nombre) else fallas += 1; print("❌ " .. nombre .. "\n   " .. tostring(err)) end
	return ok
end

local Tienda, Ciudad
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
end)
if fallas == 0 then print("TODO BIEN") else print(fallas .. " paso(s) con error") end
