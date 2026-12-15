--!nocheck
-- Portada (como My Trading Card Shop): logo, JUGAR y novedades sobre una vista aérea borrosa de la calle.
-- Mientras está la portada, el personaje todavía no existe: así la tienda y la calle terminan de llegar al
-- celular antes de que aparezca (lección de las versiones 38-40, cuando el personaje caía o se volteaba).
-- Al tocar JUGAR: si ya tiene partida, elige «Continuar» o «Empezar de cero» (con confirmación y respaldo).
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local E = require(script.Parent:WaitForChild("Estilo"))
local Portada = {}

-- Lo nuevo del juego (se cambia en cada entrega)
local NOVEDADES = {
	{ "🤝", "Jugar con amigos: tu amigo puede ser ayudante en tu tienda" },
	{ "💰", "Venta directa: véndele cartas a un amigo con tu precio" },
	{ "⚔️", "Marcador cara a cara y misión extra de duelo con amigos" },
	{ "👩", "Renata repone tu mesa de sueltas y Gabo cobra rapidísimo" },
	{ "🍿", "Mercancía en la caja, habilidades y clientes regulares ⭐" },
	{ "🏆", "Torneos en tu Sala de juego y Zona de coleccionistas" },
}

local function miTienda()
	local id = Players.LocalPlayer.UserId
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("Dueno") == id then return m end
	end
	return nil
end

local function tienePartida(p)
	if not p then return false end
	local dia = p.tienda and p.tienda.dia or 1
	return (p.nivel or 1) > 1 or (p.unicas or 0) > 0 or dia > 1 or math.abs((p.dinero or 120) - 120) > 0.01
end

-- Muestra la portada y espera hasta que el jugador entre. Devuelve el perfil (nuevo si empezó de cero).
function Portada.mostrar(p, Remotos, escalaDe)
	local jugador = Players.LocalPlayer
	local cam = workspace.CurrentCamera
	local gui = Instance.new("ScreenGui")
	gui.Name = "Portada"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 50; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = jugador:WaitForChild("PlayerGui")
	if escalaDe then local s = Instance.new("UIScale"); s.Parent = gui; escalaDe(s) end
	local blur = Instance.new("BlurEffect"); blur.Size = 10; blur.Parent = Lighting

	-- Velo mientras no hay nada que ver
	local velo = Instance.new("Frame"); velo.Size = UDim2.fromScale(1, 1); velo.BackgroundColor3 = E.C.velo; velo.BackgroundTransparency = 0.25; velo.Parent = gui

	-- Cámara aérea que gira despacio sobre la calle (sobre la tienda del jugador en cuanto llega)
	cam.CameraType = Enum.CameraType.Scriptable
	local centro = Vector3.new(0, 0, -60)
	local angulo = 0
	local giro = RunService.RenderStepped:Connect(function(dt)
		angulo += dt * 0.06
		local m = miTienda()
		if m then local piso = m:FindFirstChild("Piso"); if piso then centro = piso.Position end end
		local ojo = centro + Vector3.new(math.sin(angulo) * 95, 62, math.cos(angulo) * 95)
		cam.CFrame = CFrame.lookAt(ojo, centro + Vector3.new(0, 4, 0))
	end)

	-- ===== Bloque central: logo, JUGAR y estado (centrado en la pantalla; si Novedades no cabe, se recorre
	-- a la izquierda lo justo para quedar pegado a ella, nunca encima) =====
	local escala = gui:FindFirstChildOfClass("UIScale")
	local bloque = Instance.new("Frame"); bloque.Name = "Centro"; bloque.AnchorPoint = Vector2.new(0.5, 0.5); bloque.Size = UDim2.new(0, 640, 0, 470)
	bloque.Position = UDim2.new(0.5, 0, 0.5, 0); bloque.BackgroundTransparency = 1; bloque.Parent = gui
	-- ===== Logo (14 dic): letras gordas tipo caricatura con relieve, como My Trading Card Shop o Pet Store Tycoon =====
	-- Sin inclinación (inclinado se veía apachurrado) y con cada palabra en su propia caja del tamaño justo.
	local logo = Instance.new("Frame"); logo.Name = "Logo"; logo.Size = UDim2.new(1, 0, 0, 320); logo.BackgroundTransparency = 1; logo.Parent = bloque
	local TINTA = Color3.fromRGB(28, 18, 70)
	-- palabra con relieve: copias oscuras hacia abajo (el «3D»), contorno grueso y degradado
	local function palabra(texto, y, alto, ancho, arriba, abajo, relieve, z)
		local caja = Instance.new("Frame"); caja.AnchorPoint = Vector2.new(0.5, 0); caja.Size = UDim2.new(0, ancho, 0, alto); caja.Position = UDim2.new(0.5, 0, 0, y); caja.BackgroundTransparency = 1
		-- la caja de las letras va AL FRENTE de los sobres (con ZIndex por hermanos, la que cuenta es la caja)
		caja.ZIndex = z; caja.Parent = logo
		for k = 7, 1, -1 do
			local c = Instance.new("TextLabel"); c.BackgroundTransparency = 1; c.Size = UDim2.fromScale(1, 1); c.Position = UDim2.new(0, 0, 0, k * 1.6)
			c.Font = Enum.Font.LuckiestGuy; c.TextScaled = true; c.Text = texto; c.TextColor3 = relieve; c.ZIndex = z; c.Parent = caja
			local st = Instance.new("UIStroke"); st.Color = TINTA; st.Thickness = 7; st.LineJoinMode = Enum.LineJoinMode.Round; st.Parent = c
		end
		local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Size = UDim2.fromScale(1, 1); t.Font = Enum.Font.LuckiestGuy; t.TextScaled = true; t.Text = texto
		t.TextColor3 = Color3.new(1, 1, 1); t.ZIndex = z + 1; t.Parent = caja
		local g = Instance.new("UIGradient"); g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, arriba), ColorSequenceKeypoint.new(0.55, arriba:Lerp(abajo, 0.5)), ColorSequenceKeypoint.new(1, abajo) }); g.Rotation = 90; g.Parent = t
		local st = Instance.new("UIStroke"); st.Color = TINTA; st.Thickness = 7; st.LineJoinMode = Enum.LineJoinMode.Round; st.Parent = t
		-- brillo blanco arriba de las letras
		local b = Instance.new("TextLabel"); b.BackgroundTransparency = 1; b.Size = UDim2.fromScale(1, 1); b.Position = UDim2.new(0, 0, 0, -3); b.Font = Enum.Font.LuckiestGuy; b.TextScaled = true; b.Text = texto
		b.TextColor3 = Color3.new(1, 1, 1); b.TextTransparency = 0.55; b.ZIndex = z + 2; b.Parent = caja
		local gb = Instance.new("UIGradient"); gb.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.35, 1), NumberSequenceKeypoint.new(1, 1) }); gb.Rotation = 90; gb.Parent = b
		return caja
	end
	-- cinco sobres en abanico detrás de las letras (como las cartas de My Trading Card Shop)
	local sobresLogo = {}
	local NOMBRES_SOBRE = { "sobre_basquet", "sobre_futbol", "sobre_origen", "sobre_anime", "sobre_navidad" }
	for i2, nombre in ipairs(NOMBRES_SOBRE) do
		local d = i2 - 3
		local tam = d == 0 and 150 or 128
		local ok, ic = pcall(E.icono, logo, nombre, UDim2.new(0, tam, 0, tam), 2 + (2 - math.abs(d)))
		if ok and ic then
			ic.AnchorPoint = Vector2.new(0.5, 0.5); ic.Rotation = d * 14
			sobresLogo[i2] = { ic = ic, x = d * 96, y = 72 + math.abs(d) * 12 }
			ic.Position = UDim2.new(0.5, sobresLogo[i2].x, 0, sobresLogo[i2].y)
		end
	end
	palabra("CRIATURAS", 132, 112, 620, Color3.fromRGB(255, 236, 120), Color3.fromRGB(255, 140, 26), Color3.fromRGB(196, 78, 10), 6)
	palabra("TCG", 230, 96, 250, Color3.fromRGB(140, 240, 255), Color3.fromRGB(40, 130, 255), Color3.fromRGB(26, 70, 190), 10)
	-- destellos
	local destellos = {}
	for _, d in ipairs({ { 0.06, 140 }, { 0.95, 150 }, { 0.22, 40 }, { 0.8, 34 }, { 0.68, 300 } }) do
		local e = Instance.new("TextLabel"); e.BackgroundTransparency = 1; e.Size = UDim2.new(0, 34, 0, 34); e.AnchorPoint = Vector2.new(0.5, 0.5); e.Position = UDim2.new(d[1], 0, 0, d[2])
		e.Text = "✨"; e.TextScaled = true; e.ZIndex = 14; e.Parent = logo
		table.insert(destellos, e)
	end
	local animar = true
	task.spawn(function()
		local t0 = os.clock()
		while animar and gui.Parent do
			local t = os.clock() - t0
			for i2, s2 in pairs(sobresLogo) do s2.ic.Position = UDim2.new(0.5, s2.x, 0, s2.y + math.sin(t * 2 + i2) * 4) end
			for i2, e in ipairs(destellos) do e.TextTransparency = 0.45 + 0.55 * math.sin(t * 3 + i2 * 1.7) end
			task.wait(1 / 30)
		end
	end)

	local bJugar = E.boton(bloque, "Cargando…", E.C.gris, UDim2.new(0, 300, 0, 80), UDim2.new(0.5, -150, 0, 346), 10)
	local estado = E.texto(bloque, { Size = UDim2.new(1, 0, 0, 28), Position = UDim2.new(0, 0, 0, 438), Text = "Armando tu tienda…", ZIndex = 10 }, "hud")
	local t0 = os.clock()

	-- ===== Novedades (tarjeta a la derecha) =====
	local cont, cuerpo = E.tarjeta(gui, UDim2.new(0, 300, 0, 380), UDim2.new(1, -330, 0, 70), 10)
	-- acomodo: el bloque al centro; si choca con Novedades, se recorre a la izquierda para quedar pegado (12 px)
	local function acomodar()
		local esc = escala and escala.Scale or 1
		local W = gui.AbsoluteSize.X / esc -- ancho en unidades de la interfaz
		local mitad = 320
		local limite = W - 330 - 12 -- borde izquierdo de Novedades menos el espacio
		local centro = math.min(W / 2, limite - mitad)
		centro = math.max(centro, mitad + 8)
		-- a lo alto: centrado en la pantalla (logo, JUGAR y el texto de carga juntos)
		bloque.Position = UDim2.new(0, centro, 0.5, 0)
	end
	acomodar()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(acomodar)
	E.liston(cont, "Novedades", E.C.rojo, nil, 20)
	local lista = Instance.new("ScrollingFrame"); lista.Size = UDim2.new(1, -24, 1, -50); lista.Position = UDim2.new(0, 12, 0, 40)
	lista.BackgroundTransparency = 1; lista.ScrollBarThickness = 4; lista.AutomaticCanvasSize = Enum.AutomaticSize.Y; lista.CanvasSize = UDim2.new(); lista.ZIndex = 12; lista.Parent = cuerpo
	local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 8); ll.Parent = lista
	for _, n in ipairs(NOVEDADES) do
		local f = Instance.new("Frame"); f.Size = UDim2.new(1, -6, 0, 50); f.BackgroundColor3 = E.C.fila; f.ZIndex = 12; f.Parent = lista; E.redondo(f, 12)
		E.texto(f, { Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(0, 6, 0.5, -17), Text = n[1], ZIndex = 13 })
		E.texto(f, { Size = UDim2.new(1, -52, 1, -10), Position = UDim2.new(0, 46, 0, 5), Text = n[2], TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 13 }, "cuerpo")
	end

	-- ===== Esperar a que la tienda ya esté en este celular =====
	local lista_ = false
	task.spawn(function()
		local inicio = os.clock()
		while os.clock() - inicio < 60 do
			local m = miTienda()
			if m and m:FindFirstChild("Piso") and m:FindFirstChild("Aparicion") then break end
			task.wait(0.25)
		end
		-- y que ya haya llegado la ciudad grande (el servidor dice cuántas piezas tiene; se toleran los
		-- «locales disponibles» que se quitan cuando entra alguien)
		local inicioC = os.clock()
		while os.clock() - inicioC < 25 do
			local mundo = workspace:FindFirstChild("Mundo")
			if not mundo then
				if os.clock() - inicioC > 5 then break end -- sin ciudad grande (apagada): no hay que esperar
			elseif mundo:GetAttribute("Listo") then
				local n = #mundo:GetDescendants()
				local total = mundo:GetAttribute("Piezas") or 0
				estado.Text = string.format("Cargando la ciudad… %d%%", math.min(100, math.floor(n / math.max(1, total) * 100)))
				if n >= total * 0.95 then break end
			else
				estado.Text = "Armando la ciudad…"
			end
			task.wait(0.3)
		end
		task.wait(0.5) -- un respiro para que terminen de llegar estantes y calle
		Portada.segundosCarga = math.floor((os.clock() - t0) * 10) / 10
		lista_ = true
		E.pintarBoton(bJugar, E.C.verde, "JUGAR")
		estado.Text = ""
		TweenService:Create(velo, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	end)

	local entrar = Instance.new("BindableEvent")
	local ocupado = false

	-- Ventana «Tu tienda»: Continuar o Empezar de cero
	local function ventanaPartida()
		local capa = Instance.new("Frame"); capa.Size = UDim2.fromScale(1, 1); capa.BackgroundColor3 = E.C.velo; capa.BackgroundTransparency = 0.35; capa.ZIndex = 30; capa.Active = true; capa.Parent = gui
		local c2, cu = E.tarjeta(capa, UDim2.new(0, 400, 0, 300), UDim2.new(0.5, -200, 0.5, -150), 31)
		E.liston(c2, "Tu tienda", E.C.azul, "tienda", 40)
		local dia = p.tienda and p.tienda.dia or 1
		E.texto(cu, { Size = UDim2.new(1, -40, 0, 34), Position = UDim2.new(0, 20, 0, 44), Text = "$" .. string.format("%.2f", p.dinero or 0), TextColor3 = E.C.verdeSombra, ZIndex = 33 })
		E.texto(cu, { Size = UDim2.new(1, -40, 0, 24), Position = UDim2.new(0, 20, 0, 82), Text = string.format("Nivel %d · Día %d · %d cartas distintas", p.nivel or 1, dia, p.unicas or 0), TextColor3 = E.C.tinta2, ZIndex = 33 }, "cuerpo")
		local bCont = E.boton(cu, "Continuar", E.C.verde, UDim2.new(1, -40, 0, 62), UDim2.new(0, 20, 0, 124), 33)
		local bCero = E.boton(cu, "Empezar de cero", E.C.gris, UDim2.new(1, -40, 0, 50), UDim2.new(0, 20, 0, 200), 33)
		local cerrar = Instance.new("TextButton"); cerrar.Size = UDim2.new(0, 36, 0, 36); cerrar.Position = UDim2.new(1, -44, 0, 8); cerrar.Text = "✕"; cerrar.TextScaled = true
		cerrar.Font = E.F.titulo; cerrar.TextColor3 = E.C.tinta2; cerrar.BackgroundTransparency = 1; cerrar.ZIndex = 34; cerrar.Parent = cu
		cerrar.Activated:Connect(function() capa:Destroy() end)
		bCont.Activated:Connect(function() capa:Destroy(); entrar:Fire() end)
		local paso = 0
		bCero.Activated:Connect(function()
			if ocupado then return end
			paso += 1
			if paso == 1 then
				E.pintarBoton(bCero, E.C.rojo, "¿Seguro? Toca otra vez")
				E.texto(cu, { Name = "Aviso", Size = UDim2.new(1, -40, 0, 20), Position = UDim2.new(0, 20, 0, 256), Text = "Se borra tu dinero, cartas y nivel (guardamos un respaldo)", TextColor3 = E.C.rojoSombra, ZIndex = 33 }, "cuerpo")
				task.delay(6, function() if paso == 1 and bCero.Parent then paso = 0; E.pintarBoton(bCero, E.C.gris, "Empezar de cero"); local a = cu:FindFirstChild("Aviso"); if a then a:Destroy() end end end)
				return
			end
			ocupado = true
			E.pintarBoton(bCero, E.C.gris, "Empezando de cero…")
			local ok, r = pcall(function() return Remotos:WaitForChild("EmpezarDeCero"):InvokeServer() end)
			ocupado = false
			if ok and r and r.ok then
				p = r.perfil
				capa:Destroy()
				-- esperar la tienda nueva
				lista_ = false; E.pintarBoton(bJugar, E.C.gris, "Cargando…"); estado.Text = "Armando tu tienda nueva…"
				task.wait(0.5)
				local inicio = os.clock()
				while os.clock() - inicio < 30 do local m = miTienda(); if m and m:FindFirstChild("Aparicion") then break end; task.wait(0.25) end
				task.wait(1); lista_ = true; E.pintarBoton(bJugar, E.C.verde, "JUGAR"); estado.Text = ""
				entrar:Fire()
			else
				E.pintarBoton(bCero, E.C.gris, "Empezar de cero"); paso = 0
				estado.Text = (ok and r and r.error) or "No se pudo empezar de cero. Intenta otra vez."
			end
		end)
	end

	bJugar.Activated:Connect(function()
		if not lista_ or ocupado then return end
		if tienePartida(p) then ventanaPartida() else entrar:Fire() end
	end)

	entrar.Event:Wait()
	E.pintarBoton(bJugar, E.C.gris, "Entrando…")
	local okE = pcall(function() return Remotos:WaitForChild("Entrar"):InvokeServer() end)
	if not okE then estado.Text = "Reintentando…"; task.wait(1); pcall(function() return Remotos.Entrar:InvokeServer() end) end
	-- esperar al personaje y regresar la cámara normal
	local char = jugador.Character or jugador.CharacterAdded:Wait()
	char:WaitForChild("HumanoidRootPart", 10)
	giro:Disconnect()
	cam.CameraType = Enum.CameraType.Custom
	local hum = char:FindFirstChildOfClass("Humanoid"); if hum then cam.CameraSubject = hum end
	animar = false
	blur:Destroy()
	gui:Destroy()
	return p
end

return Portada
