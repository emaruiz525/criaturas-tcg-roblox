--!nocheck
-- Seguro (7.15): la puerta de entrada de todo lo que manda un jugador al servidor.
-- Lo que encontró la revisión antes de lanzar (15 dic):
--   · Un número «NaN» o infinito mandado desde el cliente pasaba todas las revisiones («dinero < costo» da falso
--     con NaN) y dejaba el dinero en «nan»: compras gratis para siempre. Además un NaN guardado puede hacer que
--     el DataStore falle sin avisar y el jugador pierda la partida.
--   · Mandar lo mismo muchas veces por segundo (precios, reacciones) podía trabar el servidor de todos.
-- Por eso todos los remotos pasan por aquí: se rechaza cualquier número que no sea finito, textos larguísimos,
-- tablas gigantes o anidadas de más, y cada jugador tiene un límite de llamadas por segundo por remoto.
local Seguro = {}

local MAX_TEXTO = 300
local MAX_LLAVES = 60
local MAX_PROFUNDIDAD = 3

local function limpio(v, prof)
	local t = type(v)
	if t == "number" then return v == v and v ~= math.huge and v ~= -math.huge end
	if t == "string" then return #v <= MAX_TEXTO end
	if t == "boolean" or t == "nil" then return true end
	if t == "table" then
		if prof >= MAX_PROFUNDIDAD then return false end
		local n = 0
		for k, x in pairs(v) do
			n += 1
			if n > MAX_LLAVES then return false end
			if not limpio(k, prof + 1) or not limpio(x, prof + 1) then return false end
		end
		return true
	end
	return false -- instancias, funciones, etc.
end
function Seguro.limpio(...)
	for i = 1, select("#", ...) do
		if not limpio((select(i, ...)), 0) then return false end
	end
	return true
end

-- número finito dentro de un rango (o nil)
function Seguro.num(x, min, max)
	x = tonumber(x)
	if not x or x ~= x or x == math.huge or x == -math.huge then return nil end
	if min and x < min then return nil end
	if max and x > max then return nil end
	return x
end

-- límite de frecuencia: cuántas llamadas por segundo deja pasar cada remoto por jugador
local cubetas = {}
local function deja(j, nombre, porSegundo)
	local k = j.UserId .. ":" .. nombre
	local ahora = os.clock()
	local c = cubetas[k]
	if not c then c = { fichas = porSegundo, t = ahora }; cubetas[k] = c end
	c.fichas = math.min(porSegundo, c.fichas + (ahora - c.t) * porSegundo)
	c.t = ahora
	if c.fichas < 1 then return false end
	c.fichas -= 1
	return true
end
function Seguro.olvidar(j)
	local pre = j.UserId .. ":"
	for k in pairs(cubetas) do if string.sub(k, 1, #pre) == pre then cubetas[k] = nil end end
end

local RECHAZO = { ok = false, error = "Datos inválidos" }
local LENTO = { ok = false, error = "Más despacio 🙂" }

-- RemoteFunction protegida
function Seguro.invocar(remoto, fn, porSegundo)
	porSegundo = porSegundo or 12
	remoto.OnServerInvoke = function(j, ...)
		if not Seguro.limpio(...) then
			warn(string.format("[Seguro] %s mandó datos inválidos a %s", j.Name, remoto.Name))
			return RECHAZO
		end
		if not deja(j, remoto.Name, porSegundo) then return LENTO end
		return fn(j, ...)
	end
end

-- RemoteEvent protegido
function Seguro.evento(remoto, fn, porSegundo)
	porSegundo = porSegundo or 8
	return remoto.OnServerEvent:Connect(function(j, ...)
		if not Seguro.limpio(...) then return end
		if not deja(j, remoto.Name, porSegundo) then return end
		fn(j, ...)
	end)
end

-- Antes de guardar: cambia cualquier NaN o infinito que se haya colado por 0 y avisa en la consola,
-- para que el DataStore nunca rechace la partida en silencio.
function Seguro.limpiarPerfil(p, ruta, vistos)
	vistos = vistos or {}
	if type(p) ~= "table" or vistos[p] then return 0 end
	vistos[p] = true
	local n = 0
	for k, v in pairs(p) do
		if type(v) == "number" and (v ~= v or v == math.huge or v == -math.huge) then
			p[k] = 0
			n += 1
			warn(string.format("[Seguro] valor inválido en %s.%s: se puso en 0", ruta or "perfil", tostring(k)))
		elseif type(v) == "table" then
			n += Seguro.limpiarPerfil(v, (ruta or "perfil") .. "." .. tostring(k), vistos)
		end
	end
	return n
end

return Seguro
