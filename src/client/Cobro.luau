--!nocheck
-- Pantalla de cobro: escanear los sobres del cliente y cobrar con tarjeta (teclear el monto)
-- o en efectivo (dar el cambio correcto). El servidor revisa que el monto o el cambio sean correctos.
local TweenService = game:GetService("TweenService")

local Cobro = {}

local ORO = Color3.fromRGB(255, 210, 61)
local FONDO = Color3.fromRGB(27, 21, 56)
local VERDE = Color3.fromRGB(61, 220, 151)
local ROJO = Color3.fromRGB(255, 122, 122)

local function redondo(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = o end
local function texto(padre, props)
	local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.new(1, 1, 1); t.TextScaled = true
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
	panel.Size = UDim2.new(0, 460, 0, 380); panel.Position = UDim2.new(0.5, -230, 1, -400)
	panel.BackgroundColor3 = FONDO; panel.Visible = false; panel.ZIndex = 40; panel.Parent = gui; redondo(panel, 18)
	local borde = Instance.new("UIStroke"); borde.Thickness = 3; borde.Color = ORO; borde.Parent = panel
	local titulo = texto(panel, { Size = UDim2.new(1, -60, 0, 32), Position = UDim2.new(0, 16, 0, 10), Text = "", TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41 })
	local cerrar = boton(panel, { Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(1, -48, 0, 8), Text = "X", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1), ZIndex = 41 })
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
		if not r then return end
		if not r.ok then
			msg.Text = "⚠️ " .. (r.error or "Intenta de nuevo"); task.spawn(sacudir)
			return
		end
		if r.siguiente then
			mostrarTicket(r.siguiente, r.quedan)
		else
			panel.Visible = false; ticket = nil
		end
	end

	-- Fase 2a: tarjeta → teclear el total en la terminal
	local function faseTarjeta()
		limpiar()
		titulo.Text = string.format("💳 Paga con tarjeta · Total $%d", ticket.total)
		local pantalla = texto(zona, { Size = UDim2.new(0.62, 0, 0, 52), Text = "$0", BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(20, 60, 40), TextColor3 = VERDE, ZIndex = 42 })
		redondo(pantalla, 10)
		local cobra = texto(zona, { Size = UDim2.new(0.36, 0, 0, 52), Position = UDim2.new(0.64, 0, 0, 0), Text = "Cobra $" .. ticket.total, BackgroundTransparency = 0, BackgroundColor3 = ORO, TextColor3 = FONDO, ZIndex = 42 })
		redondo(cobra, 10)
		texto(zona, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0, 56), Text = "Teclea $" .. ticket.total .. " en la terminal y toca Cobrar", TextColor3 = Color3.fromRGB(200, 190, 240), ZIndex = 42 })
		local monto = ""
		local teclas = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "⌫", "0", "OK" }
		for i, k in ipairs(teclas) do
			local col, fil = (i - 1) % 3, math.floor((i - 1) / 3)
			local b = boton(zona, { Size = UDim2.new(0.31, 0, 0, 46), Position = UDim2.new(col * 0.345, 0, 0, 86 + fil * 52), Text = k == "OK" and "Cobrar" or k, ZIndex = 42,
				BackgroundColor3 = k == "OK" and VERDE or (k == "⌫" and ROJO or Color3.fromRGB(235, 230, 255)) })
			b.Activated:Connect(function()
				if k == "⌫" then monto = string.sub(monto, 1, -2)
				elseif k == "OK" then if monto ~= "" then enviar(tonumber(monto)) end; return
				elseif #monto < 4 then monto ..= k end
				pantalla.Text = "$" .. (monto == "" and "0" or monto)
			end)
		end
	end

	-- Fase 2b: efectivo → juntar el cambio correcto
	local function faseEfectivo()
		limpiar()
		local debe = ticket.pago - ticket.total
		titulo.Text = string.format("💵 Pagó con $%d · Total $%d", ticket.pago, ticket.total)
		local lDebe = texto(zona, { Size = UDim2.new(1, 0, 0, 34), Text = string.format("Dale $%d de cambio", debe), BackgroundTransparency = 0, BackgroundColor3 = ORO, TextColor3 = FONDO, ZIndex = 42 })
		redondo(lDebe, 10)
		local cambio = 0
		local lCambio = texto(zona, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0, 40), Text = "", BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(60, 50, 20), TextColor3 = ORO, ZIndex = 42 })
		redondo(lCambio, 10)
		local bDar
		local function pintar()
			if cambio == debe then
				lCambio.Text = string.format("✓ Llevas $%d de $%d", cambio, debe); lCambio.BackgroundColor3 = Color3.fromRGB(20, 70, 45); lCambio.TextColor3 = VERDE
			else
				lCambio.Text = string.format("Llevas $%d de $%d%s", cambio, debe, cambio > debe and " · ¡te pasaste!" or ""); lCambio.BackgroundColor3 = Color3.fromRGB(60, 50, 20); lCambio.TextColor3 = cambio > debe and ROJO or ORO
			end
			if bDar then bDar.BackgroundColor3 = cambio == debe and VERDE or Color3.fromRGB(110, 110, 130) end
		end
		local valores = { 1, 2, 5, 10, 20, 50 }
		for i, v in ipairs(valores) do
			local col, fil = (i - 1) % 3, math.floor((i - 1) / 3)
			local b = boton(zona, { Size = UDim2.new(0.31, 0, 0, 46), Position = UDim2.new(col * 0.345, 0, 0, 92 + fil * 52), Text = (v < 10 and "🪙 $" or "💵 $") .. v, ZIndex = 42, BackgroundColor3 = v < 10 and Color3.fromRGB(230, 200, 120) or Color3.fromRGB(140, 220, 160) })
			b.Activated:Connect(function() cambio += v; pintar() end)
		end
		local bBorrar = boton(zona, { Size = UDim2.new(0.31, 0, 0, 46), Position = UDim2.new(0, 0, 0, 200), Text = "↺ Borrar", ZIndex = 42, BackgroundColor3 = ROJO })
		bBorrar.Activated:Connect(function() cambio = 0; pintar() end)
		bDar = boton(zona, { Size = UDim2.new(0.655, 0, 0, 46), Position = UDim2.new(0.345, 0, 0, 200), Text = "Entregar cambio", ZIndex = 42 })
		bDar.Activated:Connect(function()
			if cambio ~= debe then msg.Text = string.format("⚠️ Junta exactamente $%d", debe); task.spawn(sacudir); return end
			enviar(cambio)
		end)
		pintar()
	end

	-- Fase 1: escanear cada sobre
	mostrarTicket = function(tk, enFila)
		ticket = tk; limpiar(); panel.Visible = true
		titulo.Text = string.format("🧾 Escanea %d sobre%s%s", tk.items, tk.items > 1 and "s" or "", enFila and enFila > 1 and ("  ·  🧍 " .. enFila .. " en fila") or "")
		local lTotal = texto(zona, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 200), Text = "Total: $0", TextColor3 = ORO, ZIndex = 42 })
		local escaneados, total = 0, 0
		for i = 1, tk.items do
			local s = boton(zona, { Size = UDim2.new(0, 120, 0, 170), Position = UDim2.new(0.5, (i - 1 - (tk.items - 1) / 2) * 140 - 60, 0, 10), Text = "CRIATURAS\nOrigen\n$" .. tk.precio .. "\n\n📡 Toca", ZIndex = 42,
				BackgroundColor3 = Color3.fromRGB(255, 122, 61), TextColor3 = Color3.new(1, 1, 1) })
			s.Activated:Connect(function()
				if s:GetAttribute("listo") then return end
				s:SetAttribute("listo", true)
				s.BackgroundColor3 = VERDE; s.Text = "✓\nEscaneado"
				escaneados += 1; total += tk.precio
				lTotal.Text = "Total: $" .. total
				if escaneados == tk.items then
					task.wait(0.4)
					if tk.metodo == "tarjeta" then faseTarjeta() else faseEfectivo() end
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
