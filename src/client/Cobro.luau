--!nocheck
-- Pantalla de cobro: escanear los sobres del cliente y cobrar con tarjeta (teclear el monto)
-- o en efectivo (dar el cambio correcto). El servidor revisa que el monto o el cambio sean correctos.
local TweenService = game:GetService("TweenService")

local Cobro = {}
local function fmt(v) v = math.floor(v * 100 + 0.5) / 100; if math.abs(v - math.floor(v)) < 0.001 then return tostring(math.floor(v)) end return string.format("%.2f", v) end


local ORO = Color3.fromRGB(255, 210, 61)
local FONDO = Color3.fromRGB(32, 25, 66) -- tinta (texto oscuro)
local BLANCO = Color3.new(1, 1, 1)
local TINTA2 = Color3.fromRGB(112, 104, 146)
local VERDE = Color3.fromRGB(61, 220, 151)
local ROJO = Color3.fromRGB(255, 122, 122)

local function redondo(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = o end
local function texto(padre, props)
	local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne; t.TextColor3 = FONDO; t.TextScaled = true
	for k, v in pairs(props) do t[k] = v end
	t.Parent = padre; return t
end
local function boton(padre, props)
	local b = Instance.new("TextButton"); b.Font = Enum.Font.FredokaOne; b.TextScaled = true; b.TextColor3 = FONDO; b.BackgroundColor3 = ORO; b.AutoButtonColor = true
	for k, v in pairs(props) do b[k] = v end
	b.Parent = padre; redondo(b, 12)
	local p = Instance.new("UIPadding"); p.PaddingTop = UDim.new(0, 6); p.PaddingBottom = UDim.new(0, 6); p.PaddingLeft = UDim.new(0, 6); p.PaddingRight = UDim.new(0, 6); p.Parent = b
	return b
end

function Cobro.iniciar(gui, Remotos)
	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(0, 460, 0, 400); panel.Position = UDim2.new(0.5, -230, 1, -420)
	panel.BackgroundColor3 = BLANCO; panel.Visible = false; panel.ZIndex = 40; panel.Parent = gui; redondo(panel, 18)
	local borde = Instance.new("UIStroke"); borde.Thickness = 4; borde.Color = Color3.fromRGB(46, 196, 110); borde.Parent = panel
	local titulo = texto(panel, { Size = UDim2.new(1, -60, 0, 32), Position = UDim2.new(0, 16, 0, 10), Text = "", TextColor3 = FONDO, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41 })
	local cerrar = boton(panel, { Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(1, -48, 0, 8), Text = "X", BackgroundColor3 = Color3.fromRGB(240, 80, 110), TextColor3 = Color3.new(1, 1, 1), ZIndex = 41 })
	local zona = Instance.new("Frame"); zona.Size = UDim2.new(1, -32, 1, -60); zona.Position = UDim2.new(0, 16, 0, 50); zona.BackgroundTransparency = 1; zona.ZIndex = 41; zona.Parent = panel
	local msg = texto(panel, { Size = UDim2.new(1, -32, 0, 24), Position = UDim2.new(0, 16, 1, -30), Text = "", TextColor3 = ROJO, ZIndex = 42 })

	local ticket = nil
	local function limpiar() for _, h in ipairs(zona:GetChildren()) do h:Destroy() end; msg.Text = "" end
	local function sacudir()
		local x = panel.Position
		for _ = 1, 3 do
			TweenService:Create(panel, TweenInfo.new(0.04), { Position = x + UDim2.new(0, 8, 0, 0) }):Play(); task.wait(0.04)
			TweenService:Create(panel, TweenInfo.new(0.04), { Position = x - UDim2.new(0, 8, 0, 0) }):Play(); task.wait(0.04)
		end
		panel.Position = x
	end

	local mostrarTicket -- adelante

	local function enviar(valor)
		local r = Remotos.TerminarCobro:InvokeServer(ticket.id, valor)
		if not r then return false end
		if not r.ok then
			msg.Text = "⚠️ " .. (r.error or "Intenta de nuevo"); task.spawn(sacudir)
			if r.error == "El cliente se cansó y se fue" or r.error == "Ese cliente ya no está en la fila" then task.wait(1); panel.Visible = false; ticket = nil end
			return false
		end
		if r.siguiente then
			mostrarTicket(r.siguiente, r.quedan)
		else
			panel.Visible = false; ticket = nil
		end
		return true
	end

	-- Fase 2a: tarjeta → teclear el total en la terminal (web: teclear / cobrarTarjeta)
	local function faseTarjeta()
		limpiar()
		titulo.Text = "💳 Paga con tarjeta · Total $" .. fmt(ticket.total)
		local pantalla = texto(zona, { Size = UDim2.new(1, 0, 0, 48), Text = "$0", BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(20, 60, 40), TextColor3 = VERDE, ZIndex = 42 })
		redondo(pantalla, 10)
		local ayuda = texto(zona, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 0, 52), Text = "Teclea el total en la terminal y toca Cobrar", TextColor3 = TINTA2, ZIndex = 42 })
		local monto = ""
		local teclas = { "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "⌫" }
		for i, k in ipairs(teclas) do
			local col, fil = (i - 1) % 3, math.floor((i - 1) / 3)
			local b = boton(zona, { Size = UDim2.new(0.31, 0, 0, 40), Position = UDim2.new(col * 0.345, 0, 0, 78 + fil * 45), Text = k, ZIndex = 42, BackgroundColor3 = k == "⌫" and ROJO or Color3.fromRGB(235, 230, 255) })
			b.Activated:Connect(function()
				if k == "⌫" then monto = string.sub(monto, 1, -2)
				elseif k == "." then if not string.find(monto, ".", 1, true) then monto = (monto == "" and "0" or monto) .. "." end
				elseif #monto < 7 and not string.match(monto, "%.%d%d$") then monto ..= k end
				pantalla.Text = "$" .. (monto == "" and "0" or monto)
			end)
		end
		local bCobrar = boton(zona, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0, 262), Text = "Ingresar", ZIndex = 42, BackgroundColor3 = VERDE })
		bCobrar.Activated:Connect(function()
			if monto == "" then return end
			-- Deslizar la tarjeta por el lector (como en My Trading Card Shop)
			local valor = tonumber(monto) or 0
			local capaL = Instance.new("Frame"); capaL.Size = UDim2.fromScale(1, 1); capaL.BackgroundColor3 = BLANCO; capaL.ZIndex = 50; capaL.Parent = zona
			texto(capaL, { Size = UDim2.new(1, 0, 0, 28), Position = UDim2.new(0, 0, 0, 10), Text = "Lector de tarjetas · $" .. fmt(valor), TextColor3 = FONDO, ZIndex = 51 })
			local ranura = Instance.new("Frame"); ranura.Size = UDim2.new(1, -20, 0, 90); ranura.Position = UDim2.new(0, 10, 0, 70); ranura.BackgroundColor3 = Color3.fromRGB(40, 40, 50); ranura.ZIndex = 51; ranura.Parent = capaL; redondo(ranura, 14)
			local raya = Instance.new("Frame"); raya.Size = UDim2.new(1, -30, 0, 6); raya.Position = UDim2.new(0, 15, 0.5, -3); raya.BackgroundColor3 = Color3.fromRGB(20, 20, 25); raya.ZIndex = 52; raya.Parent = ranura
			local tarjeta = Instance.new("TextButton"); tarjeta.Size = UDim2.new(0, 120, 0, 74); tarjeta.Position = UDim2.new(0, 8, 0.5, -37); tarjeta.Text = "💳"; tarjeta.TextScaled = true
			tarjeta.BackgroundColor3 = Color3.fromRGB(70, 130, 230); tarjeta.AutoButtonColor = false; tarjeta.ZIndex = 53; tarjeta.Parent = ranura; redondo(tarjeta, 10)
			local ayudaL = texto(capaL, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0, 176), Text = "Arrastra la tarjeta hacia la derecha ➜", TextColor3 = TINTA2, ZIndex = 51 })
			local UIS = game:GetService("UserInputService")
			local arrastrando, x0, listo = false, 0, false
			local cambio
			tarjeta.InputBegan:Connect(function(io)
				if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then arrastrando = true; x0 = io.Position.X end
			end)
			cambio = UIS.InputChanged:Connect(function(io)
				if not arrastrando or listo then return end
				if io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch then
					local escala = gui:FindFirstChildWhichIsA("UIScale"); local k = escala and escala.Scale or 1
					local dx = math.max(0, (io.Position.X - x0) / k)
					local maxX = ranura.AbsoluteSize.X / k - 136
					tarjeta.Position = UDim2.new(0, 8 + math.min(dx, maxX), 0.5, -37)
					if dx >= maxX * 0.9 then
						listo = true; arrastrando = false; cambio:Disconnect()
						ayudaL.Text = "Procesando…"; ayudaL.TextColor3 = ORO
						local ok = enviar(valor)
						if ok then return end
						capaL:Destroy()
						monto = ""; pantalla.Text = "$0"; ayuda.Text = "Rechazada: el monto no era el total. Vuelve a teclear"; ayuda.TextColor3 = ROJO
					end
				end
			end)
			UIS.InputEnded:Once(function()
				if not listo and capaL.Parent then arrastrando = false; TweenService:Create(tarjeta, TweenInfo.new(0.2), { Position = UDim2.new(0, 8, 0.5, -37) }):Play() end
			end)
		end)
	end

	-- Fase 2b: efectivo → dar el cambio con billetes y monedas (web: DENOMS y confirmCobro)
	local function faseEfectivo()
		limpiar()
		local debe = ticket.cambio
		titulo.Text = string.format("💵 Pagó con $%s · Total $%s", fmt(ticket.pago), fmt(ticket.total))
		texto(zona, { Size = UDim2.new(1, 0, 0, 30), Text = "Dale $" .. fmt(debe) .. " de cambio", TextColor3 = Color3.fromRGB(28, 140, 76), ZIndex = 42 })
		local cambio = 0
		local lCambio = texto(zona, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 34), Text = "$0", BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(60, 50, 20), TextColor3 = ORO, ZIndex = 42 })
		redondo(lCambio, 10)
		local function pintar()
			local exacto = math.abs(cambio - debe) < 0.001
			lCambio.Text = "$" .. fmt(cambio) .. (exacto and "  ✓" or (cambio > debe and "  · te pasaste" or ""))
			lCambio.BackgroundColor3 = exacto and Color3.fromRGB(20, 70, 45) or Color3.fromRGB(60, 50, 20)
			lCambio.TextColor3 = exacto and VERDE or (cambio > debe and ROJO or ORO)
		end
		local historial = {}
		-- Billetes (verdes, rectangulares)
		for i, v in ipairs({ 200, 100, 50, 20 }) do
			local b = boton(zona, { Size = UDim2.new(0.235, 0, 0, 44), Position = UDim2.new((i - 1) * 0.255, 0, 0, 80), Text = "$" .. fmt(v), ZIndex = 42, BackgroundColor3 = Color3.fromRGB(120, 200, 140) })
			local st = Instance.new("UIStroke"); st.Thickness = 2; st.Color = Color3.fromRGB(40, 120, 70); st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = b
			b.Activated:Connect(function() table.insert(historial, v); cambio = math.floor((cambio + v) * 100 + 0.5) / 100; pintar() end)
		end
		-- Monedas (redondas, doradas)
		for i, v in ipairs({ 10, 5, 2, 1, 0.5 }) do
			local b = boton(zona, { Size = UDim2.new(0, 64, 0, 64), Position = UDim2.new((i - 1) * 0.205, 4, 0, 132), Text = v < 1 and "50¢" or ("$" .. fmt(v)), ZIndex = 42, BackgroundColor3 = v < 1 and Color3.fromRGB(205, 205, 215) or Color3.fromRGB(235, 195, 90) })
			b:FindFirstChildWhichIsA("UICorner").CornerRadius = UDim.new(0.5, 0)
			local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = Color3.fromRGB(150, 110, 30); st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = b
			b.Activated:Connect(function() table.insert(historial, v); cambio = math.floor((cambio + v) * 100 + 0.5) / 100; pintar() end)
		end
		local bDeshacer = boton(zona, { Size = UDim2.new(0.235, 0, 0, 44), Position = UDim2.new(0, 0, 0, 218), Text = "↶ Deshacer", ZIndex = 42, BackgroundColor3 = Color3.fromRGB(200, 190, 240) })
		bDeshacer.Activated:Connect(function()
			local v = table.remove(historial)
			if v then cambio = math.max(0, math.floor((cambio - v) * 100 + 0.5) / 100); pintar() end
		end)
		local bBorrar = boton(zona, { Size = UDim2.new(0.235, 0, 0, 44), Position = UDim2.new(0.255, 0, 0, 218), Text = "↺ Borrar", ZIndex = 42, BackgroundColor3 = ROJO })
		bBorrar.Activated:Connect(function() cambio = 0; historial = {}; pintar() end)
		local bDar = boton(zona, { Size = UDim2.new(0.49, 0, 0, 44), Position = UDim2.new(0.51, 0, 0, 218), Text = "Dar cambio", ZIndex = 42, BackgroundColor3 = VERDE })
		bDar.Activated:Connect(function() enviar(cambio) end)
		pintar()
	end

	-- Fase 1: escanear cada sobre
	mostrarTicket = function(tk, enFila)
		ticket = tk; limpiar(); panel.Visible = true
		local n = #tk.lineas
		titulo.Text = string.format("🧾 Toca cada artículo (%d)%s", n, enFila and enFila > 1 and ("  ·  🧍 " .. enFila .. " en fila") or "")
		local lTotal = texto(zona, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 200), Text = "Total: $0", TextColor3 = Color3.fromRGB(28, 140, 76), ZIndex = 42 })
		local escaneados, total = 0, 0
		-- Lista de artículos (como una caja real): cabe cualquier cantidad, se desliza si son muchos
		local lista = Instance.new("ScrollingFrame"); lista.Size = UDim2.new(1, 0, 0, 192); lista.BackgroundTransparency = 1; lista.BorderSizePixel = 0
		lista.ScrollBarThickness = 6; lista.AutomaticCanvasSize = Enum.AutomaticSize.Y; lista.CanvasSize = UDim2.new(); lista.ZIndex = 42; lista.Parent = zona
		local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 6); lay.Parent = lista
		for i, l in ipairs(tk.lineas) do
			local esSobre = l.clave == nil
			local s = boton(lista, { Size = UDim2.new(1, -10, 0, 44), LayoutOrder = i, TextXAlignment = Enum.TextXAlignment.Left,
				Text = string.format("  %s %s   ·   $%s", esSobre and "📦" or (l.gradeada and "🏅" or "🃏"), l.nombre, fmt(l.precio)), ZIndex = 43,
				BackgroundColor3 = esSobre and Color3.fromRGB(255, 122, 61) or Color3.fromRGB(120, 90, 220), TextColor3 = Color3.new(1, 1, 1) })
			s.Activated:Connect(function()
				if s:GetAttribute("listo") then return end
				s:SetAttribute("listo", true)
				s.BackgroundColor3 = VERDE; s.Text = string.format("  ✓ %s   ·   $%s", l.nombre, fmt(l.precio))
				escaneados += 1; total = math.floor((total + l.precio) * 100 + 0.5) / 100
				lTotal.Text = "Total: $" .. fmt(total)
				if escaneados == n then
					task.wait(0.4)
					if tk.metodo == "tarjeta" then faseTarjeta()
					elseif tk.cambio == 0 then enviar(0) -- pagó exacto
					else faseEfectivo() end
				end
			end)
		end
	end

	cerrar.Activated:Connect(function()
		panel.Visible = false; ticket = nil
		Remotos.CancelarCobro:FireServer()
	end)
	Remotos.AbrirCobro.OnClientEvent:Connect(function(tk, n) mostrarTicket(tk, n) end)

	-- Para el botón grande de cobrar
	return function()
		local tk, n = Remotos.IniciarCobro:InvokeServer()
		if tk then mostrarTicket(tk, n) end
	end
end

return Cobro
