--!nocheck
-- Simulador mínimo de la API de Roblox para correr el código del servidor fuera de Roblox (con el luau de línea de
-- comandos). No simula física ni red: sirve para detectar errores al CONSTRUIR (la ciudad, la tienda, la sala…),
-- que es justo lo que rompió la versión 38. Lo usa pruebas/simulador/correr.py.
local R = {}

-- ===== Vector3 =====
local V3 = {}
V3.__index = function(v, k)
	if k == "Magnitude" then return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) end
	if k == "Unit" then local m = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z); if m == 0 then return v end return R.Vector3.new(v.X / m, v.Y / m, v.Z / m) end
	return V3[k]
end
local function esV(x) return type(x) == "table" and getmetatable(x) == V3 end
local function v3(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3) end
V3.__add = function(a, b) assert(esV(a) and esV(b), "Vector3 + algo que no es Vector3"); return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) assert(esV(a) and esV(b), "Vector3 - algo que no es Vector3"); return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__mul = function(a, b)
	if type(a) == "number" then return v3(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b) if type(b) == "number" then return v3(a.X / b, a.Y / b, a.Z / b) end return v3(a.X / b.X, a.Y / b.Y, a.Z / b.Z) end
V3.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V3.__tostring = function(v) return string.format("(%g, %g, %g)", v.X, v.Y, v.Z) end
function V3.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function V3.Lerp(a, b, t) return a + (b - a) * t end
R.Vector3 = { new = function(x, y, z) assert(x == nil or type(x) == "number", "Vector3.new necesita números"); return v3(x, y, z) end }
R.Vector3.zero = v3(0, 0, 0); R.Vector3.one = v3(1, 1, 1)

-- ===== CFrame (solo posición + dirección «adelante», suficiente para construir) =====
local CF = {}
CF.__index = function(c, k)
	if k == "Position" or k == "p" then return c.pos end
	if k == "LookVector" then return c.look end
	if k == "X" then return c.pos.X elseif k == "Y" then return c.pos.Y elseif k == "Z" then return c.pos.Z end
	return CF[k]
end
local function cf(pos, look) return setmetatable({ pos = pos, look = look or v3(0, 0, -1) }, CF) end
local function esCF(x) return type(x) == "table" and getmetatable(x) == CF end
CF.__mul = function(a, b)
	assert(esCF(a), "CFrame * … : la izquierda no es CFrame")
	if esCF(b) then return cf(a.pos + b.pos, a.look) end
	if esV(b) then return a.pos + b end
	error("CFrame * algo que no es CFrame ni Vector3")
end
CF.__add = function(a, b) assert(esV(b), "CFrame + algo que no es Vector3"); return cf(a.pos + b, a.look) end
CF.__sub = function(a, b) assert(esV(b), "CFrame - algo que no es Vector3"); return cf(a.pos - b, a.look) end
function CF.Inverse(c) return cf(-c.pos, c.look) end
function CF.Lerp(a, b, t) return cf(a.pos:Lerp(b.pos, t), a.look) end
function CF.ToWorldSpace(a, b) return a * b end
function CF.PointToWorldSpace(a, v) return a.pos + v end
R.CFrame = {
	new = function(x, y, z)
		if esV(x) then return cf(x) end
		return cf(v3(x or 0, y or 0, z or 0))
	end,
	lookAt = function(a, b) assert(esV(a) and esV(b), "CFrame.lookAt necesita dos Vector3"); return cf(a, (b - a).Unit) end,
	Angles = function() return cf(v3(0, 0, 0)) end,
	fromEulerAnglesXYZ = function() return cf(v3(0, 0, 0)) end,
}
R.CFrame.identity = cf(v3(0, 0, 0))

-- ===== Color3, UDim, UDim2, Vector2, rangos y secuencias =====
local C3 = {}
C3.__index = C3
local function c3(r, g, b) return setmetatable({ R = r, G = g, B = b }, C3) end
function C3.Lerp(a, b, t) assert(getmetatable(b) == C3, "Color3:Lerp necesita otro Color3"); return c3(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end
function C3.ToHex() return "ffffff" end
R.Color3 = {
	new = function(r, g, b) return c3(r or 0, g or 0, b or 0) end,
	fromRGB = function(r, g, b) assert(type(r) == "number" and type(g) == "number" and type(b) == "number", "Color3.fromRGB necesita 3 números"); return c3(r / 255, g / 255, b / 255) end,
	fromHex = function(h) assert(type(h) == "string", "Color3.fromHex necesita texto"); return c3(1, 1, 1) end,
	fromHSV = function() return c3(1, 1, 1) end,
}
local simple = function(nombre) return setmetatable({}, { __index = function() return function(...) return { tipo = nombre, ... } end end }) end
R.UDim = { new = function(a, b) return { Scale = a, Offset = b } end }
R.UDim2 = { new = function(a, b, c, d) return { X = { Scale = a, Offset = b }, Y = { Scale = c, Offset = d } } end,
	fromScale = function(a, b) return { X = { Scale = a, Offset = 0 }, Y = { Scale = b, Offset = 0 } } end,
	fromOffset = function(a, b) return { X = { Scale = 0, Offset = a }, Y = { Scale = 0, Offset = b } } end }
R.Vector2 = { new = function(x, y) return { X = x or 0, Y = y or 0 } end }
R.NumberRange = simple("NumberRange")
R.ColorSequence = simple("ColorSequence")
R.NumberSequence = simple("NumberSequence")
R.NumberSequenceKeypoint = simple("NumberSequenceKeypoint")
R.ColorSequenceKeypoint = simple("ColorSequenceKeypoint")
R.TweenInfo = simple("TweenInfo")
R.PhysicalProperties = simple("PhysicalProperties")
R.BrickColor = simple("BrickColor")

-- ===== Enum: cualquier Enum.Algo.Cosa existe =====
-- Valores reales de los Enum que más usamos: si el código pide uno que no existe, aquí falla igual que en Roblox.
-- (La versión 38 usó Enum.Material.CorrugatedSteel, que no existe, y la ciudad dejaba de armarse.)
local VALIDOS = {
	Material = "Plastic SmoothPlastic Neon Wood WoodPlanks Marble Slate Concrete Granite Brick Pebble Cobblestone Rock Sandstone Basalt CrackedLava Limestone Pavement CorrodedMetal DiamondPlate Foil Metal Grass LeafyGrass Sand Fabric Snow Mud Ground Asphalt Salt Ice Glacier Glass ForceField Cardboard Carpet CeramicTiles ClayRoofTiles RoofShingles Leather Plaster Rubber",
	PartType = "Ball Block Cylinder Wedge CornerWedge",
	NormalId = "Top Bottom Front Back Left Right",
	SurfaceType = "Smooth Glue Weld Studs Inlet Universal Hinge Motor SteppingMotor SmoothNoOutlines",
	HumanoidStateType = "FallingDown Ragdoll GettingUp Jumping Swimming Freefall Flying Landed Running RunningNoPhysics StrafingNoPhysics Climbing Seated PlatformStanding Dead Physics None",
	CameraType = "Fixed Attach Watch Track Follow Custom Scriptable Orbital",
	ProductPurchaseDecision = "NotProcessedYet PurchaseGranted",
}
local conjuntos = {}
for g, lista in pairs(VALIDOS) do conjuntos[g] = {}; for n in string.gmatch(lista, "%S+") do conjuntos[g][n] = true end end
R.Enum = setmetatable({}, { __index = function(_, grupo)
	return setmetatable({}, { __index = function(_, nombre)
		if conjuntos[grupo] and not conjuntos[grupo][nombre] then error(nombre .. " is not a valid member of \"Enum." .. grupo .. "\"", 2) end
		return { EnumType = grupo, Name = nombre }
	end })
end })

-- ===== Random =====
R.Random = { new = function(semilla)
	local s = (semilla or 1) % 2147483647
	local function sig() s = (s * 48271) % 2147483647; return s / 2147483647 end
	return {
		NextNumber = function(_, a, b) local x = sig(); if a then return a + (b - a) * x end return x end,
		NextInteger = function(_, a, b) assert(a <= b, "Random:NextInteger con mínimo mayor que máximo"); return a + math.floor(sig() * (b - a + 1)) end,
	}
end }

-- ===== Eventos =====
local function evento()
	local e = { _fns = {} }
	function e:Connect(fn) table.insert(self._fns, fn); return { Disconnect = function() end, Connected = true } end
	function e:Once(fn) return self:Connect(fn) end
	function e:Wait() return nil end
	function e:Fire(...) for _, f in ipairs(self._fns) do f(...) end end
	return e
end

-- ===== Instancias =====
local Inst = {}
local PROPS_POR_DEFECTO = { Size = v3(4, 1, 2), Position = v3(0, 0, 0), Transparency = 0, Anchored = false, CanCollide = true, Name = "" }
local function instancia(clase)
	local o = { ClassName = clase, _hijos = {}, _p = {}, _eventos = {} }
	o._p.Name = clase
	return setmetatable(o, Inst)
end
Inst.__index = function(o, k)
	if Inst[k] then return Inst[k] end
	if k == "Parent" then return rawget(o, "_padre") end
	if k == "CFrame" then local p = o._p.Position or v3(0, 0, 0); return o._p.CFrame or cf(p) end
	local v = o._p[k]
	if v ~= nil then return v end
	-- un hijo con ese nombre (script.Parent.Algo)
	for _, h in ipairs(o._hijos) do if h._p.Name == k then return h end end
	-- eventos: cualquier nombre que termine como evento conocido
	if k:match("Began$") or k:match("Leave$") or k:match("Enter$") or k:match("Triggered$") or k:match("Ended$") or k:match("Activated$") or k:match("Changed$") or k:match("Added$") or k:match("Removing$") or k:match("Finished$") or k == "Touched" or k == "OnServerEvent" or k == "OnClientEvent" or k == "Event" or k == "Completed" or k == "Died" then
		o._eventos[k] = o._eventos[k] or evento()
		return o._eventos[k]
	end
	if PROPS_POR_DEFECTO[k] ~= nil then return PROPS_POR_DEFECTO[k] end
	return nil
end
Inst.__newindex = function(o, k, v)
	if k == "Parent" then
		local viejo = rawget(o, "_padre")
		if viejo then for i, h in ipairs(viejo._hijos) do if h == o then table.remove(viejo._hijos, i) break end end end
		rawset(o, "_padre", v)
		if v then table.insert(v._hijos, o) end
		return
	end
	if k == "CFrame" then assert(esCF(v), o.ClassName .. ".CFrame necesita un CFrame"); o._p.Position = v.pos end
	local esParte = o.ClassName == "SpawnLocation" or o.ClassName == "Part" or o.ClassName == "Seat" or o.ClassName == "WedgePart" or o.ClassName == "MeshPart"
	if (k == "Size" or k == "Position") and esParte then
		assert(esV(v), o.ClassName .. "." .. k .. " necesita un Vector3")
	end
	if k == "Color" and (o.ClassName == "Part" or o.ClassName == "Seat" or o.ClassName == "WedgePart") then assert(getmetatable(v) == C3, o.ClassName .. ".Color necesita un Color3") end
	-- en Roblox poner nil o un tipo equivocado en un color o tamaño de la interfaz truena la ventana a la mitad
	-- (así se quedó sin botón la ventana del torneo personalizado el 14 dic)
	if k:match("Color3$") then assert(getmetatable(v) == C3, o.ClassName .. "." .. k .. " necesita un Color3 (llegó " .. tostring(v) .. ")") end
	o._p[k] = v
end
Inst.__tostring = function(o) return o.ClassName .. "(" .. tostring(o._p.Name) .. ")" end
function Inst.Destroy(o) o.Parent = nil; o._destruido = true end
function Inst.ClearAllChildren(o) for i = #o._hijos, 1, -1 do o._hijos[i]:Destroy() end end
function Inst.GetChildren(o) return table.clone(o._hijos) end
function Inst.GetDescendants(o) local l = {}; local function r(x) for _, h in ipairs(x._hijos) do table.insert(l, h); r(h) end end; r(o); return l end
function Inst.FindFirstChild(o, n, recursivo)
	for _, h in ipairs(o._hijos) do if h._p.Name == n then return h end end
	if recursivo then for _, h in ipairs(o._hijos) do local x = h:FindFirstChild(n, true); if x then return x end end end
	return nil
end
function Inst.WaitForChild(o, n) local h = o:FindFirstChild(n); assert(h, "WaitForChild se quedaría esperando para siempre: " .. tostring(n)); return h end
function Inst.FindFirstChildOfClass(o, c) for _, h in ipairs(o._hijos) do if h.ClassName == c then return h end end end
function Inst.FindFirstChildWhichIsA(o, c) return o:FindFirstChildOfClass(c) end
function Inst.IsA(o, c) return o.ClassName == c or (c == "BasePart" and (o.ClassName == "Part" or o.ClassName == "Seat" or o.ClassName == "SpawnLocation")) or c == "Instance" or (c == "GuiObject" and o.ClassName:match("^Text") ~= nil) end
function Inst.IsDescendantOf(o, a) local p = rawget(o, "_padre"); while p do if p == a then return true end p = rawget(p, "_padre") end return false end
function Inst.SetAttribute(o, k, v) o._p["attr_" .. k] = v end
function Inst.GetAttribute(o, k) return o._p["attr_" .. k] end
function Inst.PivotTo(o, c) assert(esCF(c), "PivotTo necesita un CFrame") end
function Inst.GetPivot(o) return cf(v3(0, 0, 0)) end
function Inst.Sit(o, hum) end
function Inst.MoveTo() end
function Inst.Clone(o) local c = instancia(o.ClassName); for k, v in pairs(o._p) do c._p[k] = v end; return c end
function Inst.GetPropertyChangedSignal(o, k) o._eventos["c_" .. k] = o._eventos["c_" .. k] or evento(); return o._eventos["c_" .. k] end
function Inst.ApplyDescription() end
function Inst.LoadAnimation() return { Play = function() end, Stop = function() end } end
function Inst.FireClient() end
function Inst.FireAllClients() end
R.Instance = { new = function(clase, padre) local o = instancia(clase); if padre then o.Parent = padre end return o end }

-- ===== game, servicios y workspace =====
local game = instancia("DataModel")
local workspace = instancia("Workspace"); workspace.Name = "Workspace"; workspace.Parent = game
function workspace.GetPartBoundsInRadius() return {} end
function workspace.Raycast() return nil end
local servicios = {}
local function servicio(n)
	if not servicios[n] then
		local s = instancia(n); s.Name = n; s.Parent = game
		servicios[n] = s
		if n == "TweenService" then function s.Create() return { Play = function() end, Cancel = function() end, Completed = evento() } end end
		if n == "Players" then function s.GetPlayers() return {} end; function s.GetUserIdFromNameAsync() return 1 end end
		if n == "HttpService" then function s.GenerateGUID() return "guid" end; function s.JSONEncode() return "{}" end end
		if n == "DataStoreService" then function s.GetDataStore() return { GetAsync = function() return nil end, SetAsync = function() end, UpdateAsync = function() end } end end
		if n == "RunService" then s.Heartbeat = evento(); function s.IsStudio() return true end end
		if n == "PhysicsService" then function s.RegisterCollisionGroup() end; function s.CollisionGroupSetCollidable() end end
		if n == "MarketplaceService" then function s.UserOwnsGamePassAsync() return R.paseComprado == true end end
		if n == "PolicyService" then function s.GetPolicyInfoForPlayerAsync() return { ArePaidRandomItemsRestricted = R.sinAleatorios == true, IsPaidItemTradingAllowed = R.sinIntercambio ~= true } end end
	end
	return servicios[n]
end
function game.GetService(_, n) return servicio(n) end
function game.BindToClose() end
game.JobId = "simulador"
servicio("Workspace")
R.game = game
R.workspace = workspace
R.servicio = servicio

-- ===== task: las tareas se guardan y se corren al final (como en Roblox, después de construir) =====
local pendientes = {}
-- reloj virtual: cada task.wait lo adelanta (así los ciclos con os.clock terminan sin esperar de verdad)
R.reloj = 0
R.os = setmetatable({ clock = function() return R.reloj end }, { __index = os })
local deTarea = setmetatable({}, { __mode = "k" }) -- corrutinas creadas por task.*: solo esas ceden en task.wait
local function nueva(f) local co = coroutine.create(f); deTarea[co] = true; return co end
R.task = {
	spawn = function(f, ...) local co = nueva(f); table.insert(pendientes, { co, { ... } }); return co end,
	defer = function(f, ...) local co = nueva(f); table.insert(pendientes, { co, { ... } }); return co end,
	delay = function(_, f, ...) local co = nueva(f); table.insert(pendientes, { co, { ... } }); return co end,
	wait = function(n) R.reloj += (n or 0.03); local co = coroutine.running(); if co and deTarea[co] then coroutine.yield() end return n or 0.03 end,
	cancel = function() end,
}
-- corre cada tarea pendiente unos pasos (los ciclos infinitos de la tienda se detienen solos)
function R.correrTareas(pasos)
	local errores = {}
	for _ = 1, pasos or 3 do
		local lista = pendientes; pendientes = {}
		for _, t in ipairs(lista) do
			if coroutine.status(t[1]) == "suspended" then
				local ok, err = coroutine.resume(t[1], table.unpack(t[2]))
				if not ok then table.insert(errores, tostring(err)) end
				if coroutine.status(t[1]) == "suspended" then table.insert(pendientes, { t[1], {} }) end
			end
		end
	end
	return errores
end
R.typeof = function(x)
	if type(x) == "table" then
		local m = getmetatable(x)
		if m == V3 then return "Vector3" elseif m == CF then return "CFrame" elseif m == C3 then return "Color3" elseif m == Inst then return "Instance" end
	end
	return type(x)
end
R.tick = os.clock
R.time = os.clock
R.wait = R.task.wait
R.warn = function(...) print("WARN", ...) end
R.utf8 = utf8

return R
