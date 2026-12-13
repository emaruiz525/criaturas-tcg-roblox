--!nocheck
-- Guardado en la nube de cada jugador (DataStore), con reintentos y candado de sesión
-- para que dos servidores no pisen la misma partida.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local store = DataStoreService:GetDataStore("Perfiles")
local CANDADO_SEG = 180

local Perfiles = {}
Perfiles.cargados = {} :: { [Player]: any }

local function nuevo()
	return { dinero = 120, xp = 0, nivel = 1, coleccion = {}, sobresAbiertos = 0, creado = os.time() }
end

local function conReintentos(f)
	for intento = 1, 4 do
		local ok, res = pcall(f)
		if ok then return true, res end
		warn("[Perfiles] intento " .. intento .. ": " .. tostring(res))
		task.wait(1.5 * intento)
	end
	return false
end

function Perfiles.cargar(jugador: Player)
	local clave = "j_" .. jugador.UserId
	-- Al cambiar de servidor, el servidor anterior tarda unos segundos en soltar la partida. Antes se sacaba
	-- al jugador al instante («No pudimos cargar tu partida»); ahora se espera hasta ~60 s a que la suelte.
	local ok, datos
	for espera = 1, 12 do
		ok, datos = conReintentos(function()
		return store:UpdateAsync(clave, function(viejo)
			viejo = viejo or nuevo()
			local s = viejo._sesion
			if s and s.job ~= game.JobId and os.time() - s.t < CANDADO_SEG then
				return nil -- otro servidor la tiene abierta: no tocar
			end
			viejo._sesion = { job = game.JobId, t = os.time() }
			return viejo
		end)
		end)
		local tomada = ok and datos and not (datos._sesion and datos._sesion.job ~= game.JobId)
		if tomada or not jugador.Parent then break end
		task.wait(5)
	end
	if not jugador.Parent then return nil end
	if not ok or not datos or (datos._sesion and datos._sesion.job ~= game.JobId) then
		jugador:Kick("No pudimos cargar tu partida. Vuelve a entrar en un minuto.")
		return nil
	end
	for k, v in pairs(nuevo()) do if datos[k] == nil then datos[k] = v end end
	Perfiles.cargados[jugador] = datos
	if not jugador.Parent then -- se fue mientras cargaba: soltar el candado
		Perfiles.guardar(jugador, true)
		Perfiles.cargados[jugador] = nil
		return nil
	end
	return datos
end

-- Respaldo de la partida antes de «Empezar de cero» (portada). Se guarda aparte y no se borra: si alguien se
-- arrepiente, se puede recuperar desde aquí (clave r_<UserId>, con la fecha).
local respaldos = DataStoreService:GetDataStore("Respaldos")
function Perfiles.respaldar(jugador: Player): boolean
	local datos = Perfiles.cargados[jugador]
	if not datos then return false end
	local copia = table.clone(datos)
	copia._sesion = nil
	copia._respaldado = os.time()
	local ok = conReintentos(function() respaldos:SetAsync("r_" .. jugador.UserId, copia) end)
	return ok
end
-- Deja la partida como nueva (mismo objeto, para que todo lo que la tiene en la mano vea el cambio)
function Perfiles.reiniciar(jugador: Player)
	local datos = Perfiles.cargados[jugador]
	if not datos then return end
	local sesion = datos._sesion
	for k in pairs(datos) do datos[k] = nil end
	for k, v in pairs(nuevo()) do datos[k] = v end
	datos._sesion = sesion
	datos.reiniciado = os.time()
	Perfiles.guardar(jugador)
end

function Perfiles.guardar(jugador: Player, soltar: boolean?)
	local datos = Perfiles.cargados[jugador]
	if not datos then return end
	datos._sesion = if soltar then nil else { job = game.JobId, t = os.time() }
	conReintentos(function()
		return store:UpdateAsync("j_" .. jugador.UserId, function(viejo)
			if viejo and viejo._sesion and viejo._sesion.job ~= game.JobId then return nil end
			return datos
		end)
	end)
end

Players.PlayerRemoving:Connect(function(j)
	Perfiles.guardar(j, true)
	Perfiles.cargados[j] = nil
end)

game:BindToClose(function()
	if RunService:IsStudio() then task.wait(1) end
	local pendientes = 0
	for j in pairs(Perfiles.cargados) do
		pendientes += 1
		task.spawn(function() Perfiles.guardar(j, true); pendientes -= 1 end)
	end
	local inicio = os.clock()
	while pendientes > 0 and os.clock() - inicio < 25 do task.wait(0.2) end
end)

-- Guardado automático cada 60 s
task.spawn(function()
	while true do
		task.wait(60)
		for j in pairs(Perfiles.cargados) do task.spawn(Perfiles.guardar, j, false) end
	end
end)

return Perfiles
