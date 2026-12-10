--!nocheck
-- Interfaz base (estilo My Trading Card Shop): barra de iconos a la izquierda, renglón de estado arriba,
-- dinero abajo a la izquierda, avisos chicos abajo a la derecha, pista del tutorial y botones de interacción propios.
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Players = game:GetService("Players")

local Interfaz = {}

local ORO = Color3.fromRGB(255, 210, 61)
local FONDO = Color3.fromRGB(27, 21, 56)
local OSCURO = Color3.fromRGB(27, 21, 56)

local function redondo(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = o; return c end
local function borde(o, color, grosor) local s = Instance.new("UIStroke"); s.Color = color; s.Thickness = grosor or 2; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = o; return s end
local function texto(padre, props)
	local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.new(1, 1, 1); t.TextScaled = true
	for k, v in pairs(props) do t[k] = v end
	t.Parent = padre; return t
end
local function contorno(t) local s = Instance.new("UIStroke"); s.Color = OSCURO; s.Thickness = 2; s.Parent = t; return t end

function Interfaz.iniciar(gui)
	local api = {}

	-- ===== Barra de iconos (izquierda) =====
	local barra = Instance.new("Frame"); barra.Name = "BarraIconos"; barra.Size = UDim2.new(0, 70, 0, 400); barra.Position = UDim2.new(0, 8, 0, 92); barra.BackgroundTransparency = 1; barra.Parent = gui
	local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 6); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Parent = barra
	local orden = 0
	function api.icono(emoji, nombre, color, fn)
		orden += 1
		local b = Instance.new("TextButton"); b.Size = UDim2.new(0, 70, 0, 66); b.BackgroundTransparency = 1; b.Text = ""; b.LayoutOrder = orden; b.Parent = barra
		local cuadro = Instance.new("Frame"); cuadro.Size = UDim2.new(0, 46, 0, 46); cuadro.Position = UDim2.new(0.5, -23, 0, 0); cuadro.BackgroundColor3 = color; cuadro.Active = false; cuadro.Parent = b
		redondo(cuadro, 14); borde(cuadro, Color3.new(1, 1, 1), 2)
		texto(cuadro, { Size = UDim2.new(1, -10, 1, -10), Position = UDim2.new(0, 5, 0, 5), Text = emoji })
		contorno(texto(b, { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0, 49), Text = nombre, TextScaled = false, TextSize = 14 }))
		b.Activated:Connect(function()
			TweenService:Create(cuadro, TweenInfo.new(0.08), { Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(0.5, -20, 0, 3) }):Play()
			task.delay(0.09, function() TweenService:Create(cuadro, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Size = UDim2.new(0, 46, 0, 46), Position = UDim2.new(0.5, -23, 0, 0) }):Play() end)
			fn()
		end)
		return b
	end

	-- ===== Dinero (abajo a la izquierda) =====
	local dinero = Instance.new("Frame"); dinero.AnchorPoint = Vector2.new(0, 1); dinero.Size = UDim2.new(0, 230, 0, 42); dinero.Position = UDim2.new(0, 10, 1, -10)
	dinero.BackgroundColor3 = FONDO; dinero.BackgroundTransparency = 0.1; dinero.Parent = gui; redondo(dinero, 21)
	local lDinero = texto(dinero, { Size = UDim2.new(0.55, 0, 0, 26), Position = UDim2.new(0, 14, 0.5, -13), Text = "$ …", TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left })
	local lAlbum = texto(dinero, { Size = UDim2.new(0.42, -14, 0, 18), Position = UDim2.new(0.58, 0, 0.5, -9), Text = "", TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(200, 190, 240) })
	function api.dinero(texto1, texto2) lDinero.Text = texto1; lAlbum.Text = texto2 or "" end

	-- ===== Renglón de estado (arriba al centro) =====
	local estado = Instance.new("Frame"); estado.Size = UDim2.new(0, 450, 0, 56); estado.Position = UDim2.new(0.5, -225, 0, 8)
	estado.BackgroundColor3 = FONDO; estado.BackgroundTransparency = 0.08; estado.Parent = gui; redondo(estado, 16)
	local punto = Instance.new("Frame"); punto.Size = UDim2.new(0, 10, 0, 10); punto.Position = UDim2.new(0, 14, 0, 12); punto.BackgroundColor3 = Color3.fromRGB(150, 150, 170); punto.Parent = estado; redondo(punto, 5)
	local lHora = texto(estado, { Size = UDim2.new(0, 210, 0, 22), Position = UDim2.new(0, 30, 0, 5), Text = "Día 1 · cerrado", TextXAlignment = Enum.TextXAlignment.Left })
	local lHoy = texto(estado, { Size = UDim2.new(0, 290, 0, 16), Position = UDim2.new(0, 14, 0, 33), Text = "", TextColor3 = Color3.fromRGB(200, 190, 240), TextXAlignment = Enum.TextXAlignment.Left })
	local bEstado = Instance.new("TextButton"); bEstado.Size = UDim2.new(0, 150, 0, 40); bEstado.Position = UDim2.new(1, -158, 0.5, -20); bEstado.Font = Enum.Font.FredokaOne; bEstado.TextScaled = true
	bEstado.Text = "ABRIR TIENDA"; bEstado.TextColor3 = Color3.new(1, 1, 1); bEstado.BackgroundColor3 = Color3.fromRGB(46, 170, 90); bEstado.Parent = estado; redondo(bEstado, 12)
	local pd = Instance.new("UIPadding"); pd.PaddingTop = UDim.new(0, 8); pd.PaddingBottom = UDim.new(0, 8); pd.PaddingLeft = UDim.new(0, 8); pd.PaddingRight = UDim.new(0, 8); pd.Parent = bEstado
	local alTocarEstado = nil
	bEstado.Activated:Connect(function() if alTocarEstado then alTocarEstado() end end)
	-- modo: "cerrado" | "abierto" | "cerrando"
	function api.estado(linea1, linea2, modo, fn)
		lHora.Text = linea1; lHoy.Text = linea2 or ""
		alTocarEstado = fn
		if modo == "abierto" then
			punto.BackgroundColor3 = Color3.fromRGB(61, 220, 151)
			bEstado.Visible = true; bEstado.Text = "CERRAR PUERTAS"; bEstado.BackgroundColor3 = Color3.fromRGB(220, 70, 90)
		elseif modo == "cerrando" then
			punto.BackgroundColor3 = Color3.fromRGB(255, 160, 80)
			bEstado.Visible = false
		else
			punto.BackgroundColor3 = Color3.fromRGB(150, 150, 170)
			bEstado.Visible = true; bEstado.Text = "ABRIR TIENDA"; bEstado.BackgroundColor3 = Color3.fromRGB(46, 170, 90)
		end
	end

	-- ===== Pista del tutorial (debajo del estado) =====
	local pista = Instance.new("Frame"); pista.Size = UDim2.new(0, 420, 0, 36); pista.Position = UDim2.new(0.5, -210, 0, 70); pista.BackgroundColor3 = Color3.new(1, 1, 1); pista.Visible = false; pista.Parent = gui
	redondo(pista, 18); borde(pista, Color3.fromRGB(61, 220, 151), 2)
	local lPista = texto(pista, { Size = UDim2.new(1, -54, 1, -12), Position = UDim2.new(0, 14, 0, 6), Text = "", TextColor3 = OSCURO })
	local xPista = Instance.new("TextButton"); xPista.Size = UDim2.new(0, 30, 0, 30); xPista.Position = UDim2.new(1, -34, 0.5, -15); xPista.Text = "X"; xPista.Font = Enum.Font.FredokaOne; xPista.TextScaled = true
	xPista.BackgroundTransparency = 1; xPista.TextColor3 = Color3.fromRGB(150, 140, 180); xPista.Parent = pista
	local alCerrarPista = nil
	xPista.Activated:Connect(function() pista.Visible = false; if alCerrarPista then alCerrarPista() end end)
	function api.pista(msg, alCerrar)
		alCerrarPista = alCerrar
		if not msg then pista.Visible = false; return end
		if lPista.Text ~= msg or not pista.Visible then
			lPista.Text = msg; pista.Visible = true
			pista.Size = UDim2.new(0, 380, 0, 32)
			TweenService:Create(pista, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.new(0, 420, 0, 36) }):Play()
		end
	end

	-- ===== Avisos chicos (abajo a la derecha, con barrita de tiempo) =====
	local pila = Instance.new("Frame"); pila.AnchorPoint = Vector2.new(1, 1); pila.Size = UDim2.new(0, 320, 0, 330); pila.Position = UDim2.new(1, -12, 1, -12); pila.BackgroundTransparency = 1; pila.Parent = gui
	local lp = Instance.new("UIListLayout"); lp.Padding = UDim.new(0, 6); lp.VerticalAlignment = Enum.VerticalAlignment.Bottom; lp.SortOrder = Enum.SortOrder.LayoutOrder; lp.Parent = pila
	local n = 0
	function api.aviso(msg, tipo)
		n += 1
		local f = Instance.new("Frame"); f.Size = UDim2.new(1, 0, 0, 0); f.AutomaticSize = Enum.AutomaticSize.Y; f.BackgroundColor3 = FONDO; f.BackgroundTransparency = 0.08; f.LayoutOrder = n; f.Parent = pila; redondo(f, 10)
		local acento = tipo == "error" and Color3.fromRGB(255, 122, 122) or (tipo == "bien" and Color3.fromRGB(61, 220, 151) or ORO)
		local lado = Instance.new("Frame"); lado.Size = UDim2.new(0, 5, 1, -10); lado.Position = UDim2.new(0, 6, 0, 5); lado.BackgroundColor3 = acento; lado.Parent = f; redondo(lado, 3)
		local pdd = Instance.new("UIPadding"); pdd.PaddingTop = UDim.new(0, 7); pdd.PaddingBottom = UDim.new(0, 10); pdd.PaddingLeft = UDim.new(0, 18); pdd.PaddingRight = UDim.new(0, 10); pdd.Parent = f
		local t = texto(f, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = msg, TextScaled = false, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
		local barraT = Instance.new("Frame"); barraT.AnchorPoint = Vector2.new(0, 1); barraT.Size = UDim2.new(1, 0, 0, 3); barraT.Position = UDim2.new(0, 0, 1, 7); barraT.BackgroundColor3 = acento; barraT.BorderSizePixel = 0; barraT.Parent = f
		local hijos = {}
		for _, h in ipairs(pila:GetChildren()) do if h:IsA("Frame") then table.insert(hijos, h) end end
		if #hijos > 4 then table.sort(hijos, function(a, b) return a.LayoutOrder < b.LayoutOrder end); hijos[1]:Destroy() end
		local dur = tipo == "error" and 3 or 4
		TweenService:Create(barraT, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 3) }):Play()
		task.delay(dur, function()
			if f.Parent then
				TweenService:Create(f, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
				TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
				task.wait(0.32); f:Destroy()
			end
		end)
	end

	-- ===== Botones de interacción propios (reemplazan al de Roblox) =====
	-- Aparecen como pastillas blancas en una columna a la DERECHA de la pantalla (donde el jugador espera encontrarlos,
	-- como en My Trading Card Shop). Un toque basta; la tecla E / F sigue funcionando en compu.
	local columna = Instance.new("Frame"); columna.Name = "Acciones"; columna.AnchorPoint = Vector2.new(1, 0.5); columna.Size = UDim2.new(0, 260, 0, 320)
	columna.Position = UDim2.new(1, -16, 0.42, 0); columna.BackgroundTransparency = 1; columna.Parent = gui
	local lc = Instance.new("UIListLayout"); lc.Padding = UDim.new(0, 8); lc.VerticalAlignment = Enum.VerticalAlignment.Center; lc.HorizontalAlignment = Enum.HorizontalAlignment.Right; lc.SortOrder = Enum.SortOrder.LayoutOrder; lc.Parent = columna
	local function preparar(pp)
		if pp:IsA("ProximityPrompt") and pp.Style == Enum.ProximityPromptStyle.Custom then
			pp.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow -- que se vean todos los que estén cerca (p. ej. «Ver estante» y «Tomar uno»)
		end
	end
	for _, d in ipairs(workspace:GetDescendants()) do preparar(d) end
	workspace.DescendantAdded:Connect(preparar)
	local orden2 = 0
	ProximityPromptService.PromptShown:Connect(function(prompt, tipoEntrada)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
		orden2 += 1
		local b = Instance.new("TextButton"); b.Name = "Accion"; b.Size = UDim2.new(0, 250, 0, 58); b.Text = ""; b.BackgroundColor3 = Color3.new(1, 1, 1); b.AutoButtonColor = true; b.LayoutOrder = orden2; b.Parent = columna
		redondo(b, 29); borde(b, Color3.fromRGB(61, 220, 151), 3)
		local llenado = Instance.new("Frame"); llenado.Size = UDim2.new(0, 0, 1, 0); llenado.BackgroundColor3 = Color3.fromRGB(61, 220, 151); llenado.BackgroundTransparency = 0.45; llenado.BorderSizePixel = 0; llenado.Parent = b; redondo(llenado, 29)
		local circ = Instance.new("Frame"); circ.Size = UDim2.new(0, 44, 0, 44); circ.Position = UDim2.new(0, 7, 0.5, -22); circ.BackgroundColor3 = OSCURO; circ.Parent = b; redondo(circ, 22)
		local tecla = tipoEntrada == Enum.ProximityPromptInputType.Keyboard and prompt.KeyboardKeyCode.Name or "👆"
		texto(circ, { Size = UDim2.new(1, -14, 1, -14), Position = UDim2.new(0, 7, 0, 7), Text = tecla, TextColor3 = ORO })
		local lAccion = texto(b, { Size = UDim2.new(1, -70, 0, 24), Position = UDim2.new(0, 60, 0, 7), Text = prompt.ActionText, TextColor3 = OSCURO, TextXAlignment = Enum.TextXAlignment.Left })
		local lObjeto = texto(b, { Size = UDim2.new(1, -70, 0, 16), Position = UDim2.new(0, 60, 0, 33), Text = prompt.ObjectText, TextColor3 = Color3.fromRGB(120, 110, 150), TextXAlignment = Enum.TextXAlignment.Left })
		local esc = Instance.new("UIScale"); esc.Scale = 0.6; esc.Parent = b
		TweenService:Create(esc, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local conexiones = {}
		local function con(c) table.insert(conexiones, c) end
		con(prompt:GetPropertyChangedSignal("ActionText"):Connect(function() lAccion.Text = prompt.ActionText end))
		con(prompt:GetPropertyChangedSignal("ObjectText"):Connect(function() lObjeto.Text = prompt.ObjectText end))
		local presionado = false
		con(b.InputBegan:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
				presionado = true; prompt:InputHoldBegin()
			end
		end))
		local function soltar() if presionado then presionado = false; prompt:InputHoldEnd() end end
		con(b.InputEnded:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then soltar() end
		end))
		con(prompt.PromptButtonHoldBegan:Connect(function()
			llenado.Size = UDim2.new(0, 0, 1, 0)
			TweenService:Create(llenado, TweenInfo.new(math.max(0.05, prompt.HoldDuration), Enum.EasingStyle.Linear), { Size = UDim2.new(1, 0, 1, 0) }):Play()
		end))
		con(prompt.PromptButtonHoldEnded:Connect(function() llenado.Size = UDim2.new(0, 0, 1, 0) end))
		con(prompt.Triggered:Connect(function()
			esc.Scale = 0.9; TweenService:Create(esc, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end))
		prompt.PromptHidden:Once(function()
			soltar()
			for _, c in ipairs(conexiones) do c:Disconnect() end
			b:Destroy()
		end)
	end)

	return api
end

return Interfaz
