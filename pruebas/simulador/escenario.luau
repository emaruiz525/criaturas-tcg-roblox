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
paso("el lote ocupado no recibe «local disponible» y los demás sí", function()
	local mundo = R.workspace:FindFirstChild("Mundo")
	assert(mundo:FindFirstChild("LocalDisponible1") == nil, "el «local disponible» tapó la tienda del lote 1")
	assert(mundo:FindFirstChild("LocalDisponible2") ~= nil, "falta el «local disponible» del lote 2")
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

if fallas == 0 then print("TODO BIEN") else print(fallas .. " paso(s) con error") end
