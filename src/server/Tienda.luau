--!nocheck
-- La tienda de cada jugador: local 3D, estante, caja registradora, entregas, clientes y el ciclo del día.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Sobres = require(Compartido:WaitForChild("Sobres"))
local Arte = require(Compartido:WaitForChild("Datos"):WaitForChild("ArteCartas"))
local Coleccion = require(script.Parent:WaitForChild("Coleccion"))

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

	-- Estante con sobres: marco abierto (fondo, costados y 3 repisas)
	local EX, EZ = -10, -15.5
	parte({ Name = "EstanteFondo", Size = Vector3.new(12, 8, 0.4), Position = o + Vector3.new(EX, 5, EZ - 1.3), Color = MADERA, Material = Enum.Material.Wood }, m)
	parte({ Name = "EstanteLadoI", Size = Vector3.new(0.4, 8, 3), Position = o + Vector3.new(EX - 6, 5, EZ), Color = MADERA, Material = Enum.Material.Wood }, m)
	parte({ Name = "EstanteLadoD", Size = Vector3.new(0.4, 8, 3), Position = o + Vector3.new(EX + 6, 5, EZ), Color = MADERA, Material = Enum.Material.Wood }, m)
	local REPISAS = { 1.6, 4.1, 6.6 } -- altura de la cara de arriba de cada repisa
	for _, y in ipairs(REPISAS) do
		parte({ Name = "Repisa", Size = Vector3.new(12, 0.3, 3), Position = o + Vector3.new(EX, y - 0.15, EZ), Color = MADERA:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.Wood }, m)
	end
	local estante = parte({ Name = "Estante", Size = Vector3.new(12, 8, 3), Position = o + Vector3.new(EX, 5, EZ), Transparency = 1, CanCollide = false }, m)
	local cEstante = parte({ Name = "CartelEstante", Size = Vector3.new(8, 1.4, 0.3), Position = o + Vector3.new(EX, 9.8, EZ - 1.1), Color = Color3.fromRGB(46, 30, 96) }, m)
	local tEstante = cartel(cEstante, "")
	local pEstante = Instance.new("ProximityPrompt"); pEstante.ActionText = "Surtir sobres"; pEstante.ObjectText = "Estante"; pEstante.HoldDuration = 0.3; pEstante.MaxActivationDistance = 12; pEstante.RequiresLineOfSight = false; pEstante.Parent = estante
	local sobresVisibles = Instance.new("Folder"); sobresVisibles.Name = "Sobres"; sobresVisibles.Parent = m

	-- Mostrador y caja registradora
	local mostrador = parte({ Name = "Mostrador", Size = Vector3.new(10, 3.5, 3), Position = o + Vector3.new(10, 2.75, -6), Color = MADERA, Material = Enum.Material.Wood }, m)
	local registradora = parte({ Name = "Registradora", Size = Vector3.new(2.4, 1.6, 1.8), Position = o + Vector3.new(10, 5.3, -6.5), Color = Color3.fromRGB(60, 60, 70) }, m)
	local pCobrar = Instance.new("ProximityPrompt"); pCobrar.ActionText = "Cobrar"; pCobrar.ObjectText = "Caja"; pCobrar.HoldDuration = 0.4; pCobrar.MaxActivationDistance = 12; pCobrar.RequiresLineOfSight = false; pCobrar.Enabled = false; pCobrar.Parent = registradora

	-- Mesa de sueltas (cerca de la entrada, a la izquierda)
	local MX, MZ = -11, 7
	parte({ Name = "MesaSueltas", Size = Vector3.new(9, 0.4, 5), Position = o + Vector3.new(MX, 3.3, MZ), Color = Color3.fromRGB(40, 110, 70), Material = Enum.Material.Fabric }, m)
	for _, d in ipairs({ { -4, -2 }, { 4, -2 }, { -4, 2 }, { 4, 2 } }) do
		parte({ Name = "Pata", Size = Vector3.new(0.4, 2.8, 0.4), Position = o + Vector3.new(MX + d[1], 1.9, MZ + d[2]), Color = MADERA }, m)
	end
	local cMesa = parte({ Name = "CartelMesa", Size = Vector3.new(6, 1.2, 0.3), Position = o + Vector3.new(MX, 5.6, MZ - 2.6), Color = Color3.fromRGB(46, 30, 96) }, m)
	cartel(cMesa, "Cartas sueltas")
	local cartasMesa = Instance.new("Folder"); cartasMesa.Name = "CartasMesa"; cartasMesa.Parent = m

	-- Vitrina de gradeadas (pared derecha)
	local VX, VZ = 17.5, 8
	parte({ Name = "VitrinaBase", Size = Vector3.new(3, 3, 10), Position = o + Vector3.new(VX, 2.5, VZ), Color = Color3.fromRGB(46, 30, 96) }, m)
	parte({ Name = "VitrinaVidrio", Size = Vector3.new(3, 4, 10), Position = o + Vector3.new(VX, 6, VZ), Color = Color3.fromRGB(200, 230, 255), Transparency = 0.75, Material = Enum.Material.Glass, CanCollide = false }, m)
	local cVit = parte({ Name = "CartelVitrina", Size = Vector3.new(0.3, 1.2, 6), Position = o + Vector3.new(VX - 1.6, 8.8, VZ), Color = Color3.fromRGB(46, 30, 96) }, m)
	cartel(cVit, "Vitrina ✦", Enum.NormalId.Left)
	local cartasVitrina = Instance.new("Folder"); cartasVitrina.Name = "CartasVitrina"; cartasVitrina.Parent = m

	-- Lugar de entregas (junto a la puerta)
	local zonaEntrega = o + Vector3.new(14, 2, 12)
	local spawnJugador = o + Vector3.new(4, 3, 4)
	local puerta = o + Vector3.new(0, 3, 30)
	local frenteEstante = o + Vector3.new(-10, 3, -10.5)
	local fila = {}
	for i = 1, 5 do fila[i] = o + Vector3.new(10, 3, -2 + (i - 1) * 3.5) end

	m.Parent = workspace

	local t = setmetatable({ mesaPos = o + Vector3.new(MX, 0, MZ), cartasMesa = cartasMesa, vitrinaPos = o + Vector3.new(VX, 0, VZ), cartasVitrina = cartasVitrina, estanteX = EX, estanteZ = EZ, repisas = REPISAS, caja = registradora.Position,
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
	t:pintarExhibicion()

	pEstante.Triggered:Connect(function(quien) if quien == jugador then t:surtir() end end)
	pCobrar.Triggered:Connect(function(quien)
		if quien ~= jugador then return end
		local tk, n = t:iniciarCobro()
		if tk and t.abrirCobro then t.abrirCobro(tk, n) end
	end)

	tiendas[jugador] = t
	return t
end

function Tienda.de(j) return tiendas[j] end

function Tienda:estado()
	local ti = self.perfil.tienda
	return { caja = self.caja, duracion = DURACION_DIA, estante = ti.estante, bodega = ti.bodega, capacidad = CAP_ESTANTE, dia = ti.dia, abierta = self.abierta, restante = math.max(0, math.floor(self.restante)), hoy = self.hoy, fila = #self.fila, cajasEnCamino = self.cajasEnCamino }
end

function Tienda:pintarEstante()
	local n = self.perfil.tienda.estante
	self.tEstante.Text = string.format("Sobres: %d / %d", n, CAP_ESTANTE)
	self.pEstante.ObjectText = string.format("Estante · bodega: %d", self.perfil.tienda.bodega)
	self.sobresVisibles:ClearAllChildren()
	for i = 1, n do
		local r, col = math.floor((i - 1) / 7) + 1, (i - 1) % 7
		local y = self.repisas[math.min(r, 3)]
		local sobre = parte({ Name = "Sobre", Size = Vector3.new(1.2, 1.7, 0.15), CFrame = CFrame.new(self.o + Vector3.new(self.estanteX - 4.8 + col * 1.6, y + 0.85, self.estanteZ + 0.4)) * CFrame.Angles(math.rad(-8), 0, 0),
			Color = Color3.fromRGB(255, 122, 61), Material = Enum.Material.SmoothPlastic, CanCollide = false }, self.sobresVisibles)
		local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.PixelsPerStud = 60; g.Parent = sobre
		local tx = Instance.new("TextLabel"); tx.Size = UDim2.fromScale(1, 1); tx.BackgroundTransparency = 1; tx.TextScaled = true; tx.Font = Enum.Font.FredokaOne
		tx.TextColor3 = Color3.new(1, 1, 1); tx.Text = "CRIATURAS\nOrigen"; tx.Parent = g
	end
end

-- Carta dibujada en una pieza (su arte recortado de la hoja)
local function cartaEnPieza(parteBase, clave, cara)
	local info = Sobres.info(clave)
	local a = Arte.cartas[info.n]
	local g = Instance.new("SurfaceGui"); g.Face = cara or Enum.NormalId.Top; g.PixelsPerStud = 80; g.LightInfluence = 0; g.Parent = parteBase
	local img = Instance.new("ImageLabel"); img.Size = UDim2.fromScale(1, 1); img.BackgroundTransparency = 1
	if a then img.Image = Arte.hojas[a[1]]; img.ImageRectOffset = Vector2.new(a[2], a[3]); img.ImageRectSize = Vector2.new(Arte.ancho, Arte.alto) end
	img.Parent = g
	return g
end

-- Mesa de sueltas y vitrina de gradeadas
function Tienda:pintarExhibicion()
	local p = self.perfil
	p.mesa = p.mesa or {}; p.vitrina = p.vitrina or {}; p.gradeadas = p.gradeadas or {}
	self.cartasMesa:ClearAllChildren()
	for i, m in ipairs(p.mesa) do
		local col, fil = (i - 1) % 4, math.floor((i - 1) / 4)
		local c = parte({ Name = "Suelta", Size = Vector3.new(1.5, 0.05, 2.1), Position = self.mesaPos + Vector3.new(-3 + col * 2, 3.53, -1.2 + fil * 2.5), CanCollide = false, Transparency = 1 }, self.cartasMesa)
		cartaEnPieza(c, m.clave, Enum.NormalId.Top)
		local et = Instance.new("BillboardGui"); et.Size = UDim2.new(0, 60, 0, 22); et.StudsOffset = Vector3.new(0, 0.8, 0); et.MaxDistance = 25; et.Parent = c
		local tl = Instance.new("TextLabel"); tl.Size = UDim2.fromScale(1, 1); tl.BackgroundColor3 = Color3.fromRGB(255, 210, 61); tl.TextScaled = true; tl.Font = Enum.Font.FredokaOne; tl.Text = "$" .. m.precio; tl.Parent = et
	end
	self.cartasVitrina:ClearAllChildren()
	for i, id in ipairs(p.vitrina) do
		local g = Coleccion.gradeadaPorId(p, id)
		if g then
			local c = parte({ Name = "Gradeada", Size = Vector3.new(0.1, 2.4, 1.7), Position = self.vitrinaPos + Vector3.new(-0.2, 5.6, -3.75 + (i - 1) * 1.5), CanCollide = false, Color = Color3.fromRGB(230, 240, 255), Transparency = 0.2 }, self.cartasVitrina)
			cartaEnPieza(c, g.clave, Enum.NormalId.Left)
			local et = Instance.new("BillboardGui"); et.Size = UDim2.new(0, 46, 0, 22); et.StudsOffset = Vector3.new(0, 1.6, 0); et.MaxDistance = 25; et.Parent = c
			local tl = Instance.new("TextLabel"); tl.Size = UDim2.fromScale(1, 1); tl.BackgroundColor3 = Color3.fromRGB(176, 108, 255); tl.TextColor3 = Color3.new(1, 1, 1); tl.TextScaled = true; tl.Font = Enum.Font.FredokaOne; tl.Text = "⭐" .. g.nota; tl.Parent = et
		end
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
		local lleva = math.min(ti.estante, math.random(1, 2))
		-- además de sobres, a veces se antoja una suelta de la mesa o una gradeada de la vitrina
		local compra = self.abierta and Coleccion.elegirCompra(self.perfil, math.random() < 0.25) or nil
		if compra then
			caminar(hum, (compra.tipo == "mesa" and self.mesaPos or self.vitrinaPos) + Vector3.new(compra.tipo == "mesa" and 0 or -4, 3, compra.tipo == "mesa" and -4 or 0), 8)
			task.wait(0.8)
			if not Coleccion.apartar(self.perfil, compra) then compra = nil end
			self:pintarExhibicion()
			if compra then
				local info = Sobres.info(compra.clave)
				globo(npc:FindFirstChild("Head") or npc.PrimaryPart, compra.tipo == "vitrina" and ("¡Me llevo la " .. info.carta.nombre .. " ⭐" .. compra.nota .. "!") or ("¡Quiero la " .. info.carta.nombre .. "!"), 3)
			end
		end
		if (lleva <= 0 or not self.abierta) and not compra then
			self.hoy.sinStock += 1
			self.avisar("😞 Un cliente se fue: no había sobres en el estante")
			return irse(frase("vacio"))
		end
		ti.estante -= lleva; self:pintarEstante()
		if not compra then globo(npc:FindFirstChild("Head") or npc.PrimaryPart, frase("compra"), 2.5) end
		local c = { npc = npc, hum = hum, cobrado = false, items = lleva, compra = compra }
		table.insert(self.fila, c)
		self:acomodarFila()
		self:emitir()
		local t0 = os.clock()
		while not c.cobrado and npc.Parent do
			if c.enCobro then t0 = os.clock() end -- mientras le cobras, no se desespera
			if os.clock() - t0 >= PACIENCIA then break end
			task.wait(0.25)
		end
		if not c.cobrado then
			local i = table.find(self.fila, c); if i then table.remove(self.fila, i) end
			ti.estante = math.min(CAP_ESTANTE, ti.estante + c.items); self:pintarEstante() -- devuelve los sobres
			if c.compra then Coleccion.devolver(self.perfil, c.compra); self:pintarExhibicion() end
			self.hoy.enojados += 1
			self.avisar("😠 Un cliente se cansó de esperar en la caja")
			self:acomodarFila(); self:emitir()
			return irse(frase("enojo"))
		end
		irse(frase("gracias"))
	end)
end

local PRECIO = 5 -- precio de mercado del Sobre Origen (web: PACKS.origen.market)
local BILLETES = { 10, 20, 50, 100, 200, 500 }

-- Abre el cobro del primer cliente de la fila: qué lleva, cuánto es y cómo paga
function Tienda:iniciarCobro()
	local c = self.fila[1]
	if not c then return nil end
	if not c.ticket then
		local lineas = {}
		for _ = 1, c.items do table.insert(lineas, { nombre = "Sobre Origen", precio = PRECIO }) end
		if c.compra then
			local info = Sobres.info(c.compra.clave)
			table.insert(lineas, { nombre = info.carta.nombre .. (c.compra.nota and (" ⭐" .. c.compra.nota) or ""), precio = c.compra.precio, clave = c.compra.clave })
		end
		local total = 0
		for _, l in ipairs(lineas) do total += l.precio end
		local metodo = math.random() < 0.5 and "tarjeta" or "efectivo"
		local pago = nil
		if metodo == "efectivo" then
			local opciones = {}
			for _, b in ipairs(BILLETES) do if b > total then table.insert(opciones, b) end end
			pago = #opciones > 0 and opciones[math.random(1, math.min(2, #opciones))] or (total - total % 100 + 100)
		end
		c.ticket = { id = tostring(math.random(100000, 999999)), lineas = lineas, total = total, metodo = metodo, pago = pago }
	end
	c.enCobro = true
	return c.ticket, #self.fila
end

function Tienda:cancelarCobro()
	local c = self.fila[1]
	if c then c.enCobro = false end
end

-- Termina el cobro si el monto (tarjeta) o el cambio (efectivo) son correctos
function Tienda:terminarCobro(id, valor)
	local c = self.fila[1]
	if not c or not c.ticket or c.ticket.id ~= id then return false, "Ese cliente ya no está en la fila" end
	local tk = c.ticket
	if typeof(valor) ~= "number" then return false, "Monto inválido" end
	if tk.metodo == "tarjeta" and valor ~= tk.total then
		return false, string.format("La terminal dice $%d, pero son $%d", valor, tk.total)
	elseif tk.metodo == "efectivo" and valor ~= tk.pago - tk.total then
		return false, string.format("Diste $%d de cambio; revisa la cuenta", valor)
	end
	table.remove(self.fila, 1)
	c.cobrado = true
	self.perfil.dinero += tk.total
	self.hoy.ventas += c.items; self.hoy.ingresos += tk.total
	if c.compra then self.hoy.cartas = (self.hoy.cartas or 0) + 1 end
	self.avisar(string.format("💰 +$%d · %d artículo%s (%s)", tk.total, #tk.lineas, #tk.lineas > 1 and "s" or "", tk.metodo))
	self:acomodarFila()
	self:emitir()
	return true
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
			self:emitir()
			if self.restante == 30 then self.avisar("⏰ ¡Quedan 30 segundos del día!") end
			if self.restante <= 0 then self:cerrar() end
		end
	end)
end

function Tienda:cerrar()
	if not self.abierta then return end
	self.abierta = false
	local resumen = { cartas = self.hoy.cartas or 0, dia = self.perfil.tienda.dia, ventas = self.hoy.ventas, ingresos = self.hoy.ingresos, sinStock = self.hoy.sinStock, enojados = self.hoy.enojados }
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
