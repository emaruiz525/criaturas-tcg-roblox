--!nocheck
-- Entrega 8 · Pagos con Robux y gemas.
--   · Gemas 💠 y paquete de inicio: productos de desarrollador. La compra se confirma a Roblox SOLO si la
--     partida se guardó; cada recibo se anota para no entregarlo dos veces (Roblox puede repetir el aviso).
--   · Pases (VIP, Experiencia x2, Gradeador Pro): se revisan al entrar y al comprarlos.
--   · Tienda de gemas: sobres Premium, dinero, gradeo ya.
--   · Sobres con gemas = objetos al azar pagados: se muestran sus probabilidades y, en los países donde la ley
--     no los permite (PolicyService), no se venden.
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Productos = require(Compartido:WaitForChild("Productos"))
local Sobres = require(Compartido:WaitForChild("Sobres"))
local Seguro = require(script.Parent:WaitForChild("Seguro"))

local Pagos = {}
local MAX_RECIBOS = 60

function Pagos.iniciar(deps)
	local Perfiles, Tienda, Progreso, Coleccion, resumen, remotos = deps.Perfiles, deps.Tienda, deps.Progreso, deps.Coleccion, deps.resumen, deps.remotos
	local sinAleatorios = {} -- [Player] = true si en su país no se permiten objetos al azar pagados

	local function r2(x) return math.floor(x * 100 + 0.5) / 100 end
	local function avisar(j, msg) local t = Tienda.de(j); if t and t.avisar then t.avisar(msg) end end
	local function emitir(j) local t = Tienda.de(j); if t and t.emitir then t:emitir() end end

	local function asegurar(p)
		p.gemas = p.gemas or 0
		p.pases = p.pases or {}
		p.recibos = p.recibos or {}
		p.sobresRegalo = p.sobresRegalo or {}
	end
	Pagos.asegurar = asegurar

	-- ===== Etiqueta 👑 VIP arriba de la cabeza =====
	local function etiquetaVIP(j)
		local p = Perfiles.cargados[j]
		local char = j.Character
		local cab = char and char:FindFirstChild("Head")
		if not cab or not (p and p.pases and p.pases.vip) or cab:FindFirstChild("EtiquetaVIP") then return end
		local b = Instance.new("BillboardGui"); b.Name = "EtiquetaVIP"; b.Size = UDim2.new(0, 90, 0, 26); b.StudsOffset = Vector3.new(0, 3.4, 0); b.MaxDistance = 60; b.Parent = cab
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = Color3.fromRGB(255, 196, 40); t.TextColor3 = Color3.fromRGB(27, 21, 56)
		t.Font = Enum.Font.FredokaOne; t.TextScaled = true; t.Text = "👑 VIP"; t.Parent = b
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = t
	end

	-- ===== Pases =====
	local function revisarPases(j)
		local p = Perfiles.cargados[j]
		if not p then return end
		asegurar(p)
		for _, pase in ipairs(Productos.PASES) do
			if pase.passId ~= 0 and not p.pases[pase.id] then
				local ok, tiene = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, j.UserId, pase.passId)
				if ok and tiene then p.pases[pase.id] = true end
			end
		end
		etiquetaVIP(j)
	end
	-- El regalo diario del VIP (un sobre Premium por día real)
	local function regaloVIP(j)
		local p = Perfiles.cargados[j]
		if not (p and p.pases and p.pases.vip) then return end
		local hoy = os.date("!%Y%m%d")
		if p.vipDia == hoy then return end
		p.vipDia = hoy
		if sinAleatorios[j] then -- donde no se permiten objetos al azar pagados, el regalo es dinero fijo
			p.dinero = r2(p.dinero + 300)
			avisar(j, "👑 Regalo VIP del día: +$300")
		else
			p.sobresRegalo.premium = (p.sobresRegalo.premium or 0) + 1
			avisar(j, "👑 Regalo VIP del día: 1 sobre Premium en 📦 Sobres")
		end
		emitir(j)
	end
	function Pagos.alEntrar(j)
		task.spawn(function()
			-- primero la ley del país (si falla la consulta, por seguridad se trata como restringido)
			local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, j)
			sinAleatorios[j] = (not ok) or (info and info.ArePaidRandomItemsRestricted == true) or false
			-- IsPaidItemTradingAllowed = false: no se pueden intercambiar ni vender entre jugadores cartas que pudieron salir de sobres pagados
			j:SetAttribute("SinIntercambioPagado", (not ok) or (info and info.IsPaidItemTradingAllowed == false) or nil)
			revisarPases(j)
			regaloVIP(j)
		end)
		j.CharacterAdded:Connect(function() task.wait(1); etiquetaVIP(j) end)
	end
	Players.PlayerRemoving:Connect(function(j) sinAleatorios[j] = nil end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(j, passId, comprado)
		if not comprado then return end
		local p = Perfiles.cargados[j]
		if not p then return end
		asegurar(p)
		for _, pase in ipairs(Productos.PASES) do
			if pase.passId == passId then
				p.pases[pase.id] = true
				avisar(j, "🎉 ¡Gracias! Ya tienes " .. pase.nombre .. ": " .. pase.desc)
				etiquetaVIP(j)
				if pase.id == "vip" then regaloVIP(j) end
				emitir(j)
			end
		end
	end)

	-- ===== Productos (gemas y paquete de inicio) =====
	MarketplaceService.ProcessReceipt = function(info)
		local j = Players:GetPlayerByUserId(info.PlayerId)
		local p = j and Perfiles.cargados[j]
		if not p then return Enum.ProductPurchaseDecision.NotProcessedYet end
		asegurar(p)
		if p.recibos[info.PurchaseId] then return Enum.ProductPurchaseDecision.PurchaseGranted end
		local prod = Productos.porProducto[info.ProductId]
		if not prod then
			warn("[Pagos] producto desconocido " .. tostring(info.ProductId))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		-- se entrega y se guarda; si el guardado falla, se deshace y Roblox lo vuelve a intentar después
		local antes = { gemas = p.gemas, dinero = p.dinero, premium = p.sobresRegalo.premium, inicio = p.inicioComprado }
		local msg
		if prod.id == "inicio" then
			p.dinero = r2(p.dinero + prod.dinero)
			p.sobresRegalo.premium = (p.sobresRegalo.premium or 0) + prod.premium
			p.gemas += prod.gemas
			p.inicioComprado = true
			msg = string.format("🎁 ¡Paquete de inicio! +$%s, +%d sobres Premium y +%d 💠", Coleccion.fmt(prod.dinero), prod.premium, prod.gemas)
		else
			p.gemas += prod.gemas
			msg = string.format("💠 ¡Gracias! +%d gemas", prod.gemas)
		end
		p.recibos[info.PurchaseId] = os.time()
		-- solo se guardan los últimos recibos
		local n = 0
		for _ in pairs(p.recibos) do n += 1 end
		if n > MAX_RECIBOS then
			local viejo, tv = nil, math.huge
			for k, t in pairs(p.recibos) do if t < tv then viejo, tv = k, t end end
			if viejo then p.recibos[viejo] = nil end
		end
		if not Perfiles.guardar(j, false) then
			p.gemas, p.dinero, p.sobresRegalo.premium, p.inicioComprado = antes.gemas, antes.dinero, antes.premium, antes.inicio
			p.recibos[info.PurchaseId] = nil
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		avisar(j, msg)
		emitir(j)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	-- ===== Lo que ve la ventana 💠 Tienda =====
	local function vista(j)
		local p = Perfiles.cargados[j]
		asegurar(p)
		local v = { gemas = p.gemas, pases = {}, productos = {}, tienda = {}, inicio = nil, sinAleatorios = sinAleatorios[j] == true }
		for _, g in ipairs(Productos.GEMAS) do if g.productId ~= 0 then table.insert(v.productos, { id = g.id, nombre = g.nombre, gemas = g.gemas, robux = g.robux, productId = g.productId, etiqueta = g.etiqueta }) end end
		local I = Productos.INICIO
		if I.productId ~= 0 and not p.inicioComprado and not v.sinAleatorios then v.inicio = { nombre = I.nombre, robux = I.robux, productId = I.productId, desc = I.desc } end
		for _, pase in ipairs(Productos.PASES) do
			if pase.passId ~= 0 then table.insert(v.pases, { id = pase.id, nombre = pase.nombre, robux = pase.robux, passId = pase.passId, desc = pase.desc, tiene = p.pases[pase.id] == true }) end
		end
		for _, x in ipairs(Productos.TIENDA_GEMAS) do
			if not ((x.aleatorio or x.restringido) and v.sinAleatorios) then
				table.insert(v.tienda, { id = x.id, nombre = x.nombre, gemas = x.gemas, desc = x.desc, aleatorio = x.aleatorio, restringido = x.restringido, sobre = x.sobre })
			end
		end
		return v
	end

	-- comprar algo con gemas
	local function gastar(j, id)
		local p = Perfiles.cargados[j]
		asegurar(p)
		local x = Productos.porGemas[id]
		if not x then return false, "Ese artículo no existe" end
		if (x.aleatorio or x.restringido) and sinAleatorios[j] then return false, "Este artículo no está disponible en tu país" end
		if p.gemas < x.gemas then return false, string.format("Te faltan %d 💠", x.gemas - p.gemas) end
		if x.gradeoYa then
			local prox
			for _, g in ipairs(p.gradeando or {}) do if not prox or g.listoDia < prox then prox = g.listoDia end end
			if not prox then return false, "No tienes nada en gradeo" end
			for _, g in ipairs(p.gradeando) do if g.listoDia == prox then g.listoDia = p.tienda.dia end end
			p.gemas -= x.gemas
			Coleccion.revisar(p)
			local t = Tienda.de(j)
			if t and t.pintarPaquete then t:pintarPaquete() end
			emitir(j)
			return true, "🏅 ¡Tu sobre de gradeo ya regresó! Está en la plataforma de entregas"
		end
		p.gemas -= x.gemas
		if x.sobre then
			p.sobresRegalo[x.sobre] = (p.sobresRegalo[x.sobre] or 0) + (x.cantidad or 1)
			emitir(j)
			return true, string.format("📦 +%d sobre%s %s en 📦 Sobres", x.cantidad or 1, (x.cantidad or 1) == 1 and "" or "s", Sobres.datos.sobres[x.sobre].corto)
		end
		if x.dinero then
			p.dinero = r2(p.dinero + x.dinero)
			emitir(j)
			return true, string.format("💵 +$%s", Coleccion.fmt(x.dinero))
		end
		return true
	end

	local fPagos = Instance.new("RemoteFunction"); fPagos.Name = "Pagos"; fPagos.Parent = remotos
	Seguro.invocar(fPagos, function(j, accion, a)
		local p = Perfiles.cargados[j]
		if not p then return { ok = false, error = "Tu partida aún no carga" } end
		local res = { ok = true }
		if accion == "gemas" then
			local ok, msg = gastar(j, tostring(a))
			res.ok = ok; if ok then res.msg = msg else res.error = msg end
		elseif accion ~= "ver" then
			return { ok = false, error = "Acción inválida" }
		end
		res.vista = vista(j)
		res.perfil = resumen(p, j)
		return res
	end, 4)
	return Pagos
end

return Pagos
