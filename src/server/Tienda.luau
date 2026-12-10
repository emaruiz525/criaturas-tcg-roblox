--!nocheck
-- La tienda de cada jugador: local 3D, estante, caja registradora, entregas, clientes y el ciclo del día.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Tienda = {}
Tienda.__index = Tienda

local CAJA_SOBRES = 10      -- sobres por caja (como en la web)
local CAP_ESTANTE = 20      -- sobres que caben en el estante
local DURACION_DIA = 240    -- segundos de un día de tienda
local ESPERA_ENTREGA = 6    -- segundos para que llegue la caja
local PACIENCIA = 45        -- segundos que un cliente espera en la fila
local SEPARACION = 70       -- distancia entre lotes de tiendas

local ocupados = {} -- lotes usados
local tiendas = {} :: { [Player]: any }

local function parte(props, padre)
	local p = Instance.new("Part")
	p.Anchored = true; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = padre
	return p
end

local function cartel(parteBase, texto, cara)
	local g = Instance.new("SurfaceGui"); g.Face = cara or Enum.NormalId.Front; g.PixelsPerStud = 40; g.Parent = parteBase
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true
	t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.fromRGB(255, 210, 61); t.Text = texto; t.Parent = g
	return t
end

local function globo(adorno, texto, segundos)
	local b = adorno:FindFirstChild("Globo")
	if b then b:Destroy() end
	b = Instance.new("BillboardGui"); b.Name = "Globo"; b.Size = UDim2.new(0, 200, 0, 50); b.StudsOffset = Vector3.new(0, 3.2, 0); b.AlwaysOnTop = true; b.Parent = adorno
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = Color3.new(1, 1, 1); t.TextScaled = true
	t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.fromRGB(27, 21, 56); t.Text = texto; t.Parent = b
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = t
	if segundos then task.delay(segundos, function() if b.Parent then b:Destroy() end end) end
end

local FRASES = {
	compra = { "¡Me llevo uno!", "¿Me saldrá una mítica?", "Uno para la colección", "¡Este sobre se ve bueno!" },
	vacio = { "No hay sobres 😞", "¿Y los sobres?", "Vuelvo otro día…" },
	gracias = { "¡Gracias!", "¡Nos vemos!", "¡Qué buen servicio!" },
	enojo = { "¡Qué lento! 😠", "Mejor me voy…" },
}
local function frase(tipo) local l = FRASES[tipo]; return l[math.random(1, #l)] end

-- ===== Construcción del local =====
function Tienda.construir(jugador: Player, perfil, avisar)
	local lote = 1
	while ocupados[lote] do lote += 1 end
	ocupados[lote] = true
	local o = Vector3.new(((lote - 1) % 5) * SEPARACION - 2 * SEPARACION, 0, -90 - math.floor((lote - 1) / 5) * 80) -- lotes en filas de 5
	local m = Instance.new("Model"); m.Name = "Tienda_" .. jugador.Name

	local MADERA = Color3.fromRGB(160, 110, 70)
	parte({ Name = "Piso", Size = Vector3.new(40, 1, 36), Position = o + Vector3.new(0, 0.5, 0), Color = Color3.fromRGB(235, 220, 190), Material = Enum.Material.WoodPlanks }, m)
	parte({ Name = "Banqueta", Size = Vector3.new(40, 0.6, 14), Position = o + Vector3.new(0, 0.3, 25), Color = Color3.fromRGB(150, 150, 160), Material = Enum.Material.Concrete }, m)
	local pared = { Color = Color3.fromRGB(255, 240, 220), Material = Enum.Material.SmoothPlastic }
	local function muro(nombre, tam, pos) local p = parte(pared, m); p.Name = nombre; p.Size = tam; p.Position = o + pos; return p end
	muro("Fondo", Vector3.new(40, 12, 1), Vector3.new(0, 6.5, -18))
	muro("Izq", Vector3.new(1, 12, 36), Vector3.new(-20, 6.5, 0))
	muro("Der", Vector3.new(1, 12, 36), Vector3.new(20, 6.5, 0))
	muro("FrenteI", Vector3.new(14, 12, 1), Vector3.new(-13, 6.5, 18))
	muro("FrenteD", Vector3.new(14, 12, 1), Vector3.new(13, 6.5, 18))
	muro("Dintel", Vector3.new(12, 3, 1), Vector3.new(0, 11, 18))
	local letrero = parte({ Name = "Letrero", Size = Vector3.new(22, 4, 0.6), Position = o + Vector3.new(0, 15, 18.6), Color = Color3.fromRGB(46, 30, 96) }, m)
	cartel(letrero, "Tienda de " .. jugador.DisplayName)

	-- Estante con sobres
	local estante = parte({ Name = "Estante", Size = Vector3.new(12, 7, 3), Position = o + Vector3.new(-10, 4.5, -15), Color = MADERA, Material = Enum.Material.Wood }, m)
	for i = 1, 3 do parte({ Name = "Repisa", Size = Vector3.new(12.2, 0.3, 3.4), Position = o + Vector3.new(-10, 1.8 + i * 2, -14.8), Color = MADERA:Lerp(Color3.new(0, 0, 0), 0.2) }, m) end
	local cEstante = parte({ Name = "CartelEstante", Size = Vector3.new(8, 1.6, 0.3), Position = o + Vector3.new(-10, 9, -13.3), Color = Color3.fromRGB(46, 30, 96) }, m)
	local tEstante = cartel(cEstante, "")
	local pEstante = Instance.new("ProximityPrompt"); pEstante.ActionText = "Surtir sobres"; pEstante.ObjectText = "Estante"; pEstante.HoldDuration = 0.3; pEstante.MaxActivationDistance = 12; pEstante.RequiresLineOfSight = false; pEstante.Parent = estante
	local sobresVisibles = Instance.new("Folder"); sobresVisibles.Name = "Sobres"; sobresVisibles.Parent = m

	-- Mostrador y caja registradora
	local mostrador = parte({ Name = "Mostrador", Size = Vector3.new(10, 3.5, 3), Position = o + Vector3.new(10, 2.75, -6), Color = MADERA, Material = Enum.Material.Wood }, m)
	local registradora = parte({ Name = "Registradora", Size = Vector3.new(2.4, 1.6, 1.8), Position = o + Vector3.new(10, 5.3, -6.5), Color = Color3.fromRGB(60, 60, 70) }, m)
	local pCobrar = Instance.new("ProximityPrompt"); pCobrar.ActionText = "Cobrar"; pCobrar.ObjectText = "Caja"; pCobrar.HoldDuration = 0.4; pCobrar.MaxActivationDistance = 12; pCobrar.RequiresLineOfSight = false; pCobrar.Enabled = false; pCobrar.Parent = registradora

	-- Lugar de entregas (junto a la puerta)
	local zonaEntrega = o + Vector3.new(14, 2, 12)
	local spawnJugador = o + Vector3.new(4, 3, 4)
	local puerta = o + Vector3.new(0, 3, 30)
	local frenteEstante = o + Vector3.new(-10, 3, -10)
	local fila = {}
	for i = 1, 5 do fila[i] = o + Vector3.new(10, 3, -2 + (i - 1) * 3.5) end

	m.Parent = workspace

	local t = setmetatable({
		jugador = jugador, perfil = perfil, avisar = avisar, modelo = m, lote = lote, o = o,
		tEstante = tEstante, pEstante = pEstante, pCobrar = pCobrar, sobresVisibles = sobresVisibles,
		zonaEntrega = zonaEntrega, spawn = spawnJugador, puerta = puerta, frenteEstante = frenteEstante, filaPos = fila,
		fila = {}, clientes = 0, abierta = false, restante = 0, hoy = { ventas = 0, ingresos = 0, sinStock = 0, enojados = 0 },
		cajasEnCamino = 0,
	}, Tienda)
	perfil.tienda = perfil.tienda or { estante = 0, bodega = 0, dia = 1 }
	if (perfil.tienda.enCamino or 0) > 0 then -- cajas que llegaron mientras no estabas
		perfil.tienda.bodega += perfil.tienda.enCamino
		perfil.tienda.enCamino = 0
	end
	t:pintarEstante()

	pEstante.Triggered:Connect(function(quien) if quien == jugador then t:surtir() end end)
	pCobrar.Triggered:Connect(function(quien) if quien == jugador then t:cobrar() end end)

	tiendas[jugador] = t
	return t
end

function Tienda.de(j) return tiendas[j] end

function Tienda:estado()
	local ti = self.perfil.tienda
	return { estante = ti.estante, bodega = ti.bodega, capacidad = CAP_ESTANTE, dia = ti.dia, abierta = self.abierta, restante = math.max(0, math.floor(self.restante)), hoy = self.hoy, fila = #self.fila, cajasEnCamino = self.cajasEnCamino }
end

function Tienda:pintarEstante()
	local n = self.perfil.tienda.estante
	self.tEstante.Text = string.format("Sobres: %d / %d", n, CAP_ESTANTE)
	self.pEstante.ObjectText = string.format("Estante · bodega: %d", self.perfil.tienda.bodega)
	self.sobresVisibles:ClearAllChildren()
	for i = 1, n do
		local fila_, col = math.floor((i - 1) / 7), (i - 1) % 7
		parte({ Name = "Sobre", Size = Vector3.new(1.1, 1.6, 0.2), Position = self.o + Vector3.new(-14.5 + col * 1.5, 2.9 + fila_ * 2, -13.6), Color = Color3.fromRGB(255, 122, 61), Material = Enum.Material.Foil, CanCollide = false }, self.sobresVisibles)
	end
end

-- ===== Mercancía =====
function Tienda:pedirCaja()
	local p = self.perfil
	local costo = CAJA_SOBRES * 3
	if self.cajasEnCamino >= 2 then return false, "Ya tienes 2 cajas en camino" end
	if p.dinero < costo then return false, "No te alcanza: la caja cuesta $" .. costo end
	p.dinero -= costo
	self.cajasEnCamino += 1
	p.tienda.enCamino = (p.tienda.enCamino or 0) + CAJA_SOBRES
	self.avisar("📦 Caja pedida: llega en " .. ESPERA_ENTREGA .. " s junto a la puerta")
	task.delay(ESPERA_ENTREGA, function()
		if not self.modelo.Parent then return end
		local caja = parte({ Name = "Caja", Size = Vector3.new(3, 2.4, 3), Position = self.zonaEntrega + Vector3.new(math.random(-2, 2), 0, 0), Color = Color3.fromRGB(196, 150, 95), Material = Enum.Material.Cardboard }, self.modelo)
		cartel(caja, "10 sobres", Enum.NormalId.Top)
		local pr = Instance.new("ProximityPrompt"); pr.ActionText = "Recoger caja"; pr.ObjectText = "10 sobres Origen"; pr.HoldDuration = 0.3; pr.MaxActivationDistance = 10; pr.RequiresLineOfSight = false; pr.Parent = caja
		self.avisar("📦 ¡Llegó tu caja! Recógela junto a la puerta")
		pr.Triggered:Connect(function(quien)
			if quien ~= self.jugador or not caja.Parent then return end
			caja:Destroy()
			self.cajasEnCamino -= 1
			self.perfil.tienda.bodega += CAJA_SOBRES
			self.perfil.tienda.enCamino = math.max(0, (self.perfil.tienda.enCamino or 0) - CAJA_SOBRES)
			self:pintarEstante()
			self.avisar("✅ 10 sobres a la bodega. Ve al estante para surtir")
			self:emitir()
		end)
	end)
	return true
end

function Tienda:surtir()
	local ti = self.perfil.tienda
	local cabe = CAP_ESTANTE - ti.estante
	local n = math.min(cabe, ti.bodega)
	if n <= 0 then
		self.avisar(ti.bodega == 0 and "No tienes sobres en bodega: pide una caja 📦" or "El estante ya está lleno")
		return
	end
	ti.bodega -= n; ti.estante += n
	self:pintarEstante()
	self.avisar(string.format("🛒 Surtiste %d sobres", n))
	self:emitir()
end

-- ===== Clientes =====
local function crearCliente(pos)
	local desc = Instance.new("HumanoidDescription")
	local colores = { Color3.fromRGB(255, 204, 153), Color3.fromRGB(198, 134, 66), Color3.fromRGB(141, 85, 36), Color3.fromRGB(241, 194, 125) }
	local piel = colores[math.random(1, #colores)]
	desc.HeadColor = piel; desc.LeftArmColor = piel; desc.RightArmColor = piel; desc.TorsoColor = Color3.fromHSV(math.random(), 0.6, 0.9); desc.LeftLegColor = Color3.fromRGB(40, 50, 90); desc.RightLegColor = Color3.fromRGB(40, 50, 90)
	local ok, npc = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15) end)
	if not ok then return nil end
	npc.Name = "Cliente"
	npc:PivotTo(CFrame.new(pos))
	npc.Parent = workspace
	local hum = npc:FindFirstChildOfClass("Humanoid")
	hum.WalkSpeed = 10; hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	for _, p in ipairs(npc:GetDescendants()) do
		if p:IsA("BasePart") then p.CollisionGroup = "Clientes" end
	end
	if npc.PrimaryPart then pcall(function() npc.PrimaryPart:SetNetworkOwner(nil) end) end
	return npc, hum
end

local function caminar(hum, destino, limite)
	hum:MoveTo(destino)
	local hecho = false
	local c = hum.MoveToFinished:Connect(function() hecho = true end)
	local t0 = os.clock()
	while not hecho and os.clock() - t0 < (limite or 8) and hum.Parent do task.wait(0.1) end
	c:Disconnect()
end

function Tienda:acomodarFila()
	for i, c in ipairs(self.fila) do
		if c.hum.Parent then c.hum:MoveTo(self.filaPos[math.min(i, #self.filaPos)]) end
	end
	self.pCobrar.Enabled = #self.fila > 0
	if #self.fila > 0 then self.pCobrar.ObjectText = string.format("Caja · %d en fila", #self.fila) end
end

function Tienda:nuevoCliente()
	if not self.abierta or self.clientes >= 6 then return end
	local npc, hum = crearCliente(self.puerta + Vector3.new(math.random(-4, 4), 0, 6))
	if not npc then return end
	self.clientes += 1
	local function irse(texto)
		if texto then globo(npc:FindFirstChild("Head") or npc.PrimaryPart, texto, 3) end
		caminar(hum, self.puerta + Vector3.new(math.random(-3, 3), 0, 10), 10)
		npc:Destroy(); self.clientes -= 1
	end
	task.spawn(function()
		caminar(hum, self.puerta, 8)
		caminar(hum, self.frenteEstante + Vector3.new(math.random(-3, 3), 0, 0), 10)
		task.wait(1 + math.random())
		local ti = self.perfil.tienda
		if ti.estante <= 0 or not self.abierta then
			self.hoy.sinStock += 1
			self.avisar("😞 Un cliente se fue: no había sobres en el estante")
			return irse(frase("vacio"))
		end
		ti.estante -= 1; self:pintarEstante()
		globo(npc:FindFirstChild("Head") or npc.PrimaryPart, frase("compra"), 2.5)
		local c = { npc = npc, hum = hum, cobrado = false }
		table.insert(self.fila, c)
		self:acomodarFila()
		self:emitir()
		local t0 = os.clock()
		while not c.cobrado and os.clock() - t0 < PACIENCIA and npc.Parent do task.wait(0.25) end
		if not c.cobrado then
			local i = table.find(self.fila, c); if i then table.remove(self.fila, i) end
			ti.estante += 1; self:pintarEstante() -- devuelve el sobre
			self.hoy.enojados += 1
			self.avisar("😠 Un cliente se cansó de esperar en la caja")
			self:acomodarFila(); self:emitir()
			return irse(frase("enojo"))
		end
		irse(frase("gracias"))
	end)
end

function Tienda:cobrar()
	local c = table.remove(self.fila, 1)
	if not c then return end
	c.cobrado = true
	local precio = 5 -- precio de mercado del Sobre Origen (web: PACKS.origen.market)
	self.perfil.dinero += precio
	self.hoy.ventas += 1; self.hoy.ingresos += precio
	self.avisar("💰 +$" .. precio .. " · venta de un Sobre Origen")
	self:acomodarFila()
	self:emitir()
end

-- ===== El día =====
function Tienda:abrir()
	if self.abierta then return end
	self.abierta = true; self.restante = DURACION_DIA
	self.hoy = { ventas = 0, ingresos = 0, sinStock = 0, enojados = 0 }
	self.avisar("🔓 ¡Abriste la tienda! Día " .. self.perfil.tienda.dia)
	self:emitir()
	task.spawn(function()
		local siguiente = 3
		while self.abierta and self.modelo.Parent do
			task.wait(1)
			self.restante -= 1
			siguiente -= 1
			if siguiente <= 0 then
				self:nuevoCliente()
				siguiente = math.random(7, 13)
			end
			if self.restante % 5 == 0 then self:emitir() end
			if self.restante <= 0 then self:cerrar() end
		end
	end)
end

function Tienda:cerrar()
	if not self.abierta then return end
	self.abierta = false
	local resumen = { dia = self.perfil.tienda.dia, ventas = self.hoy.ventas, ingresos = self.hoy.ingresos, sinStock = self.hoy.sinStock, enojados = self.hoy.enojados }
	self.perfil.tienda.dia += 1
	self.emitirResumen(resumen)
	self:emitir()
end

function Tienda:destruir()
	self.abierta = false
	if self.modelo then self.modelo:Destroy() end
	ocupados[self.lote] = nil
	tiendas[self.jugador] = nil
end

return Tienda
