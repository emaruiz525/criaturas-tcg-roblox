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

function HudTienda.iniciar(gui, Remotos, pintarPerfil)
	-- Panel de la tienda (arriba a la izquierda, debajo de los botones de Roblox)
	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(0, 260, 0, 176); panel.Position = UDim2.new(0, 16, 0, 120); panel.BackgroundColor3 = FONDO; panel.BackgroundTransparency = 0.1; panel.Parent = gui; redondo(panel, 14)
	local lDia = texto(panel, { Size = UDim2.new(0.92, 0, 0, 26), Position = UDim2.new(0.04, 0, 0, 8), Text = "Día 1 · cerrada", TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left })
	local lStock = texto(panel, { Size = UDim2.new(0.92, 0, 0, 18), Position = UDim2.new(0.04, 0, 0, 38), Text = "", TextXAlignment = Enum.TextXAlignment.Left })
	local lCajas = texto(panel, { Size = UDim2.new(0.92, 0, 0, 18), Position = UDim2.new(0.04, 0, 0, 60), Text = "", TextXAlignment = Enum.TextXAlignment.Left })
	local lHoy = texto(panel, { Size = UDim2.new(0.92, 0, 0, 18), Position = UDim2.new(0.04, 0, 0, 82), Text = "Hoy: 0 ventas · $0", TextColor3 = Color3.fromRGB(200, 190, 240), TextXAlignment = Enum.TextXAlignment.Left })
	local bCaja = boton(panel, { Size = UDim2.new(0.46, 0, 0, 44), Position = UDim2.new(0.03, 0, 1, -54), Text = "📦 Pedidos y precios", BackgroundColor3 = Color3.fromRGB(196, 150, 95) })
	local bAbrir = boton(panel, { Size = UDim2.new(0.46, 0, 0, 44), Position = UDim2.new(0.51, 0, 1, -54), Text = "🔓 Abrir", BackgroundColor3 = Color3.fromRGB(61, 220, 151) })

	-- Reloj grande del día (arriba, debajo del dinero)
	local reloj = Instance.new("Frame"); reloj.Size = UDim2.new(0, 320, 0, 34); reloj.Position = UDim2.new(0.5, -160, 0, 116); reloj.BackgroundColor3 = FONDO; reloj.BackgroundTransparency = 0.1; reloj.Parent = gui; redondo(reloj, 12)
	local relleno = Instance.new("Frame"); relleno.Size = UDim2.fromScale(0, 1); relleno.BackgroundColor3 = Color3.fromRGB(61, 220, 151); relleno.BackgroundTransparency = 0.35; relleno.Parent = reloj; redondo(relleno, 12)
	local lReloj = texto(reloj, { Size = UDim2.new(1, -16, 1, -8), Position = UDim2.new(0, 8, 0, 4), Text = "🔒 Tienda cerrada · toca Abrir", ZIndex = 2 })

	-- Botón grande de cobrar (arriba del botón de brincar)
	local bCobrar = boton(gui, { Size = UDim2.new(0, 170, 0, 62), Position = UDim2.new(1, -200, 1, -250), Text = "💳 Cobrar", BackgroundColor3 = Color3.fromRGB(61, 220, 151), Visible = false })
	local abrirCobro = require(script.Parent:WaitForChild("Cobro")).iniciar(gui, Remotos)
	bCobrar.Activated:Connect(abrirCobro)
	local estadoActual = nil
	local capaPed, pintarPedidos
	task.spawn(function()
		local jugador = game:GetService("Players").LocalPlayer
		while true do
			task.wait(0.3)
			local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
			local t = estadoActual
			local cerca = raiz and t and t.caja and (raiz.Position - t.caja).Magnitude < 18
			bCobrar.Visible = false -- se cobra con el botón chico de la caja (más limpio, como My Trading Card Shop)
			if t then bCobrar.Text = "💳 Cobrar" .. (t.fila > 1 and (" (" .. t.fila .. ")") or "") end
		end
	end)

	-- Avisos que aparecen y se van
	local pila = Instance.new("Frame"); pila.Size = UDim2.new(0, 420, 0, 200); pila.Position = UDim2.new(0.5, -210, 0, 158); pila.BackgroundTransparency = 1; pila.Parent = gui
	local l = Instance.new("UIListLayout"); l.Padding = UDim.new(0, 6); l.HorizontalAlignment = Enum.HorizontalAlignment.Center; l.Parent = pila
	local function aviso(msg)
		local f = texto(pila, { Size = UDim2.new(0, 400, 0, 30), Text = msg, BackgroundTransparency = 0.15, BackgroundColor3 = FONDO })
		redondo(f, 10)
		local pd = Instance.new("UIPadding"); pd.PaddingLeft = UDim.new(0, 10); pd.PaddingRight = UDim.new(0, 10); pd.PaddingTop = UDim.new(0, 4); pd.PaddingBottom = UDim.new(0, 4); pd.Parent = f
		if #pila:GetChildren() > 5 then for _, h in ipairs(pila:GetChildren()) do if h:IsA("TextLabel") then h:Destroy(); break end end end
		task.delay(3.5, function()
			if f.Parent then
				TweenService:Create(f, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
				task.wait(0.45); f:Destroy()
			end
		end)
	end
	Remotos.Aviso.OnClientEvent:Connect(aviso)

	-- Pedidos y precios (web: teléfono → Pedidos y Precios)
	capaPed = Instance.new("Frame"); capaPed.Size = UDim2.new(0, 470, 0, 330); capaPed.Position = UDim2.new(0.5, -235, 0.5, -150); capaPed.BackgroundColor3 = FONDO; capaPed.Visible = false; capaPed.ZIndex = 20; capaPed.Parent = gui; redondo(capaPed, 18)
	texto(capaPed, { Size = UDim2.new(1, -60, 0, 34), Position = UDim2.new(0, 16, 0, 10), Text = "📦 Pedidos y precios", TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
	texto(capaPed, { Size = UDim2.new(1, -32, 0, 18), Position = UDim2.new(0, 16, 0, 44), Text = "Si cobras más que el mercado, algunos clientes se van sin comprar", TextColor3 = Color3.fromRGB(200, 190, 240), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
	local bCerrarPed = Instance.new("TextButton"); bCerrarPed.Size = UDim2.new(0, 36, 0, 36); bCerrarPed.Position = UDim2.new(1, -46, 0, 8); bCerrarPed.Text = "X"; bCerrarPed.TextScaled = true; bCerrarPed.Font = Enum.Font.FredokaOne; bCerrarPed.BackgroundTransparency = 1; bCerrarPed.TextColor3 = Color3.new(1, 1, 1); bCerrarPed.ZIndex = 21; bCerrarPed.Parent = capaPed
	bCerrarPed.Activated:Connect(function() capaPed.Visible = false end)
	local filas = Instance.new("Frame"); filas.Size = UDim2.new(1, -24, 1, -78); filas.Position = UDim2.new(0, 12, 0, 70); filas.BackgroundTransparency = 1; filas.ZIndex = 21; filas.Parent = capaPed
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

	local function pintar(t)
		if not t then return end
		estadoActual = t
		if t.abierta then
			local mm, ss = math.floor(t.restante / 60), t.restante % 60
			lReloj.Text = string.format("☀️ Día %d · quedan %d:%02d", t.dia, mm, ss)
			relleno.Size = UDim2.fromScale(math.clamp(t.restante / (t.duracion or 240), 0, 1), 1)
			relleno.BackgroundColor3 = t.restante <= 30 and Color3.fromRGB(255, 122, 122) or Color3.fromRGB(61, 220, 151)
		else
			lReloj.Text = string.format("🔒 Día %d · tienda cerrada", t.dia)
			relleno.Size = UDim2.fromScale(0, 1)
		end
		local mm, ss = math.floor(t.restante / 60), t.restante % 60
		lDia.Text = t.abierta and string.format("Día %d · %d:%02d", t.dia, mm, ss) or string.format("Día %d · cerrada", t.dia)
		local partes = {}
		for _, e in ipairs(t.estantes or {}) do table.insert(partes, e.nombre and e.n > 0 and (e.nombre .. " " .. e.n) or "vacío") end
		lStock.Text = "🗄️ " .. table.concat(partes, " · ")
		local cj = string.format("📦 %d en zona", t.cajasPiso or 0)
		if (t.enCamino or 0) > 0 then cj ..= string.format(" · %d en camino", t.enCamino) end
		if t.mano then cj ..= string.format(" · cargas %s %d", t.mano.nombre, t.mano.n) end
		lCajas.Text = cj
		pintarPedidos(t)
		lHoy.Text = string.format("Hoy: %d ventas · $%s%s", t.hoy.ventas, fmt(t.hoy.ingresos), t.fila > 0 and (" · 🧍 " .. t.fila .. " en caja") or "")
		bAbrir.Visible = not t.abierta
		bCaja.Size = t.abierta and UDim2.new(0.94, 0, 0, 44) or UDim2.new(0.46, 0, 0, 44)
	end
	Remotos.Estado.OnClientEvent:Connect(function(p) pintarPerfil(p); pintar(p.tienda) end)

	bCaja.Activated:Connect(function() capaPed.Visible = not capaPed.Visible; if estadoActual then pintarPedidos(estadoActual) end end)
	bAbrir.Activated:Connect(function() Remotos.AbrirTienda:InvokeServer() end)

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

	return pintar
end

return HudTienda
