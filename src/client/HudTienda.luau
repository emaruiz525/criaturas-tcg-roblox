--!nocheck
-- Controles y avisos de la tienda: pedir cajas, abrir el día, reloj y resumen al cerrar.
local TweenService = game:GetService("TweenService")

local HudTienda = {}
local function fmt(v) v = math.floor(v * 100 + 0.5) / 100; if math.abs(v - math.floor(v)) < 0.001 then return tostring(math.floor(v)) end return string.format("%.2f", v) end


local ORO = Color3.fromRGB(255, 210, 61)
local FONDO = Color3.fromRGB(27, 21, 56)

local function redondo(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = o end
local function texto(padre, props)
	local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.new(1, 1, 1); t.TextScaled = true
	for k, v in pairs(props) do t[k] = v end
	t.Parent = padre; return t
end
local function boton(padre, props)
	local b = Instance.new("TextButton"); b.Font = Enum.Font.FredokaOne; b.TextScaled = true; b.TextColor3 = FONDO; b.BackgroundColor3 = ORO
	for k, v in pairs(props) do b[k] = v end
	b.Parent = padre; redondo(b, 14)
	local p = Instance.new("UIPadding"); p.PaddingTop = UDim.new(0, 7); p.PaddingBottom = UDim.new(0, 7); p.PaddingLeft = UDim.new(0, 10); p.PaddingRight = UDim.new(0, 10); p.Parent = b
	return b
end

function HudTienda.iniciar(gui, Remotos, pintarPerfil, ui, perfil)
	local abrirCobro = require(script.Parent:WaitForChild("Cobro")).iniciar(gui, Remotos)
	local estadoActual = nil
	local capaPed, pintarPedidos
	local function aviso(msg) ui.aviso(msg, string.find(msg, "^⚠️") and "error" or nil) end
	Remotos.Aviso.OnClientEvent:Connect(aviso)

	-- Pedidos y precios (web: teléfono → Pedidos y Precios)
	capaPed = Instance.new("Frame"); capaPed.Size = UDim2.new(0, 470, 0, 362); capaPed.Position = UDim2.new(0.5, -235, 0.5, -170); capaPed.BackgroundColor3 = FONDO; capaPed.Visible = false; capaPed.ZIndex = 20; capaPed.Parent = gui; redondo(capaPed, 18)
	texto(capaPed, { Size = UDim2.new(1, -60, 0, 34), Position = UDim2.new(0, 16, 0, 10), Text = "🏪 Tienda · pedidos y precios", TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
	texto(capaPed, { Size = UDim2.new(1, -32, 0, 18), Position = UDim2.new(0, 16, 0, 44), Text = "Si cobras más que el mercado, algunos clientes se van sin comprar", TextColor3 = Color3.fromRGB(200, 190, 240), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
	local bCerrarPed = Instance.new("TextButton"); bCerrarPed.Size = UDim2.new(0, 36, 0, 36); bCerrarPed.Position = UDim2.new(1, -46, 0, 8); bCerrarPed.Text = "X"; bCerrarPed.TextScaled = true; bCerrarPed.Font = Enum.Font.FredokaOne; bCerrarPed.BackgroundTransparency = 1; bCerrarPed.TextColor3 = Color3.new(1, 1, 1); bCerrarPed.ZIndex = 21; bCerrarPed.Parent = capaPed
	bCerrarPed.Activated:Connect(function() capaPed.Visible = false end)
	local lInv = texto(capaPed, { Size = UDim2.new(1, -32, 0, 18), Position = UDim2.new(0, 16, 0, 66), Text = "", TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
	local filas = Instance.new("Frame"); filas.Size = UDim2.new(1, -24, 1, -104); filas.Position = UDim2.new(0, 12, 0, 96); filas.BackgroundTransparency = 1; filas.ZIndex = 21; filas.Parent = capaPed
	local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 8); lay.Parent = filas
	local function color(h) h = string.gsub(h or "#ff7a3d", "#", ""); return Color3.fromRGB(tonumber(string.sub(h, 1, 2), 16), tonumber(string.sub(h, 3, 4), 16), tonumber(string.sub(h, 5, 6), 16)) end
	local function demanda(precio, mercado)
		local r = precio / mercado
		if r <= 1 then return "✅ todos compran", Color3.fromRGB(61, 220, 151) end
		if r <= 1.25 then return "🙂 3 de cada 4 compran", Color3.fromRGB(255, 210, 61) end
		if r <= 1.5 then return "😬 1 de cada 3 compra", Color3.fromRGB(255, 160, 80) end
		return "❌ casi nadie compra", Color3.fromRGB(255, 122, 122)
	end
	local ocupado = false
	local ultimaFirma = ""
	pintarPedidos = function(t)
		if not capaPed.Visible or not t.tipos then return end
		local partes = {}
		for i, e in ipairs(t.estantes or {}) do table.insert(partes, e.nombre and e.n > 0 and (e.nombre .. " " .. e.n .. "/" .. (t.capacidad or 16)) or "vacío") end
		local cj = string.format("📦 %d en entregas", t.cajasPiso or 0)
		if (t.enCamino or 0) > 0 then cj ..= string.format(" · %d en camino", t.enCamino) end
		if t.mano then cj ..= string.format(" · cargas %s %d", t.mano.nombre, t.mano.n) end
		lInv.Text = "🗄️ " .. table.concat(partes, " · ") .. "   " .. cj
		local firma = ""
		for _, ti in ipairs(t.tipos) do firma ..= ti.id .. ti.precio .. "/" .. ti.mercado .. tostring(ti.ok) .. ";" end
		if firma == ultimaFirma and #filas:GetChildren() > 1 then return end
		ultimaFirma = firma
		for _, h in ipairs(filas:GetChildren()) do if h:IsA("Frame") then h:Destroy() end end
		for _, ti in ipairs(t.tipos) do
			local f = Instance.new("Frame"); f.Size = UDim2.new(1, 0, 0, 74); f.BackgroundColor3 = Color3.fromRGB(46, 36, 92); f.ZIndex = 21; f.Parent = filas; redondo(f, 12)
			local cinta = Instance.new("Frame"); cinta.Size = UDim2.new(0, 8, 1, -16); cinta.Position = UDim2.new(0, 8, 0, 8); cinta.BackgroundColor3 = color(ti.color); cinta.ZIndex = 22; cinta.Parent = f; redondo(cinta, 4)
			texto(f, { Size = UDim2.new(0, 150, 0, 26), Position = UDim2.new(0, 24, 0, 8), Text = "Sobre " .. ti.nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
			texto(f, { Size = UDim2.new(0, 150, 0, 18), Position = UDim2.new(0, 24, 0, 36), Text = "Mercado: $" .. fmt(ti.mercado), TextColor3 = Color3.fromRGB(200, 190, 240), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
			if not ti.ok then
				texto(f, { Size = UDim2.new(0, 220, 0, 30), Position = UDim2.new(1, -232, 0.5, -15), Text = "🔒 " .. (ti.motivo or "Bloqueado"), TextColor3 = Color3.fromRGB(200, 190, 240), ZIndex = 22 })
			else
				local dtx, dcol = demanda(ti.precio, ti.mercado)
				texto(f, { Size = UDim2.new(0, 150, 0, 14), Position = UDim2.new(0, 24, 0, 56), Text = dtx, TextColor3 = dcol, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
				local menos = boton(f, { Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0, 176, 0.5, -19), Text = "-", ZIndex = 22 })
				texto(f, { Size = UDim2.new(0, 64, 0, 30), Position = UDim2.new(0, 216, 0.5, -15), Text = "$" .. fmt(ti.precio), TextColor3 = ORO, ZIndex = 22 })
				local mas = boton(f, { Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0, 282, 0.5, -19), Text = "+", ZIndex = 22 })
				local pedir = boton(f, { Size = UDim2.new(0, 112, 0, 50), Position = UDim2.new(1, -120, 0.5, -25), Text = "Pedir caja\n$" .. fmt(ti.costoCaja), BackgroundColor3 = Color3.fromRGB(196, 150, 95), ZIndex = 22 })
				local function precio(d) if ocupado then return end ocupado = true; Remotos.Precio:InvokeServer(ti.id, d); ocupado = false end
				menos.Activated:Connect(function() precio(-0.5) end)
				mas.Activated:Connect(function() precio(0.5) end)
				pedir.Activated:Connect(function()
					if ocupado then return end
					ocupado = true
					local r = Remotos.PedirCaja:InvokeServer(ti.id)
					ocupado = false
					if r and not r.ok and r.error then aviso("⚠️ " .. r.error) end
				end)
			end
		end
	end

	-- Tutorial del primer día: una frase arriba que cambia según lo que ya hiciste
	local tutorialListo = perfil and perfil.tutorial
	local primeraVenta = false
	local function terminarTutorial()
		tutorialListo = true; ui.pista(nil)
		task.spawn(function() Remotos.AbrirTienda:InvokeServer("tutorial") end)
	end
	local function pasoTutorial(t)
		if tutorialListo then return end
		local hayStock = false
		for _, e in ipairs(t.estantes or {}) do if e.n > 0 then hayStock = true end end
		local msg
		if t.hoy and t.hoy.ventas > 0 then
			if not primeraVenta then primeraVenta = true; ui.pista("🎉 ¡Primera venta! Ya sabes atender tu tienda"); task.delay(4, terminarTutorial) end
			return
		elseif t.mano and t.mano.n > 0 then msg = "👉 Ve a un estante y mantén presionado para acomodar"
		elseif t.mano then msg = "👉 Tira la caja vacía en el contenedor verde ♻️"
		elseif t.abierta and t.fila > 0 then msg = "👉 Un cliente espera: ve a la caja registradora y cobra"
		elseif t.abierta then msg = "👉 Espera a tus clientes… o abre un sobre en 📦 Sobres"
		elseif hayStock then msg = "👉 Toca ABRIR TIENDA arriba para recibir clientes"
		elseif (t.cajasPiso or 0) > 0 then msg = "👉 Ve a la zona amarilla de ENTREGAS y carga la caja"
		elseif (t.enCamino or 0) > 0 then msg = "🚚 Tu caja viene en camino…"
		else msg = "👉 Toca 🏪 Tienda y pide una caja de sobres" end
		ui.pista(msg, terminarTutorial)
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
		local linea2 = string.format("Nivel %d · hoy %d ventas · $%s%s", (perfil and perfil.nivel) or 1, t.hoy.ventas, fmt(t.hoy.ingresos), t.fila > 0 and (" · 🧍 " .. t.fila .. " en caja") or "")
		if t.abierta and t.puertasCerradas then
			ui.estado(string.format("Día %d · %s · CERRANDO", t.dia, hora(t)), linea2, "cerrando")
		elseif t.abierta then
			ui.estado(string.format("Día %d · %s · ABIERTO", t.dia, hora(t)), linea2, "abierto", function() Remotos.AbrirTienda:InvokeServer("cerrar") end)
		else
			ui.estado(string.format("Día %d · CERRADO", t.dia), linea2, "cerrado", function() Remotos.AbrirTienda:InvokeServer() end)
		end
		pintarPedidos(t)
		pasoTutorial(t)
	end
	Remotos.Estado.OnClientEvent:Connect(function(p) if p.nivel then perfil = perfil or {}; perfil.nivel = p.nivel end pintarPerfil(p); pintar(p.tienda) end)

	-- Resumen al cerrar el día
	local capa = Instance.new("Frame"); capa.Size = UDim2.fromScale(1, 1); capa.BackgroundColor3 = Color3.new(0, 0, 0); capa.BackgroundTransparency = 0.35; capa.Visible = false; capa.ZIndex = 30; capa.Parent = gui
	local caja = Instance.new("Frame"); caja.Size = UDim2.new(0, 420, 0, 350); caja.Position = UDim2.new(0.5, -210, 0.5, -175); caja.BackgroundColor3 = FONDO; caja.ZIndex = 31; caja.Parent = capa; redondo(caja, 18)
	local tTit = texto(caja, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 14), Text = "", TextColor3 = ORO, ZIndex = 32 })
	local tCuerpo = texto(caja, { Size = UDim2.new(0.86, 0, 0, 190), Position = UDim2.new(0.07, 0, 0, 60), Text = "", ZIndex = 32, TextScaled = false, TextSize = 22, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, RichText = true })
	local bSig = boton(caja, { Size = UDim2.new(0.7, 0, 0, 50), Position = UDim2.new(0.15, 0, 1, -66), Text = "🔓 Abrir el día siguiente", ZIndex = 32 })
	bSig.Activated:Connect(function() capa.Visible = false; Remotos.AbrirTienda:InvokeServer() end)
	local bLuego = Instance.new("TextButton"); bLuego.Size = UDim2.new(0, 36, 0, 36); bLuego.Position = UDim2.new(1, -46, 0, 10); bLuego.Text = "X"; bLuego.TextScaled = true; bLuego.BackgroundTransparency = 1; bLuego.TextColor3 = Color3.new(1, 1, 1); bLuego.ZIndex = 32; bLuego.Parent = caja
	bLuego.Activated:Connect(function() capa.Visible = false end)
	Remotos.ResumenDia.OnClientEvent:Connect(function(r)
		tTit.Text = "🌙 Fin del día " .. r.dia
		tCuerpo.Text = string.format("💰 Ventas: <b>%d sobres</b>\n🃏 Cartas vendidas: <b>%d</b>\n💵 Ingresos: <b>$%s</b>\n😞 No encontraron sobres: <b>%d</b>\n💸 Les pareció caro: <b>%d</b>\n😠 Se cansaron de esperar: <b>%d</b>", r.ventas, r.cartas or 0, fmt(r.ingresos), r.sinStock, r.caros or 0, r.enojados)
		capa.Visible = true
	end)

	return { pintar = pintar, abrirPedidos = function() capaPed.Visible = not capaPed.Visible; if estadoActual then pintarPedidos(estadoActual) end end }
end

return HudTienda
