--!nocheck
-- Cliente de Criaturas TCG: barra de dinero, botones de sobres y la apertura carta por carta.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local jugador = Players.LocalPlayer
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Sobres = require(Compartido:WaitForChild("Sobres"))
local ArteSobres = require(Compartido:WaitForChild("ArteSobres"))
local Arte = require(Compartido:WaitForChild("Datos"):WaitForChild("ArteCartas"))
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
-- Mi personaje no se puede caer ni voltear: lo simula este celular, así que aquí se apagan esos estados
-- (DevForum 2025-2026: no se replican desde el servidor)
local function sinCaidas(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	end
end
if jugador.Character then task.spawn(sinCaidas, jugador.Character) end
jugador.CharacterAdded:Connect(sinCaidas)
local Musica = require(script:WaitForChild("Musica"))

local TOTAL_SET = 206
local ORO = Color3.fromRGB(255, 210, 61)
local FONDO = Color3.fromRGB(27, 21, 56)
local CW, CH = 240, 336 -- carta grande

local function fmt(v) v = math.floor(v * 100 + 0.5) / 100; if math.abs(v - math.floor(v)) < 0.001 then return tostring(math.floor(v)) end return string.format("%.2f", v) end
local function hex(h: string) return Color3.fromHex((string.gsub(h, "#", ""))) end
local function redondo(obj, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = obj; return c end
local function tw(obj, t, props, estilo, dir)
	local x = TweenService:Create(obj, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play(); return x
end
local function texto(padre, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.new(1, 1, 1); t.TextScaled = true
	for k, v in pairs(props) do t[k] = v end
	t.Parent = padre
	return t
end
local function boton(padre, props)
	local b = Instance.new("TextButton")
	b.Font = Enum.Font.FredokaOne; b.TextScaled = true; b.AutoButtonColor = true; b.TextColor3 = FONDO; b.BackgroundColor3 = ORO
	for k, v in pairs(props) do b[k] = v end
	b.Parent = padre; redondo(b, 14)
	local p = Instance.new("UIPadding"); p.PaddingTop = UDim.new(0, 8); p.PaddingBottom = UDim.new(0, 8); p.PaddingLeft = UDim.new(0, 10); p.PaddingRight = UDim.new(0, 10); p.Parent = b
	return b
end

-- Estado de carga de cada hoja de arte (para mostrar un respaldo si una no carga)
local estadoHojas = {} -- [id] = true (cargó) / false (falló)
local diag -- texto de diagnóstico (solo probador)

-- Respaldo: carta dibujada con texto cuando su arte no carga
local function cartaTexto(padre, info, ancho, alto)
	local t = Instance.new("Frame")
	t.Size = UDim2.new(0, ancho, 0, alto); t.BackgroundColor3 = hex(info.color); t.Parent = padre; redondo(t, 12)
	local b = Instance.new("UIStroke"); b.Thickness = 4; b.Color = hex(info.brillo); b.Parent = t
	texto(t, { Size = UDim2.new(0.9, 0, 0.1, 0), Position = UDim2.new(0.05, 0, 0.05, 0), Text = info.carta.numero or ("#" .. info.n), TextColor3 = Color3.fromRGB(30, 20, 50) })
	texto(t, { Size = UDim2.new(0.9, 0, 0.25, 0), Position = UDim2.new(0.05, 0, 0.32, 0), Text = info.nombre })
	texto(t, { Size = UDim2.new(0.9, 0, 0.1, 0), Position = UDim2.new(0.05, 0, 0.66, 0), Text = info.rarezaNombre, TextColor3 = hex(info.brillo) })
	return t
end

-- Imagen de una carta (recorte de su hoja)
local function imagenCarta(padre, clave, ancho, alto)
	local info = Sobres.info(clave)
	local a = Arte.cartas[info.n]
	if not a or estadoHojas[Arte.hojas[a[1]]] == false then
		return cartaTexto(padre, info, ancho, alto), info
	end
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.new(0, ancho, 0, alto); img.BackgroundTransparency = 1
	img.Image = Arte.hojas[a[1]]; img.ImageRectOffset = Vector2.new(a[2], a[3]); img.ImageRectSize = Vector2.new(Arte.ancho, Arte.alto)
	img.ScaleType = Enum.ScaleType.Fit
	img.Parent = padre
	if info.brillante then -- brillo holográfico que pasa por la carta
		local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = Color3.new(1, 1, 1); f.BackgroundTransparency = 0.55; f.ZIndex = img.ZIndex + 1; f.Parent = img; redondo(f, math.floor(ancho * 0.05))
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 220)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 255, 240)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 240, 120)) })
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 1) })
		g.Rotation = 35; g.Offset = Vector2.new(-1, 0); g.Parent = f
		task.spawn(function()
			while f.Parent do
				g.Offset = Vector2.new(-1, 0)
				tw(g, 1.6, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine).Completed:Wait()
				task.wait(0.8)
			end
		end)
	end
	return img, info
end

-- ===== Interfaz principal =====
local gui = Instance.new("ScreenGui")
gui.Name = "CriaturasTCG"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false -- se prende al salir de la portada
gui.Parent = jugador:WaitForChild("PlayerGui")
local escalaGui = Instance.new("UIScale"); escalaGui.Parent = gui
local function ajustarEscala()
	local v = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(900, 600)
	escalaGui.Scale = math.min(1, v.X / 900, v.Y / 640)
end
ajustarEscala()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarEscala)

local ui = require(script:WaitForChild("Interfaz")).iniciar(gui)

local function mostrarAviso(msg) ui.aviso(msg, "error") end
local globSobres, globMisiones, globLogros, globShow, globRacha
local perfilActual
local abrirElegir, elegirMostrado -- ventana «Elige tu colección» (se crea más abajo)
local abrirCS -- abre el panel del Card Show (se asigna más abajo)
local verProbabilidades -- ventana 📊 de cada sobre (entrega 8, se asigna más abajo)
local csChip -- etiqueta fija del Card Show (cuántos días faltan)
local musicaIniciada = false
local function pintarCardShow(inf, hayTemporada)
	if not csChip then
		csChip = Instance.new("TextButton"); csChip.AnchorPoint = Vector2.new(1, 0); csChip.Size = UDim2.new(0, 260, 0, 30)
		csChip.TextColor3 = Color3.new(1, 1, 1); csChip.Font = Enum.Font.FredokaOne; csChip.TextScaled = true; csChip.ZIndex = 5; csChip.AutoButtonColor = true; csChip.Parent = gui
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = csChip
		local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8); pad.PaddingTop = UDim.new(0, 4); pad.PaddingBottom = UDim.new(0, 4); pad.Parent = csChip
		csChip.Activated:Connect(function() if abrirCS then abrirCS() end end)
	end
	csChip.Position = UDim2.new(1, -12, 0, hayTemporada and 68 or 34)
	csChip.Visible = inf ~= nil
	if not inf then return end
	if inf.inscrito then
		if inf.faltan <= 0 then csChip.Text = "🎪 ¡HOY es el Card Show " .. inf.ciudad .. "! Toca para ir"; csChip.BackgroundColor3 = Color3.fromRGB(46, 160, 90)
		else csChip.Text = string.format("🎪 Card Show %s en %d día%s (día %d)", inf.ciudad, inf.faltan, inf.faltan == 1 and "" or "s", inf.dia); csChip.BackgroundColor3 = Color3.fromRGB(110, 70, 200) end
	else
		csChip.Text = string.format("📨 Invitación: Card Show %s (día %d)", inf.ciudad, inf.dia); csChip.BackgroundColor3 = Color3.fromRGB(230, 120, 40)
	end
end
local function pintarPerfil(p)
	perfilActual = p
	pintarCardShow(p.csInfo, p.temporadaNombre ~= nil)
	if not musicaIniciada then musicaIniciada = true; Musica.iniciar(p.temporadaNombre ~= nil) end
	ui.dinero("$" .. fmt(p.dinero), string.format("📒 %d/%d", p.unicas, TOTAL_SET))
	if ui.gemas then ui.gemas(p.gemas or 0) end
	if p.nivel then ui.nivel(p.nivel, p.xp, p.xpNec) end
	if globSobres and p.regalos then local n = 0; for _, v in pairs(p.regalos) do n += v end; globSobres(n) end
	if p.tutorial and not p.coleccion0 and not elegirMostrado and abrirElegir then elegirMostrado = true; task.delay(2, abrirElegir) end
	if globMisiones then globMisiones(p.misionesPend or 0) end
	if globLogros then globLogros(p.logrosPend or 0) end
	if globShow then globShow(p.cardshow and 1 or 0) end
	if globRacha then globRacha(p.rachaPend and 1 or 0) end
end

-- ===== Apertura =====
local capa = Instance.new("Frame")
capa.Size = UDim2.fromScale(1, 1); capa.BackgroundColor3 = Color3.fromRGB(8, 5, 20); capa.BackgroundTransparency = 0.08; capa.Visible = false; capa.ZIndex = 20; capa.Parent = gui
local escena = Instance.new("Frame") -- área de 900x640 centrada, para que todo escale igual
escena.Size = UDim2.new(0, 900, 0, 640); escena.Position = UDim2.new(0.5, -450, 0.5, -320); escena.BackgroundTransparency = 1; escena.ZIndex = 20; escena.Parent = capa
local titulo = texto(escena, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 18), Text = "", ZIndex = 25 })
local pista = texto(escena, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -110), Text = "", ZIndex = 25, TextColor3 = Color3.fromRGB(200, 190, 240) })
local bSaltar = boton(escena, { Size = UDim2.new(0, 130, 0, 44), Position = UDim2.new(1, -150, 0, 14), Text = "Saltar ⏭", ZIndex = 26, BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
local E = require(script:WaitForChild("Estilo"))
local bAlbum = E.boton(escena, "📒 Ver en el álbum", E.C.morado, UDim2.new(0, 230, 0, 58), UDim2.new(0.5, -240, 1, -80), 26); bAlbum.Visible = false
local bGuardar = E.boton(escena, "✓ Guardar", E.C.verde, UDim2.new(0, 230, 0, 58), UDim2.new(0.5, 10, 1, -80), 26); bGuardar.Visible = false
local bOtro = E.boton(escena, "🔁 Abrir otro", E.C.naranja, UDim2.new(0, 230, 0, 58), UDim2.new(0.5, 135, 1, -80), 26); bOtro.Visible = false
local otraApertura = nil -- { modo = "compra" | "regalo", sobre = id, escenario = bool }: qué hace «Abrir otro»
local lTotal = texto(escena, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 78), Text = "", ZIndex = 25, TextColor3 = ORO, Visible = false })

local COLORES_EXPLOSION = {
	rara = { Color3.fromRGB(110, 190, 255), Color3.fromRGB(200, 235, 255) },
	epica = { Color3.fromRGB(180, 110, 255), Color3.fromRGB(240, 200, 255) },
	leyenda = { Color3.fromRGB(255, 210, 61), Color3.fromRGB(255, 255, 200) },
	nav = { Color3.fromRGB(230, 60, 60), Color3.fromRGB(80, 220, 120) },
	arcoiris = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 210, 61), Color3.fromRGB(80, 220, 120), Color3.fromRGB(110, 190, 255), Color3.fromRGB(180, 110, 255) },
}
local function sabor(info, e)
	if info.rareza == "navidad_ilustracion" then return "arcoiris" end
	if string.sub(info.rareza, 1, 7) == "navidad" and e >= 1 then return "nav" end
	return ({ "rara", "epica", "leyenda" })[e]
end

-- Explosión: destello, rayos girando y chispas que salen disparadas
local function explotar(nombre, e)
	local cols = COLORES_EXPLOSION[nombre]; if not cols then return end
	local centro = UDim2.new(0.5, 0, 0.5, -10)
	local flash = Instance.new("Frame"); flash.Size = UDim2.fromScale(1, 1); flash.BackgroundColor3 = cols[#cols]; flash.BackgroundTransparency = 0.2; flash.ZIndex = 24; flash.Parent = capa
	tw(flash, 0.5, { BackgroundTransparency = 1 }).Completed:Connect(function() flash:Destroy() end)
	local rayos = Instance.new("Frame"); rayos.Size = UDim2.new(0, 10, 0, 10); rayos.Position = centro; rayos.AnchorPoint = Vector2.new(0.5, 0.5); rayos.BackgroundTransparency = 1; rayos.ZIndex = 21; rayos.Parent = escena
	for i = 1, 8 + e * 2 do
		local r = Instance.new("Frame"); r.AnchorPoint = Vector2.new(0.5, 1); r.Position = UDim2.fromScale(0.5, 0.5); r.Size = UDim2.new(0, 26, 0, 380)
		r.Rotation = i * 360 / (8 + e * 2); r.BackgroundColor3 = cols[(i % #cols) + 1]; r.BackgroundTransparency = 0.55; r.BorderSizePixel = 0; r.ZIndex = 21; r.Parent = rayos
		local g = Instance.new("UIGradient"); g.Rotation = 90; g.Transparency = NumberSequence.new(1, 0); g.Parent = r
		-- el rayo crece desde el centro
		local pivote = r; pivote.Size = UDim2.new(0, 26, 0, 0); tw(pivote, 0.4, { Size = UDim2.new(0, 26, 0, 380 + e * 40) }, Enum.EasingStyle.Back)
	end
	task.spawn(function()
		local t0 = os.clock()
		while rayos.Parent and os.clock() - t0 < 2.4 do rayos.Rotation += 1.2; task.wait() end
		for _, r in ipairs(rayos:GetChildren()) do tw(r, 0.4, { BackgroundTransparency = 1 }) end
		task.wait(0.45); rayos:Destroy()
	end)
	for i = 1, 18 + e * 10 do
		local c = Instance.new("Frame"); c.AnchorPoint = Vector2.new(0.5, 0.5); c.Position = centro; c.Size = UDim2.new(0, math.random(6, 14), 0, math.random(6, 14))
		c.BackgroundColor3 = cols[math.random(1, #cols)]; c.Rotation = math.random(0, 90); c.BorderSizePixel = 0; c.ZIndex = 26; c.Parent = escena
		local ang, dist = math.random() * math.pi * 2, math.random(180, 420)
		tw(c, 0.9 + math.random() * 0.4, { Position = centro + UDim2.new(0, math.cos(ang) * dist, 0, math.sin(ang) * dist), Rotation = c.Rotation + 360, BackgroundTransparency = 1 }, Enum.EasingStyle.Quart).Completed:Connect(function() c:Destroy() end)
	end
end

local function limpiar()
	for _, h in ipairs(escena:GetChildren()) do
		if h:GetAttribute("temporal") then h:Destroy() end
	end
end

local abriendo = false
local function apertura(sobreId, cartas, nuevas, escenario, god)
	limpiar(); abriendo = true
	capa.Visible = true; bAlbum.Visible = false; bGuardar.Visible = false; bOtro.Visible = false; lTotal.Visible = false; bSaltar.Visible = true
	pista.Position = UDim2.new(0, 0, 1, -26)
	local def = Sobres.datos.sobres[sobreId]
	-- En el escenario: fondo semitransparente y cámara mirando al público
	local cam = workspace.CurrentCamera
	local camAntes = nil
	capa.BackgroundTransparency = escenario and 0.55 or 0.08
	if escenario then
		local tienda = workspace:FindFirstChild("Tienda_" .. jugador.Name)
		local esc = tienda and tienda:FindFirstChild("Escenario")
		if esc then
			camAntes = cam.CameraType
			cam.CameraType = Enum.CameraType.Scriptable
			local c = esc.Position
			tw(cam, 0.8, { CFrame = CFrame.lookAt(c + Vector3.new(0, 8, 5), c + Vector3.new(0, 2.5, -7)) }, Enum.EasingStyle.Sine)
		end
	end
	local function reaccion(e) if escenario then Remotos.Show:FireServer("reaccion", e) end end
	local valorAcum = 0
	-- la más rara al final, para que haya suspenso
	local orden = {}
	for i, k in ipairs(cartas) do
		local info = Sobres.info(k)
		table.insert(orden, { clave = k, nueva = nuevas[i], e = Sobres.emocion(k), valor = info.valor, info = info })
	end
	table.sort(orden, function(a, b) if a.e ~= b.e then return a.e < b.e end return a.valor < b.valor end)

	local fase = "sobre"
	local saltar = false

	-- 1) El sobre: tócalo para abrirlo
	titulo.Text = def.nombre; pista.Text = "Toca el sobre para abrirlo ✂️"
	local sobre = Instance.new("TextButton"); sobre:SetAttribute("temporal", true)
	sobre.AnchorPoint = Vector2.new(0.5, 0.5); sobre.Position = UDim2.new(0.5, 0, 0.5, -10); sobre.Size = UDim2.new(0, 220, 0, 320)
	sobre.BackgroundColor3 = hex(def.color); sobre.Text = ""; sobre.AutoButtonColor = false; sobre.ZIndex = 22; sobre.Parent = escena; redondo(sobre, 16)
	local bs = Instance.new("UIStroke"); bs.Thickness = 5; bs.Color = Color3.new(1, 1, 1); bs.Transparency = 0.4; bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; bs.Parent = sobre
	local gs = Instance.new("UIGradient"); gs.Rotation = 90; gs.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(120, 120, 140)); gs.Parent = sobre
	texto(sobre, { Size = UDim2.new(0.85, 0, 0.16, 0), Position = UDim2.new(0.075, 0, 0.12, 0), Text = "CRIATURAS TCG", ZIndex = 23 })
	texto(sobre, { Size = UDim2.new(0.8, 0, 0.22, 0), Position = UDim2.new(0.1, 0, 0.4, 0), Text = def.corto, ZIndex = 23, TextColor3 = ORO })
	texto(sobre, { Size = UDim2.new(0.8, 0, 0.1, 0), Position = UDim2.new(0.1, 0, 0.78, 0), Text = "5 cartas", ZIndex = 23 })
	if ArteSobres[sobreId] then -- arte del sobre encima (las letras de atrás quedan de respaldo si no carga)
		sobre.Size = UDim2.new(0, 240, 0, 440)
		local im = Instance.new("ImageLabel"); im.Size = UDim2.fromScale(1, 1); im.BackgroundTransparency = 1; im.Image = ArteSobres[sobreId]; im.ScaleType = Enum.ScaleType.Fit; im.ZIndex = 24; im.Parent = sobre
		task.spawn(function()
			for _ = 1, 30 do if im.IsLoaded then break end task.wait(0.1) end
			if im.IsLoaded and sobre.Parent then sobre.BackgroundTransparency = 1; bs.Enabled = false; for _, h in ipairs(sobre:GetChildren()) do if h:IsA("TextLabel") then h.Visible = false end end end
		end)
		-- brillo metálico que pasa por el sobre
		local brillo = Instance.new("Frame"); brillo.Size = UDim2.fromScale(1, 1); brillo.BackgroundColor3 = Color3.new(1, 1, 1); brillo.BackgroundTransparency = 0.4; brillo.ZIndex = 25; brillo.Parent = im
		local gb = Instance.new("UIGradient"); gb.Rotation = 30; gb.Offset = Vector2.new(-1, 0)
		gb.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 1) }); gb.Parent = brillo
		task.spawn(function() while brillo.Parent do gb.Offset = Vector2.new(-1, 0); tw(gb, 1.4, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine).Completed:Wait(); task.wait(1) end end)
	end
	local es = Instance.new("UIScale"); es.Scale = 0.6; es.Parent = sobre
	tw(es, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)

	local abierto = Instance.new("BindableEvent")
	local function abrirSobre()
		if fase ~= "sobre" then return end
		fase = "rasgando"
		for _ = 1, 4 do
			tw(sobre, 0.05, { Rotation = 4 }); task.wait(0.05)
			tw(sobre, 0.05, { Rotation = -4 }); task.wait(0.05)
		end
		tw(sobre, 0.3, { Position = UDim2.new(0.5, 0, 1.4, 0), Rotation = 20 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.25); sobre:Destroy(); abierto:Fire()
	end
	sobre.Activated:Connect(abrirSobre)
	bSaltar.Activated:Once(function() saltar = true; if fase == "sobre" then sobre:Destroy(); abierto:Fire() end end)
	abierto.Event:Wait()
	fase = "mazo"
	if god then -- God Pack: lo anuncia antes de la primera carta (que ya es especial)
		if Musica then Musica.efecto("god") end
		local g = texto(escena, { Size = UDim2.new(0, 620, 0, 90), Position = UDim2.new(0.5, -310, 0.5, -60), Text = "✨ ¡GOD PACK! ✨", TextColor3 = ORO, ZIndex = 40 })
		g:SetAttribute("temporal", true)
		local sub = texto(escena, { Size = UDim2.new(0, 620, 0, 34), Position = UDim2.new(0.5, -310, 0.5, 34), Text = "Muy pocas veces sale: todas tus cartas son especiales", ZIndex = 40 })
		sub:SetAttribute("temporal", true)
		local sc = Instance.new("UIScale"); sc.Scale = 0.2; sc.Parent = g
		tw(sc, 0.5, { Scale = 1.15 }, Enum.EasingStyle.Back)
		task.wait(2.2)
		g:Destroy(); sub:Destroy()
		titulo.Text = "✨ GOD PACK ✨ · " .. def.nombre
	end

	-- 2) El mazo: cada carta se voltea; desliza o toca para pasar a la siguiente
	local function mostrarResumen()
		fase = "resumen"; bSaltar.Visible = false; limpiar()
		titulo.Text = "¡Esto te salió!"; pista.Text = ""
		local total = 0
		local cont = Instance.new("Frame"); cont:SetAttribute("temporal", true)
		cont.Size = UDim2.new(0, 860, 0, 260); cont.Position = UDim2.new(0.5, -430, 0, 140); cont.BackgroundTransparency = 1; cont.ZIndex = 22; cont.Parent = escena
		local l = Instance.new("UIListLayout"); l.FillDirection = Enum.FillDirection.Horizontal; l.HorizontalAlignment = Enum.HorizontalAlignment.Center; l.Padding = UDim.new(0, 12); l.Parent = cont
		for i, o in ipairs(orden) do
			total += o.valor
			local marco = Instance.new("Frame"); marco.Size = UDim2.new(0, 160, 0, 224); marco.BackgroundTransparency = 1; marco.LayoutOrder = i; marco.ZIndex = 22; marco.Parent = cont
			local img = imagenCarta(marco, o.clave, 160, 224); img.ZIndex = 22
			if i == #orden and #orden > 1 then -- la mejor del sobre
				local st = Instance.new("UIStroke"); st.Thickness = 4; st.Color = ORO; st.Parent = img
				local m = texto(marco, { Size = UDim2.new(0, 120, 0, 24), Position = UDim2.new(0.5, -60, 0, -30), Text = "⭐ MEJOR", ZIndex = 24, TextColor3 = FONDO, BackgroundTransparency = 0, BackgroundColor3 = ORO })
				redondo(m, 8)
			end
			if o.nueva then
				local s = texto(marco, { Size = UDim2.new(0, 90, 0, 26), Position = UDim2.new(0.5, -45, 1, 4), Text = "¡NUEVA!", ZIndex = 24, TextColor3 = FONDO, BackgroundTransparency = 0, BackgroundColor3 = ORO })
				redondo(s, 8)
			end
			local sc = Instance.new("UIScale"); sc.Scale = 0; sc.Parent = marco
			task.delay(0.08 * i, function() tw(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
		lTotal.Text = string.format("Valor del sobre: $%.2f", total); lTotal.Position = UDim2.new(0, 0, 0, 420); lTotal.Visible = true
		bAlbum.Visible = true; bGuardar.Visible = true
		-- «Abrir otro» del mismo sobre, sin regresar al menú
		local o = otraApertura
		local regalos = perfilActual and perfilActual.regalos or {}
		if o and o.modo == "regalo" and (regalos[o.sobre] or 0) <= 0 then o = { modo = "compra", sobre = o.sobre, escenario = o.escenario } ; otraApertura = o end
		if o then
			local d = Sobres.datos.sobres[o.sobre]
			bAlbum.Position = UDim2.new(0.5, -365, 1, -80); bGuardar.Position = UDim2.new(0.5, -115, 1, -80)
			E.pintarBoton(bOtro, o.modo == "regalo" and E.C.verde or E.C.naranja, o.modo == "regalo" and string.format("🎁 Otro gratis (%d)", regalos[o.sobre]) or ("🔁 Otro · $" .. d.costo))
			bOtro.Visible = true
		else
			bAlbum.Position = UDim2.new(0.5, -240, 1, -80); bGuardar.Position = UDim2.new(0.5, 10, 1, -80)
		end
		if escenario then Remotos.Show:FireServer("fin") end
		if camAntes then cam.CameraType = camAntes; camAntes = nil end
	end

	-- Valor del paquete arriba y bandeja con las cartas que ya salieron
	lTotal.Position = UDim2.new(0, 0, 0, 60); lTotal.Text = "Valor del paquete: $0"; lTotal.Visible = true
	local bandeja = Instance.new("Frame"); bandeja:SetAttribute("temporal", true)
	bandeja.Size = UDim2.new(0, 360, 0, 70); bandeja.Position = UDim2.new(0.5, -180, 1, -100); bandeja.BackgroundTransparency = 1; bandeja.ZIndex = 22; bandeja.Parent = escena
	local lb = Instance.new("UIListLayout"); lb.FillDirection = Enum.FillDirection.Horizontal; lb.HorizontalAlignment = Enum.HorizontalAlignment.Center; lb.Padding = UDim.new(0, 8); lb.Parent = bandeja
	for idx, o in ipairs(orden) do
		if saltar then break end
		titulo.Text = (idx == #orden and #orden > 1) and "⭐ Última carta · la mejor del sobre" or string.format("%d / %d", idx, #orden)
		pista.Text = idx < #orden and "Toca o desliza para la siguiente ➜" or "Toca para ver el resumen"
		local carta = Instance.new("ImageButton"); carta:SetAttribute("temporal", true)
		carta.AnchorPoint = Vector2.new(0.5, 0.5); carta.Position = UDim2.new(0.5, 0, 0.5, -10); carta.Size = UDim2.new(0, CW, 0, CH)
		carta.BackgroundTransparency = 1; carta.ImageTransparency = 1; carta.AutoButtonColor = false; carta.ZIndex = 22; carta.Parent = escena
		-- reverso
		local reverso = Instance.new("Frame"); reverso.Size = UDim2.fromScale(1, 1); reverso.BackgroundColor3 = Color3.fromRGB(46, 30, 96); reverso.ZIndex = 23; reverso.Parent = carta; redondo(reverso, 14)
		local rs = Instance.new("UIStroke"); rs.Thickness = 5; rs.Color = ORO; rs.Parent = reverso
		texto(reverso, { Size = UDim2.new(0.8, 0, 0.18, 0), Position = UDim2.new(0.1, 0, 0.41, 0), Text = "✦ CRIATURAS ✦", ZIndex = 24, TextColor3 = ORO })
		local escala = Instance.new("UIScale"); escala.Scale = 0.85; escala.Parent = carta
		tw(escala, 0.2, { Scale = 1 })
		task.wait(0.15)
		-- suspenso para las raras: tiembla y brilla antes de voltearse
		if o.e >= 1 and not saltar then
			local col = (COLORES_EXPLOSION[sabor(o.info, o.e)] or { ORO })[1]
			rs.Color = col
			local t0 = os.clock()
			while os.clock() - t0 < 0.55 + o.e * 0.25 and not saltar do
				carta.Rotation = math.random(-3, 3); rs.Thickness = 5 + math.random() * 6
				task.wait(0.04)
			end
			carta.Rotation = 0
		end
		-- voltear: se cierra de lado y abre mostrando la cara
		tw(carta, 0.12, { Size = UDim2.new(0, 4, 0, CH) }).Completed:Wait()
		reverso:Destroy()
		local img = imagenCarta(carta, o.clave, CW, CH); img.ZIndex = 23
		tw(carta, 0.16, { Size = UDim2.new(0, CW, 0, CH) }, Enum.EasingStyle.Back)
		if o.e >= 1 then explotar(sabor(o.info, o.e), o.e) end
		if o.nueva then
			local s = texto(carta, { Size = UDim2.new(0, 110, 0, 30), Position = UDim2.new(0.5, -55, 0, -38), Text = "¡NUEVA!", ZIndex = 25, TextColor3 = FONDO, BackgroundTransparency = 0, BackgroundColor3 = ORO })
			redondo(s, 8)
		end
		local nombre = texto(escena, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 0.5, CH / 2 - 2), Text = o.info.nombre .. " · " .. o.info.rarezaNombre, ZIndex = 25, TextColor3 = hex(o.info.brillo) })
		nombre:SetAttribute("temporal", true)
		local n1 = Sobres.unoEn(o.clave, sobreId)
		local chip
		if n1 and n1 > 1 then
			chip = texto(escena, { Size = UDim2.new(0, 150, 0, 22), Position = UDim2.new(0.5, -75, 0.5, CH / 2 + 30), Text = "1 en " .. n1 .. " cartas", ZIndex = 25, TextColor3 = FONDO, BackgroundTransparency = 0, BackgroundColor3 = hex(o.info.brillo) })
			chip:SetAttribute("temporal", true); redondo(chip, 11)
		end
		valorAcum += o.valor
		lTotal.Text = string.format("Valor del paquete: $%.2f", valorAcum)
		local ps = lTotal:FindFirstChild("Pop") or Instance.new("UIScale"); ps.Name = "Pop"; ps.Parent = lTotal; ps.Scale = 1.25; tw(ps, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		reaccion(o.e)
		-- esperar toque o deslizamiento
		local siguiente = Instance.new("BindableEvent")
		local inicioX, direccion = nil, 1
		local c1 = carta.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then inicioX = inp.Position.X end
		end)
		local c2 = UserInputService.InputEnded:Connect(function(inp)
			if inicioX and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
				direccion = (inp.Position.X - inicioX) < -20 and -1 or 1
				inicioX = nil; siguiente:Fire()
			end
		end)
		local c3 = bSaltar.Activated:Connect(function() saltar = true; siguiente:Fire() end)
		siguiente.Event:Wait()
		c1:Disconnect(); c2:Disconnect(); c3:Disconnect()
		nombre:Destroy(); if chip then chip:Destroy() end
		-- a la bandeja
		local mini = Instance.new("Frame"); mini.Size = UDim2.new(0, 50, 0, 70); mini.BackgroundTransparency = 1; mini.LayoutOrder = idx; mini.ZIndex = 22; mini.Parent = bandeja
		local im = imagenCarta(mini, o.clave, 50, 70); im.ZIndex = 22
		local msc = Instance.new("UIScale"); msc.Scale = 0; msc.Parent = mini; tw(msc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		tw(carta, 0.25, { Position = UDim2.new(0.5 + direccion * 0.9, 0, 0.5, -10), Rotation = direccion * 25 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.2); carta:Destroy()
	end
	mostrarResumen()
end
local abrirAlbumFn = nil
bAlbum.Activated:Connect(function() capa.Visible = false; limpiar(); abriendo = false; if abrirAlbumFn then abrirAlbumFn("album") end end)
-- «Guardar»: las cartas ya están en tu álbum; solo cierra y sigues jugando
bGuardar.Activated:Connect(function() capa.Visible = false; limpiar(); abriendo = false end)

local ocupado = false
local function abrir(sobreId, escenario)
	if ocupado or abriendo then return end
	ocupado = true
	local _, res = pcall(function() return Remotos.ComprarYAbrir:InvokeServer(sobreId, escenario == true) end)
	if type(res) ~= "table" then res = nil end
	ocupado = false
	if not res or not res.ok then mostrarAviso(res and res.error or "Algo falló, intenta de nuevo"); return end
	pintarPerfil(res.perfil)
	otraApertura = { modo = "compra", sobre = sobreId, escenario = escenario == true }
	if escenario then task.wait(1.2) end -- que llegue el público
	task.spawn(apertura, sobreId, res.cartas, res.nuevas, escenario, res.god)
end
local function abrirRegalo(sobreId)
	if ocupado or abriendo then return end
	ocupado = true
	local _, r = pcall(function() return Remotos.Progreso:InvokeServer("regalo", sobreId) end)
	if type(r) ~= "table" then r = nil end
	ocupado = false
	if not r or r.ok == false then mostrarAviso(r and r.error or "Algo falló"); return end
	pintarPerfil(r.perfil)
	otraApertura = { modo = "regalo", sobre = sobreId }
	task.spawn(apertura, sobreId, r.cartas, r.nuevas, false, r.god)
end
bOtro.Activated:Connect(function()
	local o = otraApertura
	if not o then return end
	capa.Visible = false; limpiar(); abriendo = false
	if o.modo == "regalo" then abrirRegalo(o.sobre) else abrir(o.sobre, o.escenario) end
end)

-- Ventana «Sobres»: abrir uno comprado, o los de regalo (niveles, misiones y recompensas diarias)
local vSobres = E.ventana(gui, "Sobres", "sobres", 460, 500, E.C.naranja)
local listaSobres = Instance.new("ScrollingFrame"); listaSobres.Size = UDim2.new(1, -28, 1, -54); listaSobres.Position = UDim2.new(0, 14, 0, 40); listaSobres.BackgroundTransparency = 1; listaSobres.BorderSizePixel = 0
listaSobres.ScrollBarThickness = 6; listaSobres.AutomaticCanvasSize = Enum.AutomaticSize.Y; listaSobres.CanvasSize = UDim2.new(); listaSobres.ZIndex = 22; listaSobres.Parent = vSobres.cuerpo
do local l = Instance.new("UIListLayout"); l.Padding = UDim.new(0, 8); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Parent = listaSobres end
local modoEscenario = false
local sobresVisibles = {}
local function filaSobre(sobreId, orden, regalo, cuantos)
	local d = Sobres.datos.sobres[sobreId]
	local f = E.fila(listaSobres, 66, 22, regalo and E.C.filaVerde or nil); f.LayoutOrder = orden
	if ArteSobres[sobreId] then
		local im = Instance.new("ImageLabel"); im.Size = UDim2.new(0, 34, 0, 62); im.Position = UDim2.new(0, 12, 0.5, -31); im.BackgroundTransparency = 1; im.Image = ArteSobres[sobreId]; im.ScaleType = Enum.ScaleType.Fit; im.ZIndex = 23; im.Parent = f
	else
		local cinta = Instance.new("Frame"); cinta.Size = UDim2.new(0, 38, 0, 52); cinta.Position = UDim2.new(0, 10, 0.5, -26); cinta.BackgroundColor3 = hex(d.color); cinta.ZIndex = 23; cinta.Parent = f; E.redondo(cinta, 8)
	end
	E.texto(f, { Size = UDim2.new(1, -252, 0, 26), Position = UDim2.new(0, 58, 0, 9), Text = (regalo and "🎁 " or "") .. "Sobre " .. d.corto, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
	local nivelMin = Sobres.desbloqueo(perfilActual, sobreId)
	local bloqueado = perfilActual ~= nil and (not nivelMin or (perfilActual.nivel or 1) < nivelMin)
	E.texto(f, { Size = UDim2.new(1, -252, 0, 18), Position = UDim2.new(0, 58, 0, 38), TextColor3 = E.C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23,
		Text = regalo and string.format("Tienes %d de regalo", cuantos) or (bloqueado and (nivelMin and ("🔒 Desde el nivel " .. nivelMin) or "🔒 Elige tu colección primero") or "5 cartas") }, "cuerpo")
	local b = E.boton(f, regalo and "Abrir gratis" or ("Abrir · $" .. d.costo), regalo and E.C.verde or (bloqueado and E.C.gris or E.C.naranja), UDim2.new(0, 130, 0, 50), UDim2.new(1, -140, 0.5, -26), 23)
	-- 📊 probabilidades de este sobre (entrega 8)
	local bp = E.boton(f, "📊", E.C.azul, UDim2.new(0, 44, 0, 44), UDim2.new(1, -192, 0.5, -23), 23)
	bp.Activated:Connect(function() if verProbabilidades then verProbabilidades(sobreId) end end)
	b.Activated:Connect(function()
		if bloqueado and not regalo then return end
		vSobres.cerrar()
		if regalo then
			abrirRegalo(sobreId)
		else
			abrir(sobreId, modoEscenario)
		end
	end)
end
local function pintarSobres()
	for _, h in ipairs(listaSobres:GetChildren()) do if h:IsA("Frame") then h:Destroy() end end
	local k = 0
	local reg = perfilActual and perfilActual.regalos or {}
	if perfilActual and perfilActual.temporadaNombre then -- aviso fijo de la temporada
		k += 1
		local f = E.fila(listaSobres, 50, 22, Color3.fromRGB(255, 232, 232)); f.LayoutOrder = k
		E.texto(f, { Size = UDim2.new(1, -20, 1, -10), Position = UDim2.new(0, 10, 0, 5), TextWrapped = true, TextColor3 = Color3.fromRGB(176, 44, 74), ZIndex = 23,
			Text = string.format("🎄 Temporada %s · quedan %d día%s · su sobre solo sale por tiempo limitado", perfilActual.temporadaNombre, perfilActual.temporadaDias or 0, (perfilActual.temporadaDias or 0) == 1 and "" or "s") }, "titulo")
	end
	if not modoEscenario then
		for _, t in ipairs(Sobres.TIPOS) do if (reg[t] or 0) > 0 then k += 1; filaSobre(t, k, true, reg[t]) end end
	end
	k += 1; filaSobre("origen", k)
	if perfilActual and perfilActual.temporada then k += 1; filaSobre(perfilActual.temporada, k) end
	k += 1; filaSobre("premium", k)
	-- Colecciones nuevas: primero la que elegiste
	local cols = table.clone(Sobres.COLECCIONES)
	local elegida = perfilActual and perfilActual.coleccion0
	table.sort(cols, function(a, b) return (a == elegida and 0 or 1) < (b == elegida and 0 or 1) end)
	for _, c in ipairs(cols) do k += 1; filaSobre(c, k) end
end
local function mostrarSobres(escenario)
	modoEscenario = escenario
	vSobres.titulo.Text = escenario and "Abrir frente a la multitud" or "Sobres"
	pintarSobres(); vSobres.abrir()
end
Remotos.Escenario.OnClientEvent:Connect(function() mostrarSobres(true) end)
-- «Tomar uno» del estante: el servidor ya abrió el sobre, aquí solo se muestra
Remotos.SobreTomado.OnClientEvent:Connect(function(tipo, cartas, nuevas, perfil, god)
	if perfil then pintarPerfil(perfil) end
	if abriendo then return end
	otraApertura = nil -- «Tomar uno» del estante no tiene «Abrir otro»
	task.spawn(apertura, tipo, cartas, nuevas, false, god)
end)

-- Precarga de las hojas de cartas (se lanza abajo, cuando ya sabemos si es probador) para que la primera apertura no salga en blanco
local function precargar()
	local ContentProvider = game:GetService("ContentProvider")
	local lista = {}
	for _, id in pairs(Arte.hojas) do table.insert(lista, id) end
	local ok, err = pcall(function()
		ContentProvider:PreloadAsync(lista, function(id, estado)
			estadoHojas[id] = (estado == Enum.AssetFetchStatus.Success)
		end)
	end)
	local bien, mal = 0, 0
	for _, v in pairs(estadoHojas) do if v then bien += 1 else mal += 1 end end
	if diag then diag.Text = string.format("Arte: %d/%d hojas cargadas%s", bien, #lista, (mal > 0 and (" · " .. mal .. " fallaron") or "") .. (ok and "" or (" · error: " .. tostring(err)))) end
end

local p = Remotos.ObtenerPerfil:InvokeServer()
if p then
	-- Portada: logo, JUGAR y novedades mientras la tienda termina de llegar; el personaje aparece al entrar
	local okP, nuevo = pcall(require(script:WaitForChild("Portada")).mostrar, p, Remotos, function(s) s.Scale = escalaGui.Scale end)
	if okP and nuevo then p = nuevo elseif not okP then
		warn("[Portada] " .. tostring(nuevo))
		local pg = jugador.PlayerGui:FindFirstChild("Portada"); if pg then pg:Destroy() end
		local bl = game:GetService("Lighting"):FindFirstChildOfClass("BlurEffect"); if bl then bl:Destroy() end
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		pcall(function() Remotos.Entrar:InvokeServer() end)
	end
	gui.Enabled = true
	perfilActual = p
	local hud = require(script:WaitForChild("HudTienda")).iniciar(gui, Remotos, pintarPerfil, ui, p)
	hud.pintar(p.tienda)
	local paquete
	abrirAlbumFn = require(script:WaitForChild("Album")).iniciar(gui, Remotos, pintarPerfil, function(items) if paquete then paquete.mostrar(items) end end)
	paquete = require(script:WaitForChild("Paquete")).iniciar(gui, E, Musica, function() abrirAlbumFn("gradeo") end)
	Remotos.PaqueteGradeo.OnClientEvent:Connect(function(items) paquete.mostrar(items) end)
	-- ===== Elige tu colección (Anime, Fútbol o Básquetbol) =====
	local vElegir = E.ventana(gui, "Elige tu colección", "album", 780, 500, E.C.morado)
	E.texto(vElegir.cuerpo, { Size = UDim2.new(1, -40, 0, 40), Position = UDim2.new(0, 20, 0, 40), TextWrapped = true, TextColor3 = E.C.tinta2, ZIndex = 23,
		Text = "Sus sobres llegan a tu tienda desde hoy y te regalamos 2. Las otras dos colecciones se desbloquean en los niveles 4 y 6." }, "cuerpo")
	for i, c in ipairs(Sobres.colecciones) do
		local x = 20 + (i - 1) * 250
		local f = E.fila(vElegir.cuerpo, 380, 22); f.Size = UDim2.new(0, 236, 0, 380); f.Position = UDim2.new(0, x, 0, 90)
		local im = Instance.new("ImageLabel"); im.Size = UDim2.new(0, 140, 0, 230); im.Position = UDim2.new(0.5, -70, 0, 10); im.BackgroundTransparency = 1; im.Image = ArteSobres[c.id] or ""; im.ScaleType = Enum.ScaleType.Fit; im.ZIndex = 23; im.Parent = f
		E.texto(f, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0, 8, 0, 246), Text = c.emoji .. " " .. c.corto, ZIndex = 23 }, "titulo")
		E.texto(f, { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.new(0, 8, 0, 274), Text = c.nombre .. " · 75 cartas", TextColor3 = E.C.tinta2, ZIndex = 23 }, "cuerpo")
		local b = E.boton(f, "Elegir", E.C.verde, UDim2.new(0, 180, 0, 52), UDim2.new(0.5, -90, 1, -66), 23)
		b.Activated:Connect(function()
			local r = Remotos.Progreso:InvokeServer("elegirColeccion", c.id)
			if not r then return end
			if r.ok == false then mostrarAviso(r.error or "Algo falló"); return end
			if r.perfil then pintarPerfil(r.perfil) end
			vElegir.cerrar()
			ui.aviso("🎁 ¡" .. c.nombre .. "! Tienes 2 sobres de regalo en 🎴 Sobres", "bien")
		end)
	end
	abrirElegir = function() if not vElegir.visible() then vElegir.abrir() end end
	if perfilActual and perfilActual.tutorial and not perfilActual.coleccion0 and not elegirMostrado then elegirMostrado = true; task.delay(2, abrirElegir) end

	local paneles = require(script:WaitForChild("Paneles")).iniciar(gui, Remotos, ui, pintarPerfil, function(cual) abrirAlbumFn(cual) end)
	local gemas = require(script:WaitForChild("Gemas")).iniciar(gui, Remotos, ui, pintarPerfil)
	verProbabilidades = gemas.probabilidades
	ui.gemas(perfilActual and perfilActual.gemas or 0, gemas.abrir)
	-- Menú simple: 6 botones grandes. Lo demás va adentro (Gradeo en el Álbum; Misiones y Logros en Progreso;
	-- La calle y el Card Show en Ciudad; empleados y muebles en Construir).
	local calle = require(script:WaitForChild("Calle")).iniciar(gui, Remotos, ui, pintarPerfil, imagenCarta, Sobres)
	local cs = require(script:WaitForChild("CardShow")).iniciar(gui, Remotos, ui, pintarPerfil, imagenCarta, Sobres)
	local abrirProgreso, globTarjetaProg = ui.centro("Progreso", "misiones", E.C.verde, {
		{ "misiones", "Misiones", "3 al día · se renuevan a las 6 PM", paneles.misiones },
		{ "logros", "Logros", "Medallas de bronce, plata y oro", paneles.logros },
		{ "regalo", "Recompensa diaria", "Entra todos los días y sube tu racha", paneles.racha },
		{ "logros", "Reseñas", "Tu calificación y qué mejorar", paneles.resenas },
		{ "nivel", "Habilidades", "Mejoras por colección y clientes regulares", paneles.habilidades },
	})
	local abrirCiudad, globTarjetaCiudad = ui.centro("Ciudad", "calle", E.C.morado, {
		{ "calle", "La calle", "Visita a otros jugadores, intercambia y arma tu mazo", calle.calle },
		{ "duelo", "Duelos", "Juega una práctica contra la compu", function() calle.practica() end },
		{ "cardshow", "Card Show", "Ferias de cartas en otras ciudades", cs.abrir },
	})
	hud.abrirPersonal = paneles.personal
	hud.abrirTorneo = paneles.torneo
	ui.icono("tienda", "Tienda", nil, hud.abrirPedidos)
	ui.icono("album", "Álbum", nil, function() abrirAlbumFn("album") end)
	ui.icono("gradeo", "Gradeo", nil, function() abrirAlbumFn("gradeo") end)
	ui.icono("construir", "Construir", nil, paneles.construir)
	globSobres = ui.icono("sobres", "Sobres", nil, function() if vSobres.visible() then vSobres.cerrar() else mostrarSobres(false) end end, "der")
	local globProg = ui.icono("misiones", "Progreso", nil, abrirProgreso, "der")
	local globCiudad = ui.icono("calle", "Ciudad", nil, abrirCiudad, "der")
	ui.icono("gemas", "Gemas", nil, gemas.abrir, "der")
	local nMis, nLog, nRacha = 0, 0, 0
	local function sumaProg() globProg(nMis + nLog + nRacha); globTarjetaProg(1, nMis); globTarjetaProg(2, nLog); globTarjetaProg(3, nRacha) end
	globMisiones = function(n) nMis = n; sumaProg() end
	globLogros = function(n) nLog = n; sumaProg() end
	globRacha = function(n) nRacha = n; sumaProg() end
	globShow = function(n) globCiudad(n); globTarjetaCiudad(3, n) end
	abrirCS = cs.abrir
	hud.abrirCardShow = cs.abrir
	-- botón para silenciar la música
	local bMus = Instance.new("TextButton"); bMus.AnchorPoint = Vector2.new(1, 0); bMus.Size = UDim2.new(0, 34, 0, 30); bMus.Position = UDim2.new(1, -278, 0, 34)
	bMus.BackgroundColor3 = Color3.fromRGB(60, 48, 110); bMus.TextColor3 = Color3.new(1, 1, 1); bMus.Text = "⚙️"; bMus.TextScaled = true; bMus.Font = Enum.Font.FredokaOne; bMus.ZIndex = 5; bMus.Parent = gui
	E.redondo(bMus, 10)
	-- ⚙️ Ajustes: volumen de música y efectos (antes este botón solo silenciaba)
	bMus.Activated:Connect(function() paneles.ajustes() end)
	paneles.cargarAjustes(p.ajustes)
	Remotos.AbrirMenu.OnClientEvent:Connect(function(cual)
		if abriendo then return end
		if cual == "racha" then paneles.racha() elseif cual == "cardshow" then cs.abrir() elseif cual == "resenas" then paneles.resenas() else abrirAlbumFn(cual) end
	end)
	Remotos.SubioNivel.OnClientEvent:Connect(paneles.subioNivel)
	Remotos.Explicar.OnClientEvent:Connect(paneles.explicar)
	pintarPerfil(p)
	if p.temporadaNombre then -- etiqueta fija arriba a la derecha mientras dura la temporada
		local chip = Instance.new("TextLabel"); chip.AnchorPoint = Vector2.new(1, 0); chip.Size = UDim2.new(0, 230, 0, 30); chip.Position = UDim2.new(1, -12, 0, 34)
		chip.BackgroundColor3 = Color3.fromRGB(200, 40, 60); chip.TextColor3 = Color3.new(1, 1, 1); chip.Font = Enum.Font.FredokaOne; chip.TextScaled = true; chip.ZIndex = 5; chip.Parent = gui
		chip.Text = string.format("🎄 %s · quedan %d días", p.temporadaNombre, p.temporadaDias or 0); E.redondo(chip, 10)
		local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8); pad.PaddingTop = UDim.new(0, 4); pad.PaddingBottom = UDim.new(0, 4); pad.Parent = chip
	end
	if p.temporadaNombre then -- temporada activa (web: aviso de Navidad al entrar)
		task.delay(3, function() ui.aviso(string.format("🎄 ¡Temporada %s! Sobre de temporada con cartas que solo salen ahora · quedan %d días", p.temporadaNombre, p.temporadaDias or 0), "bien") end)
	end
	if p.probador then -- botón y diagnóstico solo para pruebas: aparecen únicamente al dueño del juego
		diag = texto(gui, { AnchorPoint = Vector2.new(1, 0), Size = UDim2.new(0, 200, 0, 14), Position = UDim2.new(1, -12, 0, 14), Text = "Arte: cargando…", TextColor3 = Color3.fromRGB(61, 220, 151), TextXAlignment = Enum.TextXAlignment.Right })
		-- un solo botón de pruebas con sus opciones adentro
		local function prueba(que) return function() local r = Remotos.DineroPrueba:InvokeServer(que); if r then pintarPerfil(r) end end end
		local abrirPruebas = ui.centro("Pruebas", "prueba", E.C.naranja, {
			{ "dinero", "+$100 +XP", "Dinero y experiencia para probar", prueba(nil) },
			{ "sobres", "God Pack", "El siguiente sobre que abras sale God Pack", prueba("god") },
			{ "gradeo", "Gradeo ya", "Lo que está en gradeo regresa en su paquete", prueba("gradeo") },
			{ "gradeo", "Gradeo 10/10", "Prende o apaga: lo que regrese sale 10/10 (para ver el festejo)", prueba("gradeo10") },
			{ "album", "Mítica Arte", "Te da una suelta ($400) y una ya gradeada 10/10 ($2,000)", prueba("mitica") },
			{ "calle", "Modo video", "Esconde los menús para grabar. Regresan al tocar el punto rojo de abajo", function()
				local StarterGui = game:GetService("StarterGui")
				local ocultos = {}
				for _, h in ipairs(gui:GetChildren()) do
					-- solo lo que está siempre en pantalla; las ventanas (abrir sobre, álbum…) siguen funcionando
					if h:IsA("GuiObject") and h.Visible and not (h.Size.X.Scale >= 1 and h.Size.Y.Scale >= 1) then h.Visible = false; table.insert(ocultos, h) end
				end
				pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
				local punto = Instance.new("TextButton"); punto.Name = "SalirVideo"; punto.Text = ""; punto.Size = UDim2.new(0, 26, 0, 26); punto.Position = UDim2.new(0, 14, 1, -40); punto.BackgroundColor3 = Color3.fromRGB(230, 50, 60); punto.BackgroundTransparency = 0.65; punto.ZIndex = 90; punto.Parent = gui
				E.redondo(punto, 13)
				punto.Activated:Connect(function()
					for _, h in ipairs(ocultos) do if h.Parent then h.Visible = true end end
					pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
					punto:Destroy()
				end)
			end },
			{ "gemas", "+500 gemas", "Gemas de prueba para la tienda 💠 (sin gastar Robux)", prueba("gemas") },
			{ "calle", "Diagnóstico", "Cómo cargó la ciudad (para mandar captura)", function()
				local vD = E.ventana(gui, "Diagnóstico", nil, 520, 420, E.C.azul)
				local lbl = E.texto(vD.cuerpo, { Size = UDim2.new(1, -30, 1, -60), Position = UDim2.new(0, 15, 0, 45), Text = "Preguntando al servidor…", TextScaled = false, TextSize = 18, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 25 }, "cuerpo")
				vD.alCerrar = function() vD.velo:Destroy() end
				vD.abrir()
				local okD, d = pcall(function() return Remotos.Diagnostico:InvokeServer() end)
				local mundoC = workspace:FindFirstChild("Mundo")
				local lineas = {}
				if okD and d then
					table.insert(lineas, string.format("Servidor · ciudad activa: %s · streaming: %s · jugadores: %d · tu lote: %s", tostring(d.activa), tostring(d.streaming), d.jugadores or 0, tostring(d.lote)))
					table.insert(lineas, string.format("Servidor · terminada: %s · tardó: %s s · lotes armados: %d · piezas: %d (ahora %d)", tostring(d.terminada), d.segundos and string.format("%.1f", d.segundos) or "?", d.lotes or 0, d.piezas or 0, d.ahora or 0))
					table.insert(lineas, "Servidor · locales disponibles en lotes: " .. (#(d.vacios or {}) > 0 and table.concat(d.vacios, ", ") or "ninguno"))
					table.insert(lineas, "Servidor · errores: " .. (#(d.errores or {}) > 0 and table.concat(d.errores, " | ") or "ninguno"))
				else
					table.insert(lineas, "No respondió el servidor: " .. tostring(d))
				end
				table.insert(lineas, string.format("Tu celular · ciudad: %s · piezas recibidas: %d · listo: %s", tostring(mundoC ~= nil), mundoC and #mundoC:GetDescendants() or 0, tostring(mundoC and mundoC:GetAttribute("Listo"))))
				local Portada = require(script:WaitForChild("Portada"))
				table.insert(lineas, "Tu celular · la portada tardó en dejarte jugar: " .. tostring(Portada.segundosCarga or "?") .. " s")
				lbl.Text = table.concat(lineas, "\n\n")
			end },
		})
		ui.icono("prueba", "Pruebas", nil, abrirPruebas, "der", true)
	end
else
	gui.Enabled = true
	mostrarAviso("No se pudo cargar tu partida")
end
task.spawn(precargar)
