--!nocheck
-- Entrega 8 · Ventana 💠 Gemas (comprar con Robux, pases y gastar gemas) y ventana 📊 Probabilidades de cada sobre.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sobres = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Sobres"))

local Gemas = {}

local function pct(p)
	local v = p * 100
	if v >= 10 then return string.format("%.1f %%", v) end
	if v >= 1 then return string.format("%.2f %%", v) end
	return string.format("%.3f %%", v)
end
local function unoDe(p)
	if p <= 0 then return "" end
	local n = 1 / p
	if n < 20 then return string.format("1 de cada %d", math.max(1, math.floor(n + 0.5))) end
	if n < 200 then return string.format("1 de cada %d", math.floor(n / 5 + 0.5) * 5) end
	return string.format("1 de cada %d", math.floor(n / 50 + 0.5) * 50)
end
Gemas._pct, Gemas._unoDe = pct, unoDe

function Gemas.iniciar(gui, Remotos, ui, pintarPerfil)
	local E = require(script.Parent:WaitForChild("Estilo"))
	local C = E.C
	local jugador = Players.LocalPlayer
	local api = {}
	local GEMA = Color3.fromRGB(64, 200, 230)

	-- ===== 📊 Probabilidades =====
	local vProb = E.ventana(gui, "Probabilidades", "sobres", 440, 520, E.C.azul)
	local listaP = Instance.new("ScrollingFrame"); listaP.Size = UDim2.new(1, -28, 1, -54); listaP.Position = UDim2.new(0, 14, 0, 40); listaP.BackgroundTransparency = 1; listaP.BorderSizePixel = 0
	listaP.ScrollBarThickness = 6; listaP.AutomaticCanvasSize = Enum.AutomaticSize.Y; listaP.CanvasSize = UDim2.new(); listaP.ZIndex = 22; listaP.Parent = vProb.cuerpo
	do local l = Instance.new("UIListLayout"); l.Padding = UDim.new(0, 6); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Parent = listaP end
	function api.probabilidades(sobreId)
		for _, h in ipairs(listaP:GetChildren()) do if h:IsA("GuiObject") then h:Destroy() end end
		local t = Sobres.tablaProbabilidades(sobreId)
		if not t then return end
		vProb.titulo.Text = "📊 " .. t.nombre
		local k = 0
		local function linea(txt, alto, color, estilo)
			k += 1
			local l = E.texto(listaP, { Size = UDim2.new(1, -8, 0, alto or 22), Text = txt, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color or C.tinta, ZIndex = 23 }, estilo or "cuerpo")
			l.LayoutOrder = k
		end
		for _, g in ipairs(t.grupos) do
			linea(g.titulo, 26, C.marca, "titulo")
			for _, f in ipairs(g.filas) do
				k += 1
				local r = E.fila(listaP, 34, 22); r.LayoutOrder = k
				E.texto(r, { Size = UDim2.new(0.46, 0, 1, 0), Position = UDim2.new(0, 12, 0, 0), Text = f.nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
				E.texto(r, { Size = UDim2.new(0.22, 0, 1, 0), Position = UDim2.new(0.46, 0, 0, 0), Text = pct(f.prob), ZIndex = 23 }, "titulo")
				E.texto(r, { Size = UDim2.new(0.3, -8, 1, 0), Position = UDim2.new(0.68, 0, 0, 0), Text = unoDe(f.prob), TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 23 }, "cuerpo")
			end
		end
		linea(string.format("✨ Brillante: %s de las cartas que pueden salir brillantes (Mítica Arte: %s).", pct(t.brillante), pct(t.brillanteMitica or t.brillante)), 40, C.tinta2)
		linea(string.format("🌟 God Pack: %s (%s): todas las cartas son especiales.", pct(t.god), unoDe(t.god)), 40, C.tinta2)
		linea("Las probabilidades están redondeadas; la suma de lo que se muestra puede no dar exactamente 100 %.", 40, C.tinta2)
		vProb.abrir()
	end

	-- ===== 💠 Gemas =====
	local vG = E.ventana(gui, "Gemas", "gemas", 640, 560, GEMA)
	local lSaldo = E.texto(vG.cuerpo, { Size = UDim2.new(1, -28, 0, 30), Position = UDim2.new(0, 14, 0, 38), Text = "💠 …", TextColor3 = Color3.fromRGB(20, 120, 160), ZIndex = 23 }, "titulo")
	local lista = Instance.new("ScrollingFrame"); lista.Size = UDim2.new(1, -28, 1, -90); lista.Position = UDim2.new(0, 14, 0, 74); lista.BackgroundTransparency = 1; lista.BorderSizePixel = 0
	lista.ScrollBarThickness = 6; lista.AutomaticCanvasSize = Enum.AutomaticSize.Y; lista.CanvasSize = UDim2.new(); lista.ZIndex = 22; lista.Parent = vG.cuerpo
	do local l = Instance.new("UIListLayout"); l.Padding = UDim.new(0, 8); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Parent = lista end

	local ocupado = false
	local function pedir(accion, a)
		if ocupado then return nil end
		ocupado = true
		local bien, r = pcall(function() return Remotos:WaitForChild("Pagos"):InvokeServer(accion, a) end)
		ocupado = false
		if not bien then ui.aviso("⚠️ Algo falló, intenta otra vez", "error"); warn("[Pagos] " .. tostring(r)); return nil end
		if r and r.perfil then pintarPerfil(r.perfil) end
		if r and r.ok == false and r.error then ui.aviso("⚠️ " .. r.error, "error") end
		if r and r.msg then ui.aviso(r.msg, "bien") end
		return r
	end

	local pintar
	local function titulo(txt, k)
		local l = E.texto(lista, { Size = UDim2.new(1, -8, 0, 28), Text = txt, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.marca, ZIndex = 23 }, "titulo")
		l.LayoutOrder = k
	end
	local function renglon(k, nombre, desc, textoBoton, color, fn, color2)
		local f = E.fila(lista, 70, 22, color2); f.LayoutOrder = k
		E.texto(f, { Size = UDim2.new(1, -240, 0, 26), Position = UDim2.new(0, 14, 0, 8), Text = nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
		E.texto(f, { Size = UDim2.new(1, -240, 0, 30), Position = UDim2.new(0, 14, 0, 34), Text = desc or "", TextWrapped = true, TextScaled = false, TextSize = 13, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 23 }, "cuerpo")
		local b = E.boton(f, textoBoton, color, UDim2.new(0, 150, 0, 50), UDim2.new(1, -160, 0.5, -26), 23)
		if fn then b.Activated:Connect(fn) end
		return f
	end

	pintar = function(v)
		for _, h in ipairs(lista:GetChildren()) do if h:IsA("GuiObject") then h:Destroy() end end
		lSaldo.Text = string.format("Tienes 💠 %d gemas", v.gemas or 0)
		local k = 0
		if v.inicio then
			k += 1; titulo("🎁 Oferta de bienvenida", k)
			k += 1; renglon(k, v.inicio.nombre, v.inicio.desc, "R$ " .. v.inicio.robux, C.verde, function()
				MarketplaceService:PromptProductPurchase(jugador, v.inicio.productId)
			end, Color3.fromRGB(255, 244, 214))
		end
		k += 1; titulo("💠 Comprar gemas", k)
		if #v.productos == 0 then
			k += 1
			local f = E.fila(lista, 44, 22); f.LayoutOrder = k
			E.texto(f, { Size = UDim2.new(1, -20, 1, 0), Position = UDim2.new(0, 10, 0, 0), Text = "Las compras con Robux se activan muy pronto 🚧", TextColor3 = C.tinta2, ZIndex = 23 }, "cuerpo")
		end
		for _, g in ipairs(v.productos) do
			k += 1; renglon(k, "💠 " .. g.nombre, g.etiqueta or "", "R$ " .. g.robux, GEMA, function()
				MarketplaceService:PromptProductPurchase(jugador, g.productId)
			end)
		end
		if #v.pases > 0 then
			k += 1; titulo("🎫 Pases (son para siempre)", k)
			for _, p in ipairs(v.pases) do
				k += 1
				if p.tiene then renglon(k, p.nombre, p.desc, "✅ Ya es tuyo", C.gris, nil, C.filaVerde)
				else renglon(k, p.nombre, p.desc, "R$ " .. p.robux, C.morado, function() MarketplaceService:PromptGamePassPurchase(jugador, p.passId) end) end
			end
		end
		k += 1; titulo("🛒 Gastar gemas", k)
		for _, x in ipairs(v.tienda) do
			k += 1
			local f = renglon(k, x.nombre, x.desc, "💠 " .. x.gemas, (v.gemas or 0) >= x.gemas and C.azul or C.gris, function()
				local r = pedir("gemas", x.id)
				if r and r.vista then pintar(r.vista) end
			end)
			if x.aleatorio and x.sobre then
				local bp = E.boton(f, "📊", C.naranja, UDim2.new(0, 44, 0, 44), UDim2.new(1, -212, 0.5, -23), 23)
				bp.Activated:Connect(function() api.probabilidades(x.sobre) end)
			end
		end
		if v.sinAleatorios then
			k += 1
			local l = E.texto(lista, { Size = UDim2.new(1, -8, 0, 40), Text = "En tu país no se pueden comprar sobres ni dinero con gemas. Puedes seguir abriendo sobres con el dinero que gana tu tienda.", TextWrapped = true, TextColor3 = C.tinta2, ZIndex = 23 }, "cuerpo")
			l.LayoutOrder = k
		end
	end

	function api.abrir()
		if vG.visible() then vG.cerrar(); return end
		lSaldo.Text = "💠 …"
		vG.abrir()
		local r = pedir("ver")
		if r and r.vista then pintar(r.vista) end
	end
	local function refrescar()
		task.wait(1.5)
		if vG.visible() then local r = pedir("ver"); if r and r.vista then pintar(r.vista) end end
	end
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(_, _, comprado) if comprado then task.spawn(refrescar) end end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(_, _, comprado) if comprado then task.spawn(refrescar) end end)
	return api
end

return Gemas
