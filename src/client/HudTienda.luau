--!nocheck
-- Tienda (pedidos y precios), estado del día, tutorial y resumen al cerrar. Usa la guía de diseño (Estilo).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local ArteSobres = require(Compartido:WaitForChild("ArteSobres"))
local Sobres = require(Compartido:WaitForChild("Sobres"))
local Arte = require(Compartido:WaitForChild("Datos"):WaitForChild("ArteCartas"))

local HudTienda = {}
local function fmt(v) v = math.floor(v * 100 + 0.5) / 100; if math.abs(v - math.floor(v)) < 0.001 then return tostring(math.floor(v)) end return string.format("%.2f", v) end
local DIAS = { "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo" }
local function diaSemana(d) return DIAS[((d or 1) - 1) % 7 + 1] end

function HudTienda.iniciar(gui, Remotos, pintarPerfil, ui, perfil)
	local E = require(script.Parent:WaitForChild("Estilo"))
	local C = E.C
	require(script.Parent:WaitForChild("Cobro")).iniciar(gui, Remotos)
	local estadoActual = nil
	local function aviso(msg) ui.aviso(msg, string.find(msg, "^⚠️") and "error" or nil) end
	Remotos.Aviso.OnClientEvent:Connect(aviso)

	local api = {}
	-- ===== Ventana TIENDA: pestañas Pedido, Precios y Personal =====
	local vT = E.ventana(gui, "Tienda", "tienda", 580, 460, C.verde)
	local pestana = "pedido"
	-- 4 pestañas: Pedido y Precios aquí; Personal y Torneo abren su ventana
	local bPed = E.boton(vT.cuerpo, "📦 Pedido", C.azul, UDim2.new(0, 128, 0, 46), UDim2.new(0, 14, 0, 40), 23)
	local bPre = E.boton(vT.cuerpo, "🏷️ Precios", C.gris, UDim2.new(0, 128, 0, 46), UDim2.new(0, 150, 0, 40), 23)
	local bPer = E.boton(vT.cuerpo, "👥 Personal", C.gris, UDim2.new(0, 128, 0, 46), UDim2.new(0, 286, 0, 40), 23)
	local bTor = E.boton(vT.cuerpo, "🏆 Torneo", C.gris, UDim2.new(0, 128, 0, 46), UDim2.new(0, 422, 0, 40), 23)
	bPer.Activated:Connect(function() vT.cerrar(); if api.abrirPersonal then api.abrirPersonal() end end)
	bTor.Activated:Connect(function() vT.cerrar(); if api.abrirTorneo then api.abrirTorneo() end end)
	local lInv = E.texto(vT.cuerpo, { Size = UDim2.new(1, -36, 0, 18), Position = UDim2.new(0, 18, 0, 94), Text = "", TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
	local filas = Instance.new("ScrollingFrame"); filas.Size = UDim2.new(1, -28, 1, -128); filas.Position = UDim2.new(0, 14, 0, 118); filas.BackgroundTransparency = 1; filas.BorderSizePixel = 0
	filas.ScrollBarThickness = 6; filas.AutomaticCanvasSize = Enum.AutomaticSize.Y; filas.CanvasSize = UDim2.new(); filas.ZIndex = 22; filas.Parent = vT.cuerpo
	local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 8); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Parent = filas
	local function color(h) h = string.gsub(h or "#ff7a3d", "#", ""); return Color3.fromRGB(tonumber(string.sub(h, 1, 2), 16), tonumber(string.sub(h, 3, 4), 16), tonumber(string.sub(h, 5, 6), 16)) end
	local function demanda(precio, mercado)
		local r = precio / mercado
		if r <= 1 then return "✅ todos compran", C.verdeSombra end
		if r <= 1.25 then return "🙂 3 de cada 4 compran", Color3.fromRGB(190, 140, 0) end
		if r <= 1.5 then return "😬 1 de cada 3 compra", C.naranjaSombra end
		return "❌ casi nadie compra", C.rojoSombra
	end
	local ocupado = false
	local cantidades = {}
	local exclusivo = nil
	local mercancia = nil -- botanas, refrescos, micas… (7.12): viene en la acción «ver»
	local ultimaFirma = ""
	local pintarPedidos
	pintarPedidos = function(t, forzar)
		if not vT.visible() or not t or not t.tipos then return end
		E.pintarBoton(bPed, pestana == "pedido" and C.azul or C.gris); E.pintarBoton(bPre, pestana == "precios" and C.azul or C.gris)
		if pestana == "pedido" then
			local partes = {}
			for _, e in ipairs(t.estantes or {}) do table.insert(partes, e.nombre and e.n > 0 and (e.nombre .. " " .. e.n) or "vacío") end
			local cj = string.format("📦 %d afuera", t.cajasPiso or 0)
			if (t.enCamino or 0) > 0 then cj ..= string.format(" · %d en camino", t.enCamino) end
			if t.mano then cj ..= string.format(" · cargas %s %d", t.mano.nombre, t.mano.n) end
			lInv.Text = "Estantes: " .. table.concat(partes, " · ") .. "   " .. cj
		else
			lInv.Text = "Si cobras más que el mercado, algunos clientes se van sin comprar"
		end
		local firma = pestana .. (t.espacio or 0) .. "|" .. math.floor(t.dinero or 0) .. tostring(exclusivo and exclusivo.comprado)
		for _, m in ipairs(mercancia or {}) do firma ..= m.id .. ((t.merc or {})[m.id] or m.tiene) end
		for _, ti in ipairs(t.tipos) do firma ..= ti.id .. ti.precio .. "/" .. ti.mercado .. "/" .. (ti.costoCaja or 0) .. tostring(ti.ok) .. (cantidades[ti.id] or 1) .. ";" end
		if not forzar and firma == ultimaFirma and #filas:GetChildren() > 1 then return end
		ultimaFirma = firma
		for _, h in ipairs(filas:GetChildren()) do if h:IsA("GuiObject") then h:Destroy() end end
		local orden = 0
		-- Exclusivo del día (web): una oferta distinta cada día
		if pestana == "pedido" and exclusivo then
			orden += 1
			local f = E.fila(filas, 74, 22, Color3.fromRGB(255, 244, 214)); f.LayoutOrder = orden; E.borde(f, C.oro, 2)
			E.texto(f, { Size = UDim2.new(1, -170, 0, 24), Position = UDim2.new(0, 14, 0, 10), Text = "⭐ Exclusivo de hoy", TextColor3 = Color3.fromRGB(170, 110, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(f, { Size = UDim2.new(1, -170, 0, 30), Position = UDim2.new(0, 14, 0, 36), Text = exclusivo.tit .. string.format(" · antes $%s", fmt(exclusivo.normal)), TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			if exclusivo.comprado then
				E.texto(f, { Size = UDim2.new(0, 140, 0, 26), Position = UDim2.new(1, -148, 0.5, -13), Text = "✓ Comprado", TextColor3 = C.verdeSombra, ZIndex = 23 }, "titulo")
			else
				local b = E.boton(f, "$" .. fmt(exclusivo.costo), C.oro, UDim2.new(0, 130, 0, 50), UDim2.new(1, -140, 0.5, -26), 23)
				b.Activated:Connect(function()
					if ocupado then return end
					ocupado = true
					local _, r = pcall(function() return Remotos.Progreso:InvokeServer("exclusivo") end)
					if type(r) ~= "table" then r = nil end
					ocupado = false
					if r then exclusivo = r.exclusivo; if r.ok == false and r.error then aviso("⚠️ " .. r.error) end; if r.perfil then pintarPerfil(r.perfil) end end
					pintarPedidos(estadoActual, true)
				end)
			end
		end
		for _, ti in ipairs(t.tipos) do
			orden += 1
			local f = E.fila(filas, 74, 22); f.LayoutOrder = orden
			if ArteSobres[ti.id] then
				local im = Instance.new("ImageLabel"); im.Size = UDim2.new(0, 34, 0, 62); im.Position = UDim2.new(0, 10, 0.5, -31); im.BackgroundTransparency = 1; im.Image = ArteSobres[ti.id]; im.ScaleType = Enum.ScaleType.Fit; im.ZIndex = 23; im.Parent = f
			else
				local cinta = Instance.new("Frame"); cinta.Size = UDim2.new(0, 34, 0, 50); cinta.Position = UDim2.new(0, 10, 0.5, -25); cinta.BackgroundColor3 = color(ti.color); cinta.ZIndex = 23; cinta.Parent = f; E.redondo(cinta, 8)
			end
			E.texto(f, { Size = UDim2.new(0, 170, 0, 26), Position = UDim2.new(0, 54, 0, 8), Text = "Sobre " .. ti.nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			if not ti.ok then
				E.texto(f, { Size = UDim2.new(0, 170, 0, 18), Position = UDim2.new(0, 54, 0, 40), Text = "Mercado: $" .. fmt(ti.mercado), TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
				E.texto(f, { Size = UDim2.new(0, 220, 0, 28), Position = UDim2.new(1, -232, 0.5, -14), Text = "🔒 " .. (ti.motivo or "Bloqueado"), TextColor3 = C.tinta2, ZIndex = 23 }, "titulo")
			elseif pestana == "pedido" then
				local maxC = math.max(1, t.espacio or 1)
				local cant = math.clamp(cantidades[ti.id] or 1, 1, maxC)
				E.texto(f, { Size = UDim2.new(0, 170, 0, 18), Position = UDim2.new(0, 54, 0, 40), Text = string.format("Caja de %d · $%s", ti.porCaja or 10, fmt(ti.costoCaja)), TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
				local menos = E.boton(f, "-", C.morado, UDim2.new(0, 42, 0, 46), UDim2.new(0, 226, 0.5, -24), 23)
				E.texto(f, { Size = UDim2.new(0, 40, 0, 30), Position = UDim2.new(0, 270, 0.5, -15), Text = tostring(cant), ZIndex = 23 }, "titulo")
				local mas = E.boton(f, "+", C.morado, UDim2.new(0, 42, 0, 46), UDim2.new(0, 312, 0.5, -24), 23)
				local sinLugar = (t.espacio or 0) <= 0
				local comprar = E.boton(f, sinLugar and "Plataforma llena" or ("Comprar $" .. fmt(ti.costoCaja * cant)), sinLugar and C.gris or C.verde, UDim2.new(0, 160, 0, 50), UDim2.new(1, -170, 0.5, -26), 23)
				menos.Activated:Connect(function() cantidades[ti.id] = math.max(1, cant - 1); pintarPedidos(estadoActual, true) end)
				mas.Activated:Connect(function() cantidades[ti.id] = math.min(maxC, cant + 1); pintarPedidos(estadoActual, true) end)
				comprar.Activated:Connect(function()
					if ocupado or sinLugar then return end
					ocupado = true
					local _, r = pcall(function() return Remotos.PedirCaja:InvokeServer(ti.id, cant) end)
					if type(r) ~= "table" then r = nil end
					ocupado = false
					if r and not r.ok and r.error then aviso("⚠️ " .. r.error) else cantidades[ti.id] = 1 end
				end)
			else
				local dtx, dcol = demanda(ti.precio, ti.mercado)
				E.texto(f, { Size = UDim2.new(0, 170, 0, 18), Position = UDim2.new(0, 54, 0, 36), Text = "Mercado: $" .. fmt(ti.mercado), TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
				E.texto(f, { Size = UDim2.new(0, 190, 0, 16), Position = UDim2.new(0, 54, 0, 54), Text = dtx, TextColor3 = dcol, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
				local menos = E.boton(f, "-", C.morado, UDim2.new(0, 46, 0, 48), UDim2.new(1, -220, 0.5, -25), 23)
				E.texto(f, { Size = UDim2.new(0, 90, 0, 30), Position = UDim2.new(1, -170, 0.5, -15), Text = "$" .. fmt(ti.precio), TextColor3 = C.verdeSombra, ZIndex = 23 }, "titulo")
				local mas = E.boton(f, "+", C.morado, UDim2.new(0, 46, 0, 48), UDim2.new(1, -74, 0.5, -25), 23)
				local function precio(d) if ocupado then return end ocupado = true; pcall(function() Remotos.Precio:InvokeServer(ti.id, d) end); ocupado = false end
				menos.Activated:Connect(function() precio(-0.5) end)
				mas.Activated:Connect(function() precio(0.5) end)
			end
		end
	end
	-- Mercancía para la caja (7.12): se agrega al final de Pedido
	local pintarSoloSobres = pintarPedidos
	pintarPedidos = function(t, forzar)
		local antes = #filas:GetChildren()
		pintarSoloSobres(t, forzar)
		if pestana ~= "pedido" or not mercancia or not vT.visible() or not t then return end
		if filas:FindFirstChild("TituloMercancia") then return end -- ya está (no se repintó)
		local nivel = t.nivel or 1
		local tituloM = E.texto(filas, { Name = "TituloMercancia", Size = UDim2.new(1, 0, 0, 26), Text = "🍿 Mercancía para la caja · los clientes la agregan al pagar", TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1000, ZIndex = 23 }, "titulo")
		for k, m in ipairs(mercancia) do
			local tiene = (t.merc or {})[m.id] or m.tiene or 0
			local f = E.fila(filas, 74, 22); f.LayoutOrder = 1000 + k
			E.texto(f, { Size = UDim2.new(0, 44, 0, 44), Position = UDim2.new(0, 8, 0.5, -22), Text = m.emoji, ZIndex = 23 }, "titulo")
			E.texto(f, { Size = UDim2.new(1, -240, 0, 24), Position = UDim2.new(0, 58, 0, 8), Text = string.format("%s · tienes %d", m.nombre, tiene), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(f, { Size = UDim2.new(1, -240, 0, 34), Position = UDim2.new(0, 58, 0, 34), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.tinta2, ZIndex = 23,
				Text = string.format("Te cuesta $%s, la vendes en $%s%s", fmt(m.costo), fmt(m.precio), m.desc and (" · " .. m.desc) or "") }, "cuerpo")
			if nivel < m.nivel then
				E.texto(f, { Size = UDim2.new(0, 160, 0, 26), Position = UDim2.new(1, -170, 0.5, -13), Text = "🔒 Nivel " .. m.nivel, TextColor3 = C.tinta2, ZIndex = 23 }, "titulo")
				continue
			end
			local b = E.boton(f, string.format("%d por $%s", m.lote, fmt(m.costo * m.lote)), C.verde, UDim2.new(0, 160, 0, 50), UDim2.new(1, -170, 0.5, -26), 23)
			b.Activated:Connect(function()
				if ocupado then return end
				ocupado = true
				local _, r = pcall(function() return Remotos.Progreso:InvokeServer("mercancia", m.id) end)
				ocupado = false
				if type(r) == "table" then
					if r.ok == false and r.error then aviso("⚠️ " .. r.error) end
					if r.negocio then mercancia = r.negocio.mercancia end
					if r.perfil then pintarPerfil(r.perfil) end
				end
				pintarPedidos(estadoActual, true)
			end)
		end
	end
	bPed.Activated:Connect(function() pestana = "pedido"; pintarPedidos(estadoActual, true) end)
	bPre.Activated:Connect(function() pestana = "precios"; pintarPedidos(estadoActual, true) end)
	vT.alAbrir = function()
		task.spawn(function()
			local r = Remotos.Progreso:InvokeServer("ver")
			if r then exclusivo = r.exclusivo; mercancia = r.negocio and r.negocio.mercancia end
			pintarPedidos(estadoActual, true)
		end)
		pintarPedidos(estadoActual, true)
	end

	-- Tutorial del primer día: una frase arriba que cambia según lo que ya hiciste
	-- 7.16: la X ya no borra el tutorial para siempre (solo esconde esa frase) y después de la primera venta
	-- sigue una segunda parte cortita: sobres de regalo, misiones, álbum y gradeo, y el resumen del día.
	local tutorialListo = perfil and perfil.tutorial
	local primeraVenta = false
	local ocultos = {}
	local function terminarTutorial()
		tutorialListo = true; ui.pista(nil)
		task.spawn(function() Remotos.AbrirTienda:InvokeServer("tutorial") end)
	end
	local PARTE2 = {
		"📦 Abre tus sobres de regalo en 📦 Sobres: las cartas van a tu 📒 Álbum",
		"🎯 Revisa 🎯 Misiones: cada una te paga dinero y experiencia",
		"🏅 Las cartas raras se mandan a Gradeo: con buena calificación valen mucho más",
		"🌙 Al acabar el día verás tu resumen: ganancias, reseñas y tu mejor carta",
	}
	local enParte2 = false
	local function parte2()
		if enParte2 then return end
		enParte2 = true
		task.spawn(function()
			for _, msg in ipairs(PARTE2) do
				if tutorialListo then return end
				local siguiente = false
				ui.pista(msg, function() siguiente = true end)
				local t0 = os.clock()
				while not siguiente and os.clock() - t0 < 9 do task.wait(0.2) end
			end
			terminarTutorial()
		end)
	end
	local function pasoTutorial(t)
		if tutorialListo or enParte2 then return end
		local hayStock = false
		for _, e in ipairs(t.estantes or {}) do if e.n > 0 then hayStock = true end end
		local msg
		if t.hoy and t.hoy.ventas > 0 then
			if not primeraVenta then
				primeraVenta = true
				ui.pista("🎉 ¡Primera venta! Ya sabes atender tu tienda")
				task.delay(4, parte2)
			end
			return
		elseif t.mano and t.mano.n > 0 then msg = "👉 Ve a un estante y mantén presionado para acomodar"
		elseif t.mano then msg = "👉 Tira la caja vacía en el contenedor verde ♻️"
		elseif t.abierta and t.fila > 0 then msg = "👉 Un cliente espera: ve a la caja registradora y cobra (si paga con tarjeta, solo tecleas el total)"
		elseif t.abierta then msg = "👉 Espera a tus clientes… o abre un sobre en 📦 Sobres"
		elseif hayStock then msg = "👉 Toca ABRIR TIENDA arriba para recibir clientes"
		elseif (t.cajasPiso or 0) > 0 then msg = "👉 Sal a la plataforma de ENTREGA y carga la caja"
		elseif (t.enCamino or 0) > 0 then msg = "🚚 Tu caja viene en camino…"
		else msg = "👉 Toca 🏪 Tienda y pide una caja de sobres" end
		if ocultos[msg] then ui.pista(nil); return end
		ui.pista(msg, function() ocultos[msg] = true; ui.pista(nil) end) -- la X esconde esta frase, no todo el tutorial
	end

	local function hora(t)
		local frac = t.abierta and (1 - math.clamp(t.restante / (t.duracion or 240), 0, 1)) or 0
		local min = 9 * 60 + math.floor(frac * 12 * 60 / 10) * 10 -- de 9:00 AM a 9:00 PM, en pasos de 10 min
		local h, m = math.floor(min / 60), min % 60
		local h12 = h % 12; if h12 == 0 then h12 = 12 end
		return string.format("%d:%02d %s", h12, m, h < 12 and "AM" or "PM")
	end

	local function pintar(t)
		if not t then return end
		estadoActual = t
		local d = string.format("%s · DÍA %d", diaSemana(t.dia), t.dia)
		if t.abierta and t.puertasCerradas then
			ui.estado("CERRANDO · " .. d .. " · " .. hora(t), nil, "cerrando")
		elseif t.abierta then
			ui.estado("ABIERTO · " .. d .. " · " .. hora(t), nil, "abierto", function() Remotos.AbrirTienda:InvokeServer("cerrar") end)
		else
			ui.estado("CERRADO · " .. d, nil, "cerrado", function() Remotos.AbrirTienda:InvokeServer() end)
		end
		pintarPedidos(t)
		pasoTutorial(t)
	end
	Remotos.Estado.OnClientEvent:Connect(function(p)
		if p.nivel then perfil = perfil or {}; perfil.nivel = p.nivel end
		if p.tienda then p.tienda.dinero = p.dinero end
		pintarPerfil(p); pintar(p.tienda)
	end)

	-- ===== Resumen al cerrar el día (como My Trading Card Shop) =====
	local vR = E.ventana(gui, "Día completado", "tienda", 680, 430, C.verde)
	local function tarjetaNum(padre, x, titulo, valor, sub, colorValor)
		local f = E.fila(padre, 96, 23); f.Size = UDim2.new(0, 132, 0, 96); f.Position = UDim2.new(0, x, 0, 44)
		E.texto(f, { Size = UDim2.new(1, -20, 0, 18), Position = UDim2.new(0, 10, 0, 10), Text = titulo, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24 }, "titulo")
		E.texto(f, { Size = UDim2.new(1, -20, 0, 34), Position = UDim2.new(0, 10, 0, 30), Text = valor, TextColor3 = colorValor or C.tinta, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24 }, "titulo")
		E.texto(f, { Size = UDim2.new(1, -20, 0, 16), Position = UDim2.new(0, 10, 0, 68), Text = sub, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24 }, "cuerpo")
	end
	Remotos.ResumenDia.OnClientEvent:Connect(function(r)
		for _, h in ipairs(vR.cuerpo:GetChildren()) do if h:IsA("GuiObject") then h:Destroy() end end
		vR.titulo.Text = string.format("%s día %d completado", diaSemana(r.dia), r.dia)
		local cu = vR.cuerpo
		local ganancia = (r.ingresos or 0) - (r.gastos or 0)
		tarjetaNum(cu, 18, "VENDIDO", "$" .. fmt(r.ingresos or 0), (r.mesas or 0) > 0 and string.format("%d sobres · mesas $%s", r.ventas or 0, fmt(r.ingMesas or 0)) or string.format("%d sobres · %d cartas", r.ventas or 0, r.cartas or 0), C.verdeSombra)
		tarjetaNum(cu, 158, "GASTOS", "$" .. fmt(r.gastos or 0), "cajas, sueldo y más")
		tarjetaNum(cu, 298, "GANANCIA", (ganancia < 0 and "-$" or "$") .. fmt(math.abs(ganancia)), "vendido menos gastos", ganancia >= 0 and C.verdeSombra or C.rojoSombra)
		-- clientes: felices contra los que no compraron
		local noCompro = (r.sinStock or 0) + (r.caros or 0) + (r.enojados or 0)
		local total = (r.felices or 0) + noCompro
		local fc = E.fila(cu, 90, 23); fc.Size = UDim2.new(0, 412, 0, 90); fc.Position = UDim2.new(0, 18, 0, 150)
		E.texto(fc, { Size = UDim2.new(0.7, 0, 0, 22), Position = UDim2.new(0, 14, 0, 10), Text = "Clientes que entraron", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24 }, "titulo")
		E.texto(fc, { Size = UDim2.new(0, 60, 0, 22), Position = UDim2.new(1, -74, 0, 10), Text = tostring(total), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 24 }, "titulo")
		local poner = E.barra(fc, UDim2.new(1, -28, 0, 16), UDim2.new(0, 14, 0, 38), C.verde, 24); poner(total > 0 and (r.felices or 0) / total or 0)
		E.texto(fc, { Size = UDim2.new(0.5, -14, 0, 20), Position = UDim2.new(0, 14, 0, 62), Text = string.format("%d felices", r.felices or 0), TextColor3 = C.verdeSombra, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24 }, "titulo")
		E.texto(fc, { Size = UDim2.new(0.5, -14, 0, 20), Position = UDim2.new(0.5, 0, 0, 62), Text = string.format("%d no compraron", noCompro), TextColor3 = C.rojoSombra, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24 }, "titulo")
		-- mejor carta del día y experiencia
		local fm = E.fila(cu, 96, 23); fm.Size = UDim2.new(0, 412, 0, 96); fm.Position = UDim2.new(0, 18, 0, 250)
		if r.mejor then
			local info = Sobres.info(r.mejor.clave); local a = Arte.cartas[info.n]
			if a then
				local img = Instance.new("ImageLabel"); img.Size = UDim2.new(0, 58, 0, 80); img.Position = UDim2.new(0, 10, 0.5, -40); img.BackgroundTransparency = 1; img.ZIndex = 24
				img.Image = Arte.hojas[a[1]]; img.ImageRectOffset = Vector2.new(a[2], a[3]); img.ImageRectSize = Vector2.new(Arte.ancho, Arte.alto); img.Parent = fm
			end
			E.texto(fm, { Size = UDim2.new(1, -190, 0, 18), Position = UDim2.new(0, 80, 0, 18), Text = "Mejor carta del día", TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24 }, "cuerpo")
			E.texto(fm, { Size = UDim2.new(1, -190, 0, 26), Position = UDim2.new(0, 80, 0, 40), Text = string.format("%s · $%s", r.mejor.nombre, fmt(r.mejor.valor)), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24 }, "titulo")
		else
			E.texto(fm, { Size = UDim2.new(1, -190, 0, 24), Position = UDim2.new(0, 14, 0.5, -12), Text = "Hoy no abriste sobres", TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24 }, "titulo")
		end
		E.texto(fm, { Size = UDim2.new(0, 100, 0, 28), Position = UDim2.new(1, -112, 0.5, -14), Text = "+" .. (r.xp or 0) .. " XP", TextColor3 = C.azul, ZIndex = 24 }, "titulo")
		-- reseñas y calificación
		E.texto(cu, { Size = UDim2.new(0, 210, 0, 24), Position = UDim2.new(0, 446, 0, 44), Text = "HOY", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
		for i, rs in ipairs(r.resenas or {}) do
			if i > 4 then break end
			local fr = E.fila(cu, 44, 23, rs.estrellas >= 4 and C.filaVerde or Color3.fromRGB(253, 232, 236)); fr.Size = UDim2.new(0, 216, 0, 44); fr.Position = UDim2.new(0, 446, 0, 24 + i * 50)
			local num = Instance.new("Frame"); num.Size = UDim2.new(0, 32, 0, 32); num.Position = UDim2.new(0, 6, 0.5, -16); num.BackgroundColor3 = rs.estrellas >= 4 and C.verde or C.rojo; num.ZIndex = 24; num.Parent = fr; E.redondo(num, 16)
			E.texto(num, { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.new(0, 4, 0, 4), Text = tostring(rs.n), ZIndex = 25 }, "hud")
			E.texto(fr, { Size = UDim2.new(1, -50, 1, -14), Position = UDim2.new(0, 44, 0, 7), Text = "«" .. rs.txt .. "»", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 24 }, "titulo")
		end
		if r.calificacion then
			E.texto(cu, { Size = UDim2.new(0, 216, 0, 26), Position = UDim2.new(0, 446, 0, 290), Text = string.format("Calificación: %.1f ★", r.calificacion), TextColor3 = Color3.fromRGB(190, 140, 0), ZIndex = 23 }, "titulo")
			E.texto(cu, { Size = UDim2.new(0, 216, 0, 18), Position = UDim2.new(0, 446, 0, 318), Text = (r.nResenas or 0) .. " reseñas", TextColor3 = C.tinta2, ZIndex = 23 }, "cuerpo")
		end
		-- Card Show: cuántos días faltan, y si es hoy, elegir entre abrir la tienda o ir al evento
		local cs = r.cardshow
		if cs then
			local txt, col
			if cs.inscrito and cs.faltan <= 0 then txt = string.format("🎪 ¡Hoy es %s %s (%s)! Elige: ir al evento o abrir tu tienda (no se puede las dos)", cs.articulo, cs.nombre, cs.ciudad); col = C.verdeSombra
			elseif cs.inscrito then txt = string.format("🎪 %s %s (%s) es el día %d: faltan %d día%s", cs.articulo, cs.nombre, cs.ciudad, cs.dia, cs.faltan, cs.faltan == 1 and "" or "s"); col = C.morado
			else txt = string.format("📨 Te invitaron %s %s (%s) el día %d: inscríbete en 🎪 Card Show", cs.articulo, cs.nombre, cs.ciudad, cs.dia); col = C.naranjaSombra end
			E.texto(cu, { Size = UDim2.new(1, -36, 0, 22), Position = UDim2.new(0, 18, 1, -96), Text = txt, TextColor3 = col, TextWrapped = true, ZIndex = 24 }, "titulo")
		end
		if cs and cs.inscrito and cs.faltan <= 0 then
			local bTienda = E.boton(cu, "🏪 Abrir mi tienda", C.naranja, UDim2.new(0, 220, 0, 56), UDim2.new(0.5, -230, 1, -68), 24)
			local bShow = E.boton(cu, "🎪 Ir al Card Show", C.verde, UDim2.new(0, 220, 0, 56), UDim2.new(0.5, 10, 1, -68), 24)
			bTienda.Activated:Connect(function() vR.cerrar(); Remotos.AbrirTienda:InvokeServer("confirmar") end)
			bShow.Activated:Connect(function() vR.cerrar(); if api.abrirCardShow then api.abrirCardShow() end end)
		else
			local bOk = E.boton(cu, "De acuerdo", C.azul, UDim2.new(0, 200, 0, 56), UDim2.new(0.5, -210, 1, -68), 24)
			local bSig = E.boton(cu, "Abrir el siguiente día", C.verde, UDim2.new(0, 220, 0, 56), UDim2.new(0.5, 10, 1, -68), 24)
			bOk.Activated:Connect(vR.cerrar)
			bSig.Activated:Connect(function() vR.cerrar(); Remotos.AbrirTienda:InvokeServer() end)
		end
		vR.abrir()
	end)

	api.pintar = pintar
	api.abrirPedidos = function() if vT.visible() then vT.cerrar() else vT.abrir() end end
	return api
end

return HudTienda
