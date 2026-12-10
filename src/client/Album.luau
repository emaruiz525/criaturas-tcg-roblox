--!nocheck
-- Álbum tipo carpeta a pantalla completa, con zoom de carta, gradeo, mesa de sueltas y vitrina.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Sobres = require(Compartido:WaitForChild("Sobres"))
local Arte = require(Compartido:WaitForChild("Datos"):WaitForChild("ArteCartas"))

local Album = {}

local ORO = Color3.fromRGB(255, 210, 61)
local FONDO = Color3.fromRGB(27, 21, 56)
local CARPETA = Color3.fromRGB(46, 30, 96)
local VERDE = Color3.fromRGB(61, 220, 151)
local ROJO = Color3.fromRGB(255, 122, 122)
local MORADO = Color3.fromRGB(176, 108, 255)
local TOTAL_SET = 206
local POR_PAGINA = 9

local function hex(h) return Color3.fromHex((string.gsub(h, "#", ""))) end
local function redondo(o, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = o end
local function texto(padre, props)
	local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.new(1, 1, 1); t.TextScaled = true; t.ZIndex = 51
	for k, v in pairs(props) do t[k] = v end
	t.Parent = padre; return t
end
local function boton(padre, props)
	local b = Instance.new("TextButton"); b.Font = Enum.Font.FredokaOne; b.TextScaled = true; b.TextColor3 = FONDO; b.BackgroundColor3 = ORO; b.ZIndex = 52
	for k, v in pairs(props) do b[k] = v end
	b.Parent = padre; redondo(b, 10)
	local p = Instance.new("UIPadding"); p.PaddingTop = UDim.new(0, 5); p.PaddingBottom = UDim.new(0, 5); p.PaddingLeft = UDim.new(0, 6); p.PaddingRight = UDim.new(0, 6); p.Parent = b
	return b
end
local function arte(padre, clave, ancho, alto, z)
	local info = Sobres.info(clave)
	local a = Arte.cartas[info.n]
	local img = Instance.new("ImageLabel"); img.Size = UDim2.new(0, ancho, 0, alto); img.BackgroundTransparency = 1; img.ZIndex = z or 52
	if a then img.Image = Arte.hojas[a[1]]; img.ImageRectOffset = Vector2.new(a[2], a[3]); img.ImageRectSize = Vector2.new(Arte.ancho, Arte.alto) end
	img.Parent = padre
	return img, info
end
local function mmss(s) return string.format("%d:%02d", math.floor(s / 60), s % 60) end

function Album.iniciar(gui, Remotos, pintarPerfil)
	local estado = nil
	local vista, filtro, pagina = "album", "todas", 1

	local capa = Instance.new("Frame"); capa.Size = UDim2.fromScale(1, 1); capa.BackgroundColor3 = Color3.fromRGB(8, 5, 20); capa.BackgroundTransparency = 0.05; capa.Visible = false; capa.ZIndex = 50; capa.Parent = gui
	local escena = Instance.new("Frame"); escena.Size = UDim2.new(0, 900, 0, 640); escena.Position = UDim2.new(0.5, -450, 0.5, -320); escena.BackgroundTransparency = 1; escena.ZIndex = 50; escena.Parent = capa

	local titulo = texto(escena, { Size = UDim2.new(0, 300, 0, 34), Position = UDim2.new(0, 10, 0, 8), Text = "📒 Álbum", TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left })
	local tabAlbum = boton(escena, { Size = UDim2.new(0, 120, 0, 38), Position = UDim2.new(0, 320, 0, 6), Text = "Álbum" })
	local tabGradeo = boton(escena, { Size = UDim2.new(0, 190, 0, 38), Position = UDim2.new(0, 448, 0, 6), Text = "🏅 Gradeo y venta" })
	local cerrar = boton(escena, { Size = UDim2.new(0, 44, 0, 38), Position = UDim2.new(1, -54, 0, 6), Text = "X", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
	local aviso = texto(escena, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -26), Text = "", TextColor3 = ROJO, ZIndex = 60 })

	local cuerpo = Instance.new("Frame"); cuerpo.Size = UDim2.new(1, 0, 1, -80); cuerpo.Position = UDim2.new(0, 0, 0, 52); cuerpo.BackgroundTransparency = 1; cuerpo.ZIndex = 50; cuerpo.Parent = escena

	local function avisar(msg) aviso.Text = msg; task.delay(2.5, function() if aviso.Text == msg then aviso.Text = "" end end) end

	local function accion(nombre, a, b)
		local r = Remotos.Coleccion:InvokeServer(nombre, a, b)
		if not r then return nil end
		estado = r.estado
		if r.perfil then pintarPerfil(r.perfil) end
		if not r.ok and r.error then avisar("⚠️ " .. r.error) end
		return r
	end

	local function cuenta(n)
		local c = estado.coleccion
		return (c[tostring(n)] or 0), (c[tostring(n) .. "*"] or 0)
	end

	local pintar -- adelante

	-- ===== Zoom de una carta =====
	local zoom = Instance.new("Frame"); zoom.Size = UDim2.fromScale(1, 1); zoom.BackgroundColor3 = Color3.new(0, 0, 0); zoom.BackgroundTransparency = 0.25; zoom.Visible = false; zoom.ZIndex = 55; zoom.Parent = capa
	local zEsc = Instance.new("Frame"); zEsc.Size = UDim2.new(0, 900, 0, 640); zEsc.Position = UDim2.new(0.5, -450, 0.5, -320); zEsc.BackgroundTransparency = 1; zEsc.ZIndex = 55; zEsc.Parent = zoom
	local function abrirZoom(n)
		for _, h in ipairs(zEsc:GetChildren()) do h:Destroy() end
		zoom.Visible = true
		local normal, brill = cuenta(n)
		local clave = normal > 0 and tostring(n) or (tostring(n) .. "*")
		local img, info = arte(zEsc, clave, 280, 392, 56)
		img.Position = UDim2.new(0, 90, 0, 110)
		local x = 410
		texto(zEsc, { Size = UDim2.new(0, 440, 0, 44), Position = UDim2.new(0, x, 0, 116), Text = info.carta.nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 56 })
		texto(zEsc, { Size = UDim2.new(0, 440, 0, 26), Position = UDim2.new(0, x, 0, 162), Text = info.rarezaNombre .. " · " .. (info.carta.numero or ""), TextColor3 = hex(info.brillo), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 56 })
		texto(zEsc, { Size = UDim2.new(0, 440, 0, 26), Position = UDim2.new(0, x, 0, 194), Text = string.format("Tienes ×%d%s · Valor $%.2f", normal, brill > 0 and ("  (✦ brillante ×" .. brill .. ")") or "", Sobres.info(tostring(n)).valor), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 56 })
		local bG = boton(zEsc, { Size = UDim2.new(0, 300, 0, 50), Position = UDim2.new(0, x, 0, 240), Text = string.format("🏅 Gradear · $%d · 1 min", estado.costoGradeo or 8), ZIndex = 56 })
		bG.Activated:Connect(function()
			local r = accion("gradear", clave)
			if r and r.ok then zoom.Visible = false; vista = "gradeo"; pintar() end
		end)
		texto(zEsc, { Size = UDim2.new(0, 440, 0, 24), Position = UDim2.new(0, x, 0, 306), Text = "🏷️ Ponerla en la mesa de sueltas:", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 56 })
		local valor = Sobres.info(clave).valor
		local opciones = { { 0.8, "Barato" }, { 1, "Justo" }, { 1.3, "Caro" } }
		for i, o in ipairs(opciones) do
			local precio = math.max(1, math.floor(valor * o[1] + 0.5))
			local prob = math.clamp((1.6 - precio / math.max(valor, 0.01)) / 0.7, 0, 1)
			local b = boton(zEsc, { Size = UDim2.new(0, 140, 0, 64), Position = UDim2.new(0, x + (i - 1) * 150, 0, 336), ZIndex = 56,
				Text = string.format("%s $%d\nse vende %d%%", o[2], precio, math.floor(prob * 100 + 0.5)), BackgroundColor3 = prob >= 0.5 and VERDE or (prob > 0 and ORO or ROJO) })
			b.Activated:Connect(function()
				local r = accion("mesa", clave, o[1])
				if r and r.ok then zoom.Visible = false; avisar("✅ Carta en la mesa a $" .. precio); pintar() end
			end)
		end
		texto(zEsc, { Size = UDim2.new(0, 440, 0, 40), Position = UDim2.new(0, x, 0, 410), Text = "Las cartas baratas como las comunes valen centavos: casi no se venden sueltas. Las raras y mejores, sí.", TextScaled = false, TextSize = 16, TextWrapped = true, TextColor3 = Color3.fromRGB(200, 190, 240), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 56 })
		local volver = boton(zEsc, { Size = UDim2.new(0, 180, 0, 46), Position = UDim2.new(0, x, 0, 470), Text = "⬅ Volver", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1), ZIndex = 56 })
		volver.Activated:Connect(function() zoom.Visible = false end)
		if normal + brill == 0 then bG.Visible = false end
	end

	-- ===== Vista: la carpeta =====
	local function listaFiltrada()
		local lista = {}
		for n = 1, TOTAL_SET do
			local a, b = cuenta(n)
			local tengo = a + b > 0
			if filtro == "todas" or (filtro == "tengo" and tengo) or (filtro == "faltan" and not tengo) then table.insert(lista, n) end
		end
		return lista
	end

	local function pintarAlbum()
		local lista = listaFiltrada()
		local paginas = math.max(1, math.ceil(#lista / POR_PAGINA))
		if pagina > paginas then pagina = paginas end
		local filtros = { { "todas", "Todas" }, { "tengo", "Tengo" }, { "faltan", "Me faltan" } }
		for i, f in ipairs(filtros) do
			local b = boton(cuerpo, { Size = UDim2.new(0, 120, 0, 32), Position = UDim2.new(0, 10 + (i - 1) * 128, 0, 0), Text = f[2], BackgroundColor3 = filtro == f[1] and ORO or Color3.fromRGB(60, 48, 110), TextColor3 = filtro == f[1] and FONDO or Color3.new(1, 1, 1) })
			b.Activated:Connect(function() filtro = f[1]; pagina = 1; pintar() end)
		end
		-- Dos páginas de la carpeta lado a lado (3 × 3 cada una)
		local CW, CH, G = 104, 146, 8
		for lado = 0, 1 do
			local hoja = Instance.new("Frame"); hoja.Size = UDim2.new(0, 3 * CW + 4 * G, 0, 3 * CH + 4 * G); hoja.Position = UDim2.new(0, 70 + lado * (3 * CW + 4 * G + 16), 0, 42)
			hoja.BackgroundColor3 = CARPETA; hoja.ZIndex = 51; hoja.Parent = cuerpo; redondo(hoja, 14)
			for s = 1, POR_PAGINA do
				local idx = (pagina - 1) * POR_PAGINA + s + lado * 0
				local pos = ((pagina - 1) * 2 + lado) * POR_PAGINA + s
				local n = lista[pos]
				local col, fil = (s - 1) % 3, math.floor((s - 1) / 3)
				local hueco = Instance.new("TextButton"); hueco.Size = UDim2.new(0, CW, 0, CH); hueco.Position = UDim2.new(0, G + col * (CW + G), 0, G + fil * (CH + G))
				hueco.BackgroundColor3 = Color3.fromRGB(20, 14, 44); hueco.Text = ""; hueco.AutoButtonColor = false; hueco.ZIndex = 52; hueco.Parent = hoja; redondo(hueco, 8)
				if n then
					local a, b = cuenta(n)
					if a + b > 0 then
						local img = arte(hueco, a > 0 and tostring(n) or (tostring(n) .. "*"), CW, CH, 53)
						if a + b > 1 then local x = texto(hueco, { Size = UDim2.new(0, 34, 0, 20), Position = UDim2.new(1, -36, 1, -22), Text = "×" .. (a + b), BackgroundTransparency = 0, BackgroundColor3 = ORO, TextColor3 = FONDO, ZIndex = 54 }); redondo(x, 6) end
						if b > 0 then texto(hueco, { Size = UDim2.new(0, 24, 0, 22), Position = UDim2.new(0, 2, 1, -24), Text = "✦", TextColor3 = Color3.fromRGB(150, 240, 255), ZIndex = 54 }) end
						hueco.Activated:Connect(function() abrirZoom(n) end)
					else
						local info = Sobres.info(tostring(n))
						texto(hueco, { Size = UDim2.new(0.8, 0, 0.2, 0), Position = UDim2.new(0.1, 0, 0.32, 0), Text = string.format("%03d", n), TextColor3 = Color3.fromRGB(90, 80, 140), ZIndex = 53 })
						texto(hueco, { Size = UDim2.new(0.8, 0, 0.12, 0), Position = UDim2.new(0.1, 0, 0.56, 0), Text = info.rarezaNombre, TextColor3 = Color3.fromRGB(90, 80, 140), ZIndex = 53 })
					end
				else
					hueco.BackgroundTransparency = 0.6
				end
				local _ = idx
			end
		end
		local hojas = math.max(1, math.ceil(#lista / (POR_PAGINA * 2)))
		local ant = boton(cuerpo, { Size = UDim2.new(0, 50, 0, 80), Position = UDim2.new(0, 10, 0, 230), Text = "◀", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
		local sig = boton(cuerpo, { Size = UDim2.new(0, 50, 0, 80), Position = UDim2.new(1, -60, 0, 230), Text = "▶", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
		ant.Activated:Connect(function() if pagina > 1 then pagina -= 1; pintar() end end)
		sig.Activated:Connect(function() if pagina < hojas then pagina += 1; pintar() end end)
		texto(cuerpo, { Size = UDim2.new(0, 400, 0, 26), Position = UDim2.new(0.5, -200, 0, 528), Text = string.format("Hoja %d de %d · %d cartas", pagina, hojas, #lista), TextColor3 = Color3.fromRGB(200, 190, 240) })
	end

	-- ===== Vista: gradeo, gradeadas, mesa =====
	local function pintarGradeo()
		local scroll = Instance.new("ScrollingFrame"); scroll.Size = UDim2.new(1, -20, 1, -10); scroll.Position = UDim2.new(0, 10, 0, 0); scroll.BackgroundTransparency = 1
		scroll.ScrollBarThickness = 8; scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; scroll.CanvasSize = UDim2.new(); scroll.ZIndex = 51; scroll.Parent = cuerpo
		local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 8); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Parent = scroll
		local orden = 0
		local function seccion(t) orden += 1; texto(scroll, { Size = UDim2.new(1, 0, 0, 30), Text = t, TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = orden }) end
		local function fila()
			orden += 1
			local f = Instance.new("Frame"); f.Size = UDim2.new(1, -12, 0, 76); f.BackgroundColor3 = CARPETA; f.LayoutOrder = orden; f.ZIndex = 51; f.Parent = scroll; redondo(f, 12)
			return f
		end
		seccion("⏳ Gradeándose (máximo 3)")
		if #estado.gradeando == 0 then orden += 1; texto(scroll, { Size = UDim2.new(1, 0, 0, 24), Text = "Nada por ahora. Abre una carta del álbum y toca «Gradear».", TextColor3 = Color3.fromRGB(200, 190, 240), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = orden }) end
		for i, g in ipairs(estado.gradeando) do
			local f = fila()
			local img = arte(f, g.clave, 48, 67, 52); img.Position = UDim2.new(0, 8, 0, 4)
			texto(f, { Size = UDim2.new(0, 400, 0, 30), Position = UDim2.new(0, 70, 0, 8), Text = Sobres.info(g.clave).nombre, TextXAlignment = Enum.TextXAlignment.Left })
			local lt = texto(f, { Size = UDim2.new(0, 300, 0, 24), Position = UDim2.new(0, 70, 0, 42), Text = "", TextColor3 = Color3.fromRGB(200, 190, 240), TextXAlignment = Enum.TextXAlignment.Left })
			local b = boton(f, { Size = UDim2.new(0, 170, 0, 50), Position = UDim2.new(1, -180, 0, 13), Text = "Recoger", BackgroundColor3 = VERDE })
			local fin = os.clock() + g.restante
			task.spawn(function()
				while lt.Parent do
					local r = math.max(0, math.ceil(fin - os.clock()))
					lt.Text = r > 0 and ("Lista en " .. mmss(r)) or "¡Lista! Recógela"
					b.Visible = r <= 0
					task.wait(0.5)
				end
			end)
			b.Activated:Connect(function()
				local r = accion("recoger", i)
				if r and r.ok and r.nueva then avisar("⭐ ¡Calificación " .. r.nueva.nota .. "! " .. Sobres.info(r.nueva.clave).nombre); pintar() end
			end)
		end
		seccion("⭐ Gradeadas · la vitrina muestra hasta 6 y los coleccionistas las compran")
		if #estado.gradeadas == 0 then orden += 1; texto(scroll, { Size = UDim2.new(1, 0, 0, 24), Text = "Todavía no tienes cartas gradeadas.", TextColor3 = Color3.fromRGB(200, 190, 240), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = orden }) end
		local mult = { [6] = 1, [7] = 1.2, [8] = 1.6, [9] = 2.5, [10] = 5 }
		for _, g in ipairs(estado.gradeadas) do
			local f = fila()
			local img = arte(f, g.clave, 48, 67, 52); img.Position = UDim2.new(0, 8, 0, 4)
			local enVit = table.find(estado.vitrina, g.id) ~= nil
			texto(f, { Size = UDim2.new(0, 420, 0, 30), Position = UDim2.new(0, 70, 0, 8), Text = Sobres.info(g.clave).nombre .. "  ⭐" .. g.nota, TextXAlignment = Enum.TextXAlignment.Left })
			texto(f, { Size = UDim2.new(0, 420, 0, 24), Position = UDim2.new(0, 70, 0, 42), Text = string.format("Vale $%d%s", math.max(1, math.floor(Sobres.info(g.clave).valor * (mult[g.nota] or 1) + 0.5)), enVit and " · en la vitrina" or ""), TextColor3 = enVit and VERDE or Color3.fromRGB(200, 190, 240), TextXAlignment = Enum.TextXAlignment.Left })
			local b = boton(f, { Size = UDim2.new(0, 190, 0, 50), Position = UDim2.new(1, -200, 0, 13), Text = enVit and "Quitar de vitrina" or "🖼️ A la vitrina", BackgroundColor3 = enVit and Color3.fromRGB(60, 48, 110) or MORADO, TextColor3 = Color3.new(1, 1, 1) })
			b.Activated:Connect(function()
				local r = accion(enVit and "quitarVitrina" or "vitrina", g.id)
				if r and r.ok then pintar() end
			end)
		end
		seccion("🏷️ En la mesa de sueltas (máximo 8)")
		if #estado.mesa == 0 then orden += 1; texto(scroll, { Size = UDim2.new(1, 0, 0, 24), Text = "La mesa está vacía. Abre una carta del álbum y elige un precio.", TextColor3 = Color3.fromRGB(200, 190, 240), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = orden }) end
		for i, m in ipairs(estado.mesa) do
			local f = fila()
			local img = arte(f, m.clave, 48, 67, 52); img.Position = UDim2.new(0, 8, 0, 4)
			texto(f, { Size = UDim2.new(0, 420, 0, 30), Position = UDim2.new(0, 70, 0, 8), Text = Sobres.info(m.clave).nombre, TextXAlignment = Enum.TextXAlignment.Left })
			texto(f, { Size = UDim2.new(0, 420, 0, 24), Position = UDim2.new(0, 70, 0, 42), Text = "A la venta en $" .. m.precio, TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left })
			local b = boton(f, { Size = UDim2.new(0, 190, 0, 50), Position = UDim2.new(1, -200, 0, 13), Text = "Quitar de la mesa", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
			b.Activated:Connect(function()
				local r = accion("quitarMesa", i)
				if r and r.ok then pintar() end
			end)
		end
	end

	pintar = function()
		for _, h in ipairs(cuerpo:GetChildren()) do h:Destroy() end
		local unicas = 0
		for n = 1, TOTAL_SET do local a, b = cuenta(n); if a + b > 0 then unicas += 1 end end
		titulo.Text = string.format("📒 Álbum · %d / %d", unicas, TOTAL_SET)
		tabAlbum.BackgroundColor3 = vista == "album" and ORO or Color3.fromRGB(60, 48, 110); tabAlbum.TextColor3 = vista == "album" and FONDO or Color3.new(1, 1, 1)
		tabGradeo.BackgroundColor3 = vista == "gradeo" and ORO or Color3.fromRGB(60, 48, 110); tabGradeo.TextColor3 = vista == "gradeo" and FONDO or Color3.new(1, 1, 1)
		if vista == "album" then pintarAlbum() else pintarGradeo() end
	end

	tabAlbum.Activated:Connect(function() vista = "album"; pintar() end)
	tabGradeo.Activated:Connect(function() vista = "gradeo"; accion("ver"); pintar() end)
	cerrar.Activated:Connect(function() capa.Visible = false; zoom.Visible = false end)

	local function abrir(enVista)
		if accion("ver") then
			vista = enVista or vista
			capa.Visible = true
			local esc = Instance.new("UIScale"); esc.Scale = 0.9; esc.Parent = escena
			TweenService:Create(esc, TweenInfo.new(0.18), { Scale = 1 }):Play()
			task.delay(0.2, function() esc:Destroy() end)
			pintar()
		end
	end
	return abrir
end

return Album
