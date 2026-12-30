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
	local E = require(script.Parent:WaitForChild("Estilo"))
	local C = E.C

	-- ===== Barra de íconos ilustrados (izquierda), con globito rojo de avisos =====
	-- Pocos botones grandes (como My Trading Card Shop); lo demás va adentro, en ventanas con tarjetas
	-- 3 a la izquierda (Tienda, Álbum, Construir) y 3 a la derecha (Sobres, Progreso, Ciudad), con aire entre ellos.
	-- Empiezan abajo del menú de Roblox (arriba a la izquierda) y de las etiquetas de arriba a la derecha.
	local barra = Instance.new("Frame"); barra.Name = "BarraIconos"; barra.AnchorPoint = Vector2.new(0, 0.5); barra.Size = UDim2.new(0, 96, 0, 300); barra.Position = UDim2.new(0, 8, 0.5, 10); barra.BackgroundTransparency = 1; barra.Parent = gui
	local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 18); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.VerticalAlignment = Enum.VerticalAlignment.Center; lay.Parent = barra
	local barraDer = Instance.new("Frame"); barraDer.Name = "BarraIconosDer"; barraDer.AnchorPoint = Vector2.new(1, 0.5); barraDer.Size = UDim2.new(0, 96, 0, 300); barraDer.Position = UDim2.new(1, -8, 0.5, -20); barraDer.BackgroundTransparency = 1; barraDer.Parent = gui
	local layD = Instance.new("UIListLayout"); layD.Padding = UDim.new(0, 12); layD.SortOrder = Enum.SortOrder.LayoutOrder; layD.VerticalAlignment = Enum.VerticalAlignment.Center; layD.Parent = barraDer
	local orden = 0
	-- icono: nombre de Iconos.luau · etiqueta · función. Devuelve una función para poner el número del globito.
	-- lado: "der" para la barra de la derecha; chico = true para un botón pequeño (Pruebas)
	function api.icono(icono, etiqueta, _color, fn, lado, chico)
		orden += 1
		local b = Instance.new("TextButton"); b.Size = UDim2.new(0, 96, 0, 70); b.BackgroundTransparency = 1; b.Text = ""; b.LayoutOrder = orden; b.Parent = lado == "der" and barraDer or barra
		if chico then b.Size = UDim2.new(0, 96, 0, 54) end
		local ic = E.icono(b, icono, UDim2.new(0, 52, 0, 52), 2); ic.Position = UDim2.new(0.5, -26, 0, 0)
		E.texto(b, { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0, 52), Text = string.upper(etiqueta), TextScaled = false, TextSize = 15, ZIndex = 3 }, "hud")
		local glob = E.globito(ic, 5)
		local esc = Instance.new("UIScale"); esc.Parent = ic
		b.Activated:Connect(function()
			esc.Scale = 0.85; TweenService:Create(esc, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			fn()
		end)
		return glob
	end

	-- ===== Centro: ventana con tarjetas grandes para agrupar varias opciones (Progreso, Ciudad, Pruebas) =====
	-- opciones: { { icono, titulo, sub, fn } }. Devuelve abrir() y globito(i, n) para el aviso rojo de cada tarjeta.
	function api.centro(titulo, icono, color, opciones)
		local cols = math.min(3, #opciones)
		local filas = math.ceil(#opciones / cols)
		local W = cols * 200 + (cols - 1) * 14 + 40
		local H = filas * 190 + (filas - 1) * 14 + 76
		local v = E.ventana(gui, titulo, icono, W, H, color)
		local globos = {}
		for i, o in ipairs(opciones) do
			local c, f = (i - 1) % cols, (i - 1) // cols
			local t = Instance.new("TextButton"); t.Text = ""; t.AutoButtonColor = true; t.Size = UDim2.new(0, 200, 0, 190); t.Position = UDim2.new(0, 20 + c * 214, 0, 52 + f * 204)
			t.BackgroundColor3 = C.fila; t.ZIndex = 22; t.Parent = v.cuerpo; E.redondo(t, E.R.fila)
			local ic = E.icono(t, o[1], UDim2.new(0, 84, 0, 84), 23); ic.Position = UDim2.new(0.5, -42, 0, 12)
			E.texto(t, { Size = UDim2.new(1, -16, 0, 28), Position = UDim2.new(0, 8, 0, 100), Text = o[2], ZIndex = 23 }, "titulo")
			E.texto(t, { Size = UDim2.new(1, -16, 0, 50), Position = UDim2.new(0, 8, 0, 130), Text = o[3] or "", TextWrapped = true, TextColor3 = C.tinta2, ZIndex = 23 }, "cuerpo")
			globos[i] = E.globito(ic, 25)
			t.Activated:Connect(function() v.cerrar(); o[4]() end)
		end
		return function() if v.visible() then v.cerrar() else v.abrir() end end, function(i, n) if globos[i] then globos[i](n) end end
	end

	-- ===== Dinero (abajo a la izquierda), con fajo de billetes =====
	local dinero = Instance.new("Frame"); dinero.AnchorPoint = Vector2.new(0, 1); dinero.Size = UDim2.new(0, 250, 0, 50); dinero.Position = UDim2.new(0, 12, 1, -12)
	dinero.BackgroundColor3 = C.velo; dinero.BackgroundTransparency = 0.25; dinero.Parent = gui; E.redondo(dinero, 16)
	local icD = E.icono(dinero, "dinero", UDim2.new(0, 54, 0, 54), 3); icD.Position = UDim2.new(0, -8, 0.5, -27)
	local lDinero = E.texto(dinero, { Size = UDim2.new(0, 120, 0, 30), Position = UDim2.new(0, 50, 0.5, -15), Text = "$ …", TextColor3 = Color3.fromRGB(150, 255, 170), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, "hud")
	local lAlbum = E.texto(dinero, { Size = UDim2.new(0, 70, 0, 20), Position = UDim2.new(1, -78, 0.5, -10), Text = "", TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 }, "hud")
	function api.dinero(texto1, texto2) lDinero.Text = texto1; lAlbum.Text = texto2 or "" end

	-- ===== Gemas 💠 (entrega 8), arriba del dinero: tocar abre la ventana de gemas =====
	local gemas = Instance.new("TextButton"); gemas.Text = ""; gemas.AutoButtonColor = true; gemas.AnchorPoint = Vector2.new(0, 1); gemas.Size = UDim2.new(0, 170, 0, 40); gemas.Position = UDim2.new(0, 12, 1, -70)
	gemas.BackgroundColor3 = C.velo; gemas.BackgroundTransparency = 0.25; gemas.Parent = gui; E.redondo(gemas, 14)
	local lGemas = E.texto(gemas, { Size = UDim2.new(1, -56, 1, -8), Position = UDim2.new(0, 10, 0, 4), Text = "💠 0", TextColor3 = Color3.fromRGB(140, 230, 255), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, "hud")
	local mas = E.boton(gemas, "+", C.verde, UDim2.new(0, 36, 0, 32), UDim2.new(1, -42, 0.5, -17), 3)
	local alTocarGemas = nil
	gemas.Activated:Connect(function() if alTocarGemas then alTocarGemas() end end)
	mas.Activated:Connect(function() if alTocarGemas then alTocarGemas() end end)
	function api.gemas(n, fn) if n then lGemas.Text = "💠 " .. tostring(math.floor(n)) end; if fn then alTocarGemas = fn end end

	-- ===== Tarjeta de estado (arriba al centro): ● ABIERTO · Lunes · DÍA 5 · hora + nivel con barra de experiencia =====
	local contE, est = E.tarjeta(gui, UDim2.new(0, 470, 0, 66), UDim2.new(0.5, -235, 0, 6), 2)
	local punto = Instance.new("Frame"); punto.Size = UDim2.new(0, 14, 0, 14); punto.Position = UDim2.new(0, 14, 0, 12); punto.BackgroundColor3 = C.gris; punto.ZIndex = 4; punto.Parent = est; E.redondo(punto, 7)
	local lHora = E.texto(est, { Size = UDim2.new(0, 290, 0, 24), Position = UDim2.new(0, 34, 0, 7), Text = "CERRADO · Día 1", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, "titulo")
	local lNivel = E.texto(est, { Size = UDim2.new(0, 70, 0, 18), Position = UDim2.new(0, 14, 0, 38), Text = "Nivel 1", TextColor3 = C.azul, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, "titulo")
	local ponerXP = E.barra(est, UDim2.new(0, 150, 0, 10), UDim2.new(0, 86, 0, 43), C.azul, 4)
	local lXP = E.texto(est, { Size = UDim2.new(0, 70, 0, 16), Position = UDim2.new(0, 240, 0, 39), Text = "", TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, "cuerpo")
	local bEstado = E.boton(est, "ABRIR TIENDA", C.verde, UDim2.new(0, 150, 0, 48), UDim2.new(1, -158, 0.5, -24), 4)
	local alTocarEstado = nil
	bEstado.Activated:Connect(function() if alTocarEstado then alTocarEstado() end end)
	-- modo: "cerrado" | "abierto" | "cerrando"
	function api.estado(linea1, _linea2, modo, fn)
		lHora.Text = linea1
		alTocarEstado = fn
		if modo == "abierto" then
			punto.BackgroundColor3 = C.verde; bEstado.Visible = true; E.pintarBoton(bEstado, C.rojo, "CERRAR PUERTAS")
		elseif modo == "cerrando" then
			punto.BackgroundColor3 = C.naranja; bEstado.Visible = false
		else
			punto.BackgroundColor3 = C.rojo; bEstado.Visible = true; E.pintarBoton(bEstado, C.verde, "ABRIR TIENDA")
		end
	end
	function api.nivel(nivel, xp, xpNec)
		lNivel.Text = "Nivel " .. tostring(nivel or 1)
		lXP.Text = string.format("%d / %d XP", math.floor(xp or 0), xpNec or 100)
		ponerXP((xp or 0) / math.max(1, xpNec or 100))
	end

	-- ===== Pista (consejo de una línea, debajo del estado) =====
	local pista = Instance.new("Frame"); pista.Size = UDim2.new(0, 440, 0, 40); pista.Position = UDim2.new(0.5, -220, 0, 80); pista.BackgroundColor3 = Color3.new(1, 1, 1); pista.Visible = false; pista.Parent = gui
	E.redondo(pista, 20); E.borde(pista, C.verde, 3)
	local lPista = E.texto(pista, { Size = UDim2.new(1, -60, 1, -14), Position = UDim2.new(0, 16, 0, 7), Text = "" }, "titulo")
	local xPista = Instance.new("TextButton"); xPista.Size = UDim2.new(0, 32, 0, 32); xPista.Position = UDim2.new(1, -38, 0.5, -16); xPista.Text = "X"; xPista.Font = E.F.titulo; xPista.TextScaled = true
	xPista.BackgroundTransparency = 1; xPista.TextColor3 = C.tinta2; xPista.Parent = pista
	local alCerrarPista = nil
	xPista.Activated:Connect(function() pista.Visible = false; if alCerrarPista then alCerrarPista() end end)
	function api.pista(msg, alCerrar)
		alCerrarPista = alCerrar
		if not msg then pista.Visible = false; return end
		if lPista.Text ~= msg or not pista.Visible then
			lPista.Text = msg; pista.Visible = true
			pista.Size = UDim2.new(0, 400, 0, 36)
			TweenService:Create(pista, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.new(0, 440, 0, 40) }):Play()
		end
	end

	-- ===== Avisos (tarjetitas blancas abajo a la derecha, con barrita de tiempo) =====
	local pila = Instance.new("Frame"); pila.AnchorPoint = Vector2.new(1, 1); pila.Size = UDim2.new(0, 330, 0, 300); pila.Position = UDim2.new(1, -112, 1, -12); pila.BackgroundTransparency = 1; pila.Parent = gui
	local lp = Instance.new("UIListLayout"); lp.Padding = UDim.new(0, 6); lp.VerticalAlignment = Enum.VerticalAlignment.Bottom; lp.SortOrder = Enum.SortOrder.LayoutOrder; lp.Parent = pila
	local n = 0
	function api.aviso(msg, tipo)
		n += 1
		local f = Instance.new("Frame"); f.Size = UDim2.new(1, 0, 0, 0); f.AutomaticSize = Enum.AutomaticSize.Y; f.BackgroundColor3 = Color3.new(1, 1, 1); f.LayoutOrder = n; f.Parent = pila; E.redondo(f, 14)
		local acento = tipo == "error" and C.rojo or (tipo == "bien" and C.verde or C.oro)
		E.borde(f, acento, 2)
		local lado = Instance.new("Frame"); lado.Size = UDim2.new(0, 6, 1, -12); lado.Position = UDim2.new(0, 6, 0, 6); lado.BackgroundColor3 = acento; lado.Parent = f; E.redondo(lado, 3)
		local pdd = Instance.new("UIPadding"); pdd.PaddingTop = UDim.new(0, 8); pdd.PaddingBottom = UDim.new(0, 12); pdd.PaddingLeft = UDim.new(0, 20); pdd.PaddingRight = UDim.new(0, 10); pdd.Parent = f
		local t = E.texto(f, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = msg, TextScaled = false, TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left }, "cuerpo")
		local barraT = Instance.new("Frame"); barraT.AnchorPoint = Vector2.new(0, 1); barraT.Size = UDim2.new(1, 0, 0, 4); barraT.Position = UDim2.new(0, 0, 1, 8); barraT.BackgroundColor3 = acento; barraT.BorderSizePixel = 0; barraT.Parent = f
		local hijos = {}
		for _, h in ipairs(pila:GetChildren()) do if h:IsA("Frame") then table.insert(hijos, h) end end
		if #hijos > 4 then table.sort(hijos, function(a, b) return a.LayoutOrder < b.LayoutOrder end); hijos[1]:Destroy() end
		local dur = tipo == "error" and 3 or 4
		TweenService:Create(barraT, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 4) }):Play()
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
	columna.Position = UDim2.new(1, -112, 0.42, 0) -- a la izquierda de los íconos, para no taparlos (30 dic)
	columna.BackgroundTransparency = 1; columna.Parent = gui
	local lc = Instance.new("UIListLayout"); lc.Padding = UDim.new(0, 8); lc.VerticalAlignment = Enum.VerticalAlignment.Center; lc.HorizontalAlignment = Enum.HorizontalAlignment.Right; lc.SortOrder = Enum.SortOrder.LayoutOrder; lc.Parent = columna
	local function preparar(pp)
		if pp:IsA("ProximityPrompt") and pp.Style == Enum.ProximityPromptStyle.Custom then
			pp.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow -- que se vean todos los que estén cerca (p. ej. «Ver estante» y «Tomar uno»)
		end
	end
	for _, d in ipairs(workspace:GetDescendants()) do preparar(d) end
	workspace.DescendantAdded:Connect(preparar)
	local orden2 = 0
	-- Multijugador: en tu tienda ves sus botones; en la de otro solo los de visita («Ver cartas en venta», «Ver su vitrina»)
	local yo = game:GetService("Players").LocalPlayer
	local function esParaMi(prompt)
		local dueno
		local a = prompt.Parent
		while a and a ~= workspace do
			local d = a:GetAttribute("Dueno")
			if d then dueno = d; break end
			a = a.Parent
		end
		if prompt:GetAttribute("Visitas") then return dueno ~= nil and dueno ~= yo.UserId end
		return dueno == nil or dueno == yo.UserId
	end
	ProximityPromptService.PromptShown:Connect(function(prompt, tipoEntrada)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
		if not esParaMi(prompt) then return end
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
