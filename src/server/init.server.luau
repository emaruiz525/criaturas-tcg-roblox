--!nocheck
-- Servidor de Criaturas TCG: aquí se decide el dinero, las cartas y los sobres.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Sobres = require(Compartido.Sobres)
local Perfiles = require(script.Perfiles)
local Tienda = require(script.Tienda)
local Coleccion = require(script.Coleccion)
local PhysicsService = game:GetService("PhysicsService")
pcall(function()
	PhysicsService:RegisterCollisionGroup("Clientes")
	PhysicsService:CollisionGroupSetCollidable("Clientes", "Clientes", false)
end)

-- Remotos
local remotos = Instance.new("Folder"); remotos.Name = "Remotos"
local fObtener = Instance.new("RemoteFunction"); fObtener.Name = "ObtenerPerfil"; fObtener.Parent = remotos
local fAbrir = Instance.new("RemoteFunction"); fAbrir.Name = "ComprarYAbrir"; fAbrir.Parent = remotos
local fPrueba = Instance.new("RemoteFunction"); fPrueba.Name = "DineroPrueba"; fPrueba.Parent = remotos
local fPedirCaja = Instance.new("RemoteFunction"); fPedirCaja.Name = "PedirCaja"; fPedirCaja.Parent = remotos
local fPrecio = Instance.new("RemoteFunction"); fPrecio.Name = "Precio"; fPrecio.Parent = remotos
local fAbrirTienda = Instance.new("RemoteFunction"); fAbrirTienda.Name = "AbrirTienda"; fAbrirTienda.Parent = remotos
local eEstado = Instance.new("RemoteEvent"); eEstado.Name = "Estado"; eEstado.Parent = remotos
local eAviso = Instance.new("RemoteEvent"); eAviso.Name = "Aviso"; eAviso.Parent = remotos
local eResumenDia = Instance.new("RemoteEvent"); eResumenDia.Name = "ResumenDia"; eResumenDia.Parent = remotos
local fIniciarCobro = Instance.new("RemoteFunction"); fIniciarCobro.Name = "IniciarCobro"; fIniciarCobro.Parent = remotos
local fTerminarCobro = Instance.new("RemoteFunction"); fTerminarCobro.Name = "TerminarCobro"; fTerminarCobro.Parent = remotos
local eCancelarCobro = Instance.new("RemoteEvent"); eCancelarCobro.Name = "CancelarCobro"; eCancelarCobro.Parent = remotos
local eAbrirCobro = Instance.new("RemoteEvent"); eAbrirCobro.Name = "AbrirCobro"; eAbrirCobro.Parent = remotos
local eEscenario = Instance.new("RemoteEvent"); eEscenario.Name = "Escenario"; eEscenario.Parent = remotos
local eShow = Instance.new("RemoteEvent"); eShow.Name = "Show"; eShow.Parent = remotos
local eTomado = Instance.new("RemoteEvent"); eTomado.Name = "SobreTomado"; eTomado.Parent = remotos
local eMenu = Instance.new("RemoteEvent"); eMenu.Name = "AbrirMenu"; eMenu.Parent = remotos
local fColeccion = Instance.new("RemoteFunction"); fColeccion.Name = "Coleccion"; fColeccion.Parent = remotos
remotos.Parent = ReplicatedStorage

-- Solo mientras probamos: quienes pueden darse dinero con el botón de prueba (dueño del juego)
local PROBADORES = { [12143870341] = true }
local function esProbador(j) return PROBADORES[j.UserId] == true or j.UserId == game.CreatorId end

local rng = Random.new()
local function aleatorio() return rng:NextNumber() end
local ultimaAccion: { [Player]: number } = {}

local function resumen(p, j)
	local vistas, unicas, total = {}, 0, 0
	for clave, cant in pairs(p.coleccion) do
		total += cant
		local n = tonumber((string.gsub(clave, "%*", "")))
		if n and n <= 206 and not vistas[n] then vistas[n] = true; unicas += 1 end
	end
	local hoy = os.date("!*t")
	local temp = Sobres.temporadaActiva(hoy.month, hoy.day)
	local t = Tienda.de(j)
	return { tienda = t and t:estado() or nil, probador = esProbador(j), dinero = p.dinero, nivel = p.nivel, xp = p.xp, unicas = unicas, total = total, sobresAbiertos = p.sobresAbiertos, tutorial = p.tutorial == true, temporada = temp and temp.sobre or nil }
end

local function prepararTienda(j, p)
	local t = Tienda.construir(j, p, function(msg) eAviso:FireClient(j, msg) end)
	t.emitir = function(self) eEstado:FireClient(j, resumen(p, j)) end
	t.emitirResumen = function(r) eResumenDia:FireClient(j, r) end
	t.abrirEscenario = function() eEscenario:FireClient(j) end
	t.abrirMenu = function(cual) eMenu:FireClient(j, cual) end
	-- «Tomar uno» del estante: se abre gratis (el sobre ya se pagó con la caja)
	t.abrirTomado = function(tipo)
		local cartas = Sobres.abrir(tipo, aleatorio)
		local nuevas = {}
		for i, k in ipairs(cartas) do
			nuevas[i] = (p.coleccion[k] or 0) == 0
			p.coleccion[k] = (p.coleccion[k] or 0) + 1
		end
		p.sobresAbiertos += 1
		eTomado:FireClient(j, tipo, cartas, nuevas, resumen(p, j))
	end
	t.abrirCobro = function(tk, n) eAbrirCobro:FireClient(j, tk, n) end
	local function llevar(char)
		local raiz = char:WaitForChild("HumanoidRootPart", 10)
		if raiz then task.wait(0.2); char:PivotTo(CFrame.new(t.spawn)) end
		-- Sin saltos: en una tienda no hace falta y así nadie se sube a los muebles (también quita el botón de saltar del celular)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then hum.UseJumpPower = false; hum.JumpHeight = 0 end
	end
	if j.Character then task.spawn(llevar, j.Character) end
	j.CharacterAdded:Connect(llevar)
	task.delay(2, function() t:emitir() end)
end

Players.PlayerAdded:Connect(function(j)
	local p = Perfiles.cargar(j)
	if p then prepararTienda(j, p) end
end)
Players.PlayerRemoving:Connect(function(j)
	local t = Tienda.de(j)
	if t then t:destruir() end
end)

fPedirCaja.OnServerInvoke = function(j, tipo, cantidad)
	local t = Tienda.de(j)
	if not t then return { ok = false, error = "Tu tienda aún no carga" } end
	if typeof(tipo) ~= "string" then tipo = "origen" end
	local ok, err = t:pedirCaja(tipo, cantidad)
	t:emitir()
	return { ok = ok, error = err }
end
fPrecio.OnServerInvoke = function(j, tipo, delta)
	local t = Tienda.de(j)
	if not t or typeof(tipo) ~= "string" or typeof(delta) ~= "number" then return false end
	return t:cambiarPrecio(tipo, delta)
end
-- Álbum, gradeo, mesa y vitrina: una sola función con la acción
fColeccion.OnServerInvoke = function(j, accion, a, b)
	local p = Perfiles.cargados[j]
	if not p then return nil end
	local now = os.clock()
	if accion ~= "ver" then
		if ultimaAccion[j] and now - ultimaAccion[j] < 0.25 then return { ok = false, error = "Más despacio" } end
		ultimaAccion[j] = now
	end
	local ok, extra = true, nil
	if accion == "gradear" then ok, extra = Coleccion.gradear(p, a, b)
	elseif accion == "resolver" then ok, extra = Coleccion.resolver(p, tonumber(a), b)
	elseif accion == "mesa" then ok, extra = Coleccion.ponerEnMesa(p, a, tonumber(b))
	elseif accion == "quitarMesa" then ok, extra = Coleccion.quitarDeMesa(p, tonumber(a))
	end
	local t = Tienda.de(j)
	if t and accion ~= "ver" then t:pintarExhibicion() end
	return { ok = ok, error = (not ok) and extra or nil, nueva = ok and type(extra) == "table" and extra or nil, estado = Coleccion.estado(p), perfil = resumen(p, j) }
end

local function cercaDeCaja(j, t)
	local raiz = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
	return raiz and (raiz.Position - t.caja).Magnitude < 20
end
fIniciarCobro.OnServerInvoke = function(j)
	local t = Tienda.de(j)
	if not t or not cercaDeCaja(j, t) then return nil end
	return t:iniciarCobro()
end
fTerminarCobro.OnServerInvoke = function(j, id, valor)
	local t = Tienda.de(j)
	if not t then return { ok = false, error = "Tu tienda aún no carga" } end
	local ok, err = t:terminarCobro(id, valor)
	local siguiente, n = nil, 0
	if ok and t.fila[1] then siguiente, n = t:iniciarCobro() end
	return { ok = ok, error = err, siguiente = siguiente, quedan = n }
end
eCancelarCobro.OnServerEvent:Connect(function(j)
	local t = Tienda.de(j)
	if t then t:cancelarCobro() end
end)

fAbrirTienda.OnServerInvoke = function(j, accion)
	local t = Tienda.de(j)
	if not t then return false end
	if accion == "cerrar" then t:cerrarPuertas()
	elseif accion == "tutorial" then t.perfil.tutorial = true
	else t:abrir() end
	return true
end

fPrueba.OnServerInvoke = function(j)
	local p = Perfiles.cargados[j]
	if not p or not esProbador(j) then return nil end
	p.dinero += 100
	return resumen(p, j)
end

fObtener.OnServerInvoke = function(j)
	local p = Perfiles.cargados[j]
	local espera = 0
	while not p and espera < 15 do task.wait(0.25); espera += 0.25; p = Perfiles.cargados[j] end
	return p and resumen(p, j) or nil
end

fAbrir.OnServerInvoke = function(j, sobreId, enEscenario)
	local p = Perfiles.cargados[j]
	if not p or typeof(sobreId) ~= "string" then return { ok = false, error = "Partida no cargada" } end
	local ahora = os.clock()
	if ultimaAccion[j] and ahora - ultimaAccion[j] < 0.5 then return { ok = false, error = "Más despacio" } end
	ultimaAccion[j] = ahora
	local def = Sobres.datos.sobres[sobreId]
	if not def then return { ok = false, error = "Sobre inválido" } end
	if def.temporada then
		local hoy = os.date("!*t")
		local t = Sobres.temporadaActiva(hoy.month, hoy.day)
		if not t or t.sobre ~= sobreId then return { ok = false, error = "Este sobre no está disponible hoy" } end
	end
	if p.nivel < (def.desbloqueo or 1) then return { ok = false, error = "Se desbloquea en el nivel " .. def.desbloqueo } end
	if p.dinero < def.costo then return { ok = false, error = "No te alcanza: cuesta $" .. def.costo } end
	p.dinero -= def.costo
	local cartas = Sobres.abrir(sobreId, aleatorio)
	local nuevas = {}
	for i, k in ipairs(cartas) do
		nuevas[i] = (p.coleccion[k] or 0) == 0
		p.coleccion[k] = (p.coleccion[k] or 0) + 1
	end
	p.sobresAbiertos += 1
	if enEscenario == true then
		local t = Tienda.de(j)
		if t then t:iniciarShow(cartas) end
	end
	return { ok = true, cartas = cartas, nuevas = nuevas, perfil = resumen(p, j) }
end

-- Reacciones del público mientras volteas cartas, y el final del show
eShow.OnServerEvent:Connect(function(j, que, e)
	local t = Tienda.de(j)
	if not t then return end
	if que == "reaccion" then t:reaccionShow(e) elseif que == "fin" then t:terminarShow(false) end
end)

Players.PlayerRemoving:Connect(function(j) ultimaAccion[j] = nil end)
print("[Criaturas TCG] Servidor listo")
