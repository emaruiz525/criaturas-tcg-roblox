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
local function fmt(v) v = math.floor(v * 100 + 0.5) / 100; if math.abs(v - math.floor(v)) < 0.001 then return tostring(math.floor(v)) end return string.format("%.2f", v) end
local ELEMENTOS = { { "fuego", "🔥" }, { "agua", "💧" }, { "tierra", "🌿" }, { "aire", "🌪️" }, { "sombra", "🌑" }, { "luz", "✨" } }
-- Listas de cartas por colección (Set Origen 1–206 y Navidad 1001–1045), en orden
local LISTAS = { origen = {}, navidad = {} }
local COLECS = { { "origen", "Set Origen" }, { "navidad", "🎄 Navidad" } }
for _, c in ipairs(Sobres.colecciones) do
	LISTAS[c.id] = {}
	for n = c.desde, c.hasta do if Sobres.cartas[n] then table.insert(LISTAS[c.id], n) end end
	table.insert(COLECS, { c.id, c.emoji .. " " .. c.corto })
end
local valorQueTengo -- adelante
local function nombreColec(id) for _, c in ipairs(COLECS) do if c[1] == id then return c[2] end end return id end
for n = 1, 206 do if Sobres.cartas[n] then table.insert(LISTAS.origen, n) end end
for n = 1001, 1100 do if Sobres.cartas[n] then table.insert(LISTAS.navidad, n) end end

function Album.iniciar(gui, Remotos, pintarPerfil, mostrarPaquete)
	local estado = nil
	local vista, filtro, pagina, colec, elem = "album", "todas", 1, "origen", nil
	-- Gradeo: sub-pantalla ("envios", "armar", "elegir", "gradeadas", "vitrina", "coleccion", "mesa"), página, ficha abierta, servicio y filtro
	local sub, pagG, fichaG, servicio, colecG = "envios", 1, nil, "eco", "todas"
	local ordenPor = "numero" -- "numero" o "precio" (de la más cara a la más barata)

	local capa = Instance.new("Frame"); capa.Size = UDim2.fromScale(1, 1); capa.BackgroundColor3 = Color3.fromRGB(8, 5, 20); capa.BackgroundTransparency = 0.05; capa.Visible = false; capa.ZIndex = 50; capa.Parent = gui
	local escena = Instance.new("Frame"); escena.Size = UDim2.new(0, 900, 0, 640); escena.Position = UDim2.new(0.5, -450, 0.5, -320); escena.BackgroundTransparency = 1; escena.ZIndex = 50; escena.Parent = capa

	local titulo = texto(escena, { Size = UDim2.new(0, 240, 0, 34), Position = UDim2.new(0, 74, 0, 8), Text = "📒 Álbum", TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left })
	local tabAlbum = boton(escena, { Size = UDim2.new(0, 120, 0, 38), Position = UDim2.new(0, 320, 0, 6), Text = "Álbum" })
	local tabGradeo = boton(escena, { Size = UDim2.new(0, 190, 0, 38), Position = UDim2.new(0, 448, 0, 6), Text = "🏅 Gradeo" })
	local cerrar = boton(escena, { Size = UDim2.new(0, 44, 0, 38), Position = UDim2.new(1, -54, 0, 6), Text = "X", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
	local aviso = texto(escena, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -26), Text = "", TextColor3 = ROJO, ZIndex = 60 })

	local cuerpo = Instance.new("Frame"); cuerpo.Size = UDim2.new(1, 0, 1, -80); cuerpo.Position = UDim2.new(0, 0, 0, 52); cuerpo.BackgroundTransparency = 1; cuerpo.ZIndex = 50; cuerpo.Parent = escena

	local function avisar(msg) aviso.Text = msg; aviso.TextColor3 = (string.find(msg, "⚠️", 1, true) or string.find(msg, "🔒", 1, true)) and ROJO or VERDE; task.delay(2.5, function() if aviso.Text == msg then aviso.Text = "" end end) end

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
	-- Cartas que tienes aunque no estén en la carpeta (vitrina, gradeo, mesa): cuentan como «tengo»
	local function otros()
		local o = {}
		for _, g in ipairs(estado.vitrina) do o[tonumber((string.gsub(g.clave, "%*", "")))] = true end
		for _, g in ipairs(estado.gradeando) do o[tonumber((string.gsub(g.clave, "%*", "")))] = true end
		for _, g in ipairs(estado.gradeListas) do o[tonumber((string.gsub(g.clave, "%*", "")))] = true end
		for _, m in ipairs(estado.mesa) do o[tonumber((string.gsub(m.clave, "%*", "")))] = true end
		for _, g in ipairs(estado.coleccionPersonal or {}) do o[tonumber((string.gsub(g.clave, "%*", "")))] = true end
		return o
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
		texto(zEsc, { Size = UDim2.new(0, 440, 0, 26), Position = UDim2.new(0, x, 0, 194), Text = string.format("Tienes ×%d%s · Valor $%s", normal, brill > 0 and ("  (✦ brillante ×" .. brill .. ")") or "", fmt(math.max(0.1, math.floor(Sobres.info(clave).valor * 10 + 0.5) / 10))), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 56 })
		local r = info.rareza
		local puedeGradear = r ~= "comun" and r ~= "trofeo" and normal + brill > 0
		texto(zEsc, { Size = UDim2.new(0, 440, 0, 24), Position = UDim2.new(0, x, 0, 232), Text = puedeGradear and "🏅 Gradeo:" or (r == "trofeo" and "Los trofeos no se gradean ni se venden" or "Las comunes no se gradean"), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 56 })
		if puedeGradear and estado.probNota then
			-- 📊 qué calificación puede sacar y cuánto valdría con cada una
			local bP = boton(zEsc, { Size = UDim2.new(0, 210, 0, 30), Position = UDim2.new(0, x + 240, 0, 228), ZIndex = 57, Text = "📊 ¿Qué calificación saldrá?", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
			local panelP = Instance.new("Frame"); panelP.Size = UDim2.new(0, 460, 0, 300); panelP.Position = UDim2.new(0, x, 0, 262); panelP.BackgroundColor3 = Color3.fromRGB(30, 22, 64); panelP.Visible = false; panelP.ZIndex = 60; panelP.Parent = zEsc
			redondo(panelP, 12)
			texto(panelP, { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0, 10, 0, 6), Text = "📊 Probabilidad de cada calificación (igual para todas las cartas)", ZIndex = 61, TextXAlignment = Enum.TextXAlignment.Left })
			local base = Sobres.info(clave).valor
			for i, par in ipairs(estado.probNota) do
				local nota, pr = par[1], par[2]
				local col, fil = (i - 1) // 5, (i - 1) % 5
				local fx = 10 + col * 225
				local fy = 38 + fil * 50
				local barraF = Instance.new("Frame"); barraF.Size = UDim2.new(0, 210, 0, 44); barraF.Position = UDim2.new(0, fx, 0, fy); barraF.BackgroundColor3 = Color3.fromRGB(50, 40, 96); barraF.ZIndex = 61; barraF.Parent = panelP; redondo(barraF, 8)
				local lleno = Instance.new("Frame"); lleno.Size = UDim2.new(math.min(1, pr / 0.3), 0, 1, 0); lleno.BackgroundColor3 = nota >= 10 and ORO or nota >= 9 and Color3.fromRGB(176, 108, 255) or nota >= 7 and VERDE or Color3.fromRGB(90, 85, 130); lleno.BackgroundTransparency = 0.35; lleno.BorderSizePixel = 0; lleno.ZIndex = 61; lleno.Parent = barraF; redondo(lleno, 8)
				texto(barraF, { Size = UDim2.new(1, -12, 1, 0), Position = UDim2.new(0, 6, 0, 0), ZIndex = 62, TextXAlignment = Enum.TextXAlignment.Left,
					Text = string.format("%d/10 · %s%% · $%s", nota, pr * 100 >= 1 and tostring(math.floor(pr * 1000 + 0.5) / 10) or tostring(pr * 100), fmt(math.floor(base * (estado.mult[nota] or 1) * 10 + 0.5) / 10)) })
			end
			bP.Activated:Connect(function() panelP.Visible = not panelP.Visible end)
		end
		if puedeGradear then
			local enSobre = #(estado.sobreGradeo or {})
			local lleno = enSobre >= (estado.maxPorSobre or 8)
			local b = boton(zEsc, { Size = UDim2.new(0, 290, 0, 56), Position = UDim2.new(0, x, 0, 260), ZIndex = 56,
				Text = lleno and "✉️ Sobre lleno (8/8)" or string.format("✉️ Agregar al sobre de gradeo (%d/%d)", enSobre, estado.maxPorSobre or 8),
				BackgroundColor3 = lleno and Color3.fromRGB(90, 85, 110) or ORO })
			b.Activated:Connect(function()
				if lleno then return end
				local res = accion("alSobre", clave)
				if res and res.ok then zoom.Visible = false; pintar(); avisar(string.format("✉️ Al sobre (%d/%d) · mándalo en 🏅 Gradeo", res.nueva.n, estado.maxPorSobre or 8)) end
			end)
			local bIr = boton(zEsc, { Size = UDim2.new(0, 150, 0, 56), Position = UDim2.new(0, x + 300, 0, 260), ZIndex = 56, Text = "Ver el sobre", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
			bIr.Activated:Connect(function() zoom.Visible = false; vista = "gradeo"; sub = "armar"; fichaG = nil; pintar() end)
			if Sobres.info(clave).valor < 3 then
				texto(zEsc, { Size = UDim2.new(0, 450, 0, 20), Position = UDim2.new(0, x, 0, 320), Text = "⚠️ Vale poco: gradearla casi nunca conviene (mejor de Despertar para arriba)", TextColor3 = ROJO, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 56 })
			end
		end
		if r ~= "trofeo" and normal + brill > 0 then
			texto(zEsc, { Size = UDim2.new(0, 440, 0, 24), Position = UDim2.new(0, x, 0, 348), Text = "🏷️ Ponerla en la mesa de sueltas:", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 56 })
			local valor = math.max(0.1, math.floor(Sobres.info(clave).valor * 10 + 0.5) / 10)
			local opciones = { { 0.8, "Barato" }, { 1, "Justo" }, { 1.3, "Caro" } }
			for i, o in ipairs(opciones) do
				local precio = math.max(0.5, math.floor(valor * o[1] * 2 + 0.5) / 2)
				local prob = math.clamp((1.6 - precio / math.max(valor, 0.5)) / 0.7, 0.1, 1)
				local b = boton(zEsc, { Size = UDim2.new(0, 140, 0, 56), Position = UDim2.new(0, x + (i - 1) * 150, 0, 376), ZIndex = 56,
					Text = string.format("%s $%s\nse vende %d%%", o[2], fmt(precio), math.floor(prob * 100 + 0.5)), BackgroundColor3 = prob >= 0.7 and VERDE or (prob >= 0.35 and ORO or ROJO) })
				b.Activated:Connect(function()
					local res = accion("mesa", clave, o[1])
					if res and res.ok then zoom.Visible = false; avisar("✅ Carta en la mesa a $" .. fmt(precio)); pintar() end
				end)
			end
		end
		local volver = boton(zEsc, { Size = UDim2.new(0, 180, 0, 46), Position = UDim2.new(0, x, 0, 448), Text = "⬅ Volver", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1), ZIndex = 56 })
		volver.Activated:Connect(function() zoom.Visible = false end)
	end

	-- Valor de la mejor copia que tienes (la brillante vale más); 0 si no la tienes
	valorQueTengo = function(n)
		local a, b = cuenta(n)
		if b > 0 then return Sobres.info(tostring(n) .. "*").valor end
		if a > 0 then return Sobres.info(tostring(n)).valor end
		return 0
	end
	-- Cartas que se pueden gradear (no comunes ni trofeos), de la más cara a la más barata, de todas las colecciones
	local function paraGradear()
		local l = {}
		for clave, k in pairs(estado.coleccion) do
			if k > 0 then
				local inf = Sobres.info(clave)
				if inf.rareza ~= "comun" and inf.rareza ~= "trofeo" then table.insert(l, { clave = clave, valor = inf.valor, n = tonumber((string.gsub(clave, "%*", ""))), copias = k }) end
			end
		end
		table.sort(l, function(a, b) if a.valor ~= b.valor then return a.valor > b.valor end return a.clave < b.clave end)
		return l
	end

	-- ===== Vista: la carpeta =====
	local function listaFiltrada()
		local lista, o = {}, otros()
		for _, n in ipairs(LISTAS[colec]) do
			local a, b = cuenta(n)
			local tengo = a + b > 0 or o[n]
			local okElem = not elem or Sobres.cartas[n].elemento == elem
			if okElem and (filtro == "todas" or (filtro == "tengo" and tengo) or (filtro == "faltan" and not tengo)) then table.insert(lista, n) end
		end
		if ordenPor == "precio" then
			local val = {}
			for _, n in ipairs(lista) do val[n] = valorQueTengo(n) end
			table.sort(lista, function(a, b) if val[a] ~= val[b] then return val[a] > val[b] end return a < b end)
		end
		return lista
	end

	local function pintarAlbum()
		local lista = listaFiltrada()
		local paginas = math.max(1, math.ceil(#lista / POR_PAGINA))
		if pagina > paginas then pagina = paginas end
		-- Pestañas de colección: una por colección, con su avance; la elegida en dorado
		local o0 = otros()
		local TW = math.floor((816 - (#COLECS - 1) * 6) / #COLECS) -- empiezan en x = 74: arriba a la izquierda van los botones de Roblox
		for i, c in ipairs(COLECS) do
			local tengo, total = 0, #LISTAS[c[1]]
			for _, n in ipairs(LISTAS[c[1]]) do local a, b = cuenta(n); if a + b > 0 or o0[n] then tengo += 1 end end
			local activa = c[1] == colec
			local t = boton(cuerpo, { Size = UDim2.new(0, TW, 0, 46), Position = UDim2.new(0, 74 + (i - 1) * (TW + 6), 0, 0), Text = "", BackgroundColor3 = activa and ORO or Color3.fromRGB(60, 48, 110) })
			texto(t, { Size = UDim2.new(1, -8, 0, 22), Position = UDim2.new(0, 4, 0, 3), Text = c[2], TextColor3 = activa and FONDO or Color3.new(1, 1, 1), ZIndex = 52 })
			local barra = Instance.new("Frame"); barra.Size = UDim2.new(1, -16, 0, 6); barra.Position = UDim2.new(0, 8, 0, 28); barra.BackgroundColor3 = Color3.fromRGB(20, 14, 44); barra.BorderSizePixel = 0; barra.ZIndex = 52; barra.Parent = t; redondo(barra, 3)
			local lleno = Instance.new("Frame"); lleno.Size = UDim2.new(total > 0 and tengo / total or 0, 0, 1, 0); lleno.BackgroundColor3 = activa and Color3.fromRGB(80, 60, 20) or VERDE; lleno.BorderSizePixel = 0; lleno.ZIndex = 53; lleno.Parent = barra; redondo(lleno, 3)
			texto(t, { Size = UDim2.new(1, -8, 0, 12), Position = UDim2.new(0, 4, 0, 34), Text = string.format("%d / %d", tengo, total), TextColor3 = activa and FONDO or Color3.fromRGB(200, 190, 240), ZIndex = 52 })
			t.Activated:Connect(function() colec = c[1]; pagina = 1; pintar() end)
		end
		local function chip(x, ancho, txt, activo, fn)
			local b = boton(cuerpo, { Size = UDim2.new(0, ancho, 0, 30), Position = UDim2.new(0, x, 0, 52), Text = txt, BackgroundColor3 = activo and ORO or Color3.fromRGB(60, 48, 110), TextColor3 = activo and FONDO or Color3.new(1, 1, 1) })
			b.Activated:Connect(function() fn(); pagina = 1; pintar() end)
			return x + ancho + 6
		end
		local x = 70
		for _, f in ipairs({ { "todas", "Todas", 76 }, { "tengo", "Tengo", 76 }, { "faltan", "Me faltan", 104 } }) do
			x = chip(x, f[3], f[2], filtro == f[1], function() filtro = f[1] end)
		end
		x += 10
		x = chip(x, 52, "Todo", elem == nil, function() elem = nil end)
		for _, e in ipairs(ELEMENTOS) do x = chip(x, 40, e[2], elem == e[1], function() elem = e[1] end) end
		x += 10
		x = chip(x, 96, ordenPor == "precio" and "💲 Precio ↓" or "# Número", ordenPor == "precio", function() ordenPor = ordenPor == "precio" and "numero" or "precio" end)
		-- Dos páginas de la carpeta lado a lado (3 × 3 cada una)
		local CW, CH, G = 96, 134, 8
		for lado = 0, 1 do
			local hoja = Instance.new("Frame"); hoja.Size = UDim2.new(0, 3 * CW + 4 * G, 0, 3 * CH + 4 * G); hoja.Position = UDim2.new(0, 450 - (3 * CW + 4 * G) - 8 + lado * (3 * CW + 4 * G + 16), 0, 88)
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
					local o = otros()
					if a + b > 0 or o[n] then
						local claveF = b > 0 and (tostring(n) .. "*") or tostring(n)
						arte(hueco, claveF, CW, CH, 53)
						if a + b > 1 then local x = texto(hueco, { Size = UDim2.new(0, 34, 0, 20), Position = UDim2.new(1, -36, 1, -22), Text = "×" .. (a + b), BackgroundTransparency = 0, BackgroundColor3 = ORO, TextColor3 = FONDO, ZIndex = 54 }); redondo(x, 6) end
						if a + b == 0 then
							local x = texto(hueco, { Size = UDim2.new(0, 30, 0, 22), Position = UDim2.new(1, -32, 1, -24), Text = "🏅", ZIndex = 54 })
							local _ = x
						else
							local v = texto(hueco, { Size = UDim2.new(0, 50, 0, 18), Position = UDim2.new(0, 2, 0, 2), Text = "$" .. fmt(math.max(0.1, math.floor(Sobres.info(claveF).valor * 10 + 0.5) / 10)), BackgroundTransparency = 0.15, BackgroundColor3 = FONDO, TextColor3 = ORO, ZIndex = 54 })
							redondo(v, 6)
						end
						if b > 0 then texto(hueco, { Size = UDim2.new(0, 24, 0, 22), Position = UDim2.new(0, 2, 1, -24), Text = "✦", TextColor3 = Color3.fromRGB(150, 240, 255), ZIndex = 54 }) end
						if a + b > 0 then hueco.Activated:Connect(function() abrirZoom(n) end) end
					else
						local info = Sobres.info(tostring(n))
						texto(hueco, { Size = UDim2.new(0.8, 0, 0.2, 0), Position = UDim2.new(0.1, 0, 0.32, 0), Text = (info.carta.numero and n > 1000) and string.match(info.carta.numero, "^[^/]+") or string.format("#%03d", n), TextColor3 = Color3.fromRGB(90, 80, 140), ZIndex = 53 })
						texto(hueco, { Size = UDim2.new(0.8, 0, 0.12, 0), Position = UDim2.new(0.1, 0, 0.56, 0), Text = info.rarezaNombre, TextColor3 = Color3.fromRGB(90, 80, 140), ZIndex = 53 })
					end
				else
					hueco.BackgroundTransparency = 0.6
				end
				local _ = idx
			end
		end
		local hojas = math.max(1, math.ceil(#lista / (POR_PAGINA * 2)))
		local ant = boton(cuerpo, { Size = UDim2.new(0, 50, 0, 80), Position = UDim2.new(0, 10, 0, 260), Text = "◀", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
		local sig = boton(cuerpo, { Size = UDim2.new(0, 50, 0, 80), Position = UDim2.new(1, -60, 0, 260), Text = "▶", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
		ant.Activated:Connect(function() if pagina > 1 then pagina -= 1; pintar() end end)
		sig.Activated:Connect(function() if pagina < hojas then pagina += 1; pintar() end end)
		texto(cuerpo, { Size = UDim2.new(0, 400, 0, 26), Position = UDim2.new(0.5, -200, 0, 530), Text = string.format("Hoja %d de %d · %d cartas", pagina, hojas, #lista), TextColor3 = Color3.fromRGB(200, 190, 240) })
	end

	-- ===== Vista: 🏅 Gradeo (30 dic) =====
	-- Antes todo iba en una sola lista y se encimaba. Ahora es una pantalla por tarea, con la estructura de los
	-- juegos de tiendas de cartas para consola: Envíos (espacios) → armar el envío (cuadrícula 4 × 2 y resumen fijo a la
	-- derecha) → elegir cartas (pantalla completa); y aparte Gradeadas, Vitrina, Mi colección y Mesa de sueltas.
	local GRIS = Color3.fromRGB(200, 190, 240)
	local APAGADO = Color3.fromRGB(90, 85, 110)
	local OSCURO = Color3.fromRGB(60, 48, 110)
	local HUECO = Color3.fromRGB(20, 14, 44)
	local BLANCO = Color3.new(1, 1, 1)
	local MAX_COLEC = 6

	local function ir(a) sub = a; pagG = 1; fichaG = nil; pintar() end
	local function borde(o, color, grueso) local s = Instance.new("UIStroke"); s.Color = color; s.Thickness = grueso or 3; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = o; return s end
	local function colorNota(n) return n >= 10 and ORO or n >= 9 and MORADO or n >= 7 and VERDE or Color3.fromRGB(150, 145, 175) end
	-- Carta que se puede tocar. o: nota (cápsula de gradeada), pie, colorPie, marca (palomita), copias, lupa
	local function cartaUI(x, y, ancho, clave, o, fn)
		local alto = math.floor(ancho * 1.4)
		local tapa = o.nota and 26 or 0
		local pie = o.pie and 26 or 0
		local b = Instance.new("TextButton"); b.Size = UDim2.new(0, ancho + 8, 0, tapa + alto + pie + 8); b.Position = UDim2.new(0, x, 0, y); b.Text = ""; b.AutoButtonColor = fn ~= nil
		b.BackgroundColor3 = o.nota and Color3.fromRGB(226, 230, 240) or CARPETA; b.ZIndex = 52; b.Parent = cuerpo; redondo(b, 8)
		if o.marca then borde(b, VERDE, 4) end
		if o.nota then
			local t = texto(b, { Size = UDim2.new(1, -8, 0, 22), Position = UDim2.new(0, 4, 0, 4), Text = o.nota .. " / 10", BackgroundTransparency = 0, BackgroundColor3 = colorNota(o.nota), TextColor3 = FONDO, ZIndex = 53 }); redondo(t, 5)
		end
		local img = arte(b, clave, ancho, alto, 53); img.Position = UDim2.new(0, 4, 0, 4 + tapa)
		if o.pie then
			local t = texto(b, { Size = UDim2.new(1, -8, 0, 22), Position = UDim2.new(0, 4, 1, -25), Text = o.pie, BackgroundTransparency = 0, BackgroundColor3 = FONDO, TextColor3 = o.colorPie or ORO, ZIndex = 53 }); redondo(t, 5)
		end
		if (o.copias or 1) > 1 then local t = texto(b, { Size = UDim2.new(0, 34, 0, 22), Position = UDim2.new(1, -38, 0, tapa + alto - 20), Text = "×" .. o.copias, BackgroundTransparency = 0, BackgroundColor3 = ORO, TextColor3 = FONDO, ZIndex = 54 }); redondo(t, 6) end
		if o.marca then local t = texto(b, { Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(0, -6, 0, -6), Text = o.marca, BackgroundTransparency = 0, BackgroundColor3 = VERDE, TextColor3 = FONDO, ZIndex = 55 }); redondo(t, 17) end
		if fn then b.Activated:Connect(fn) end
		if o.lupa then
			local l = Instance.new("TextButton"); l.Size = UDim2.new(0, 34, 0, 34); l.Position = UDim2.new(1, -30, 0, -4); l.BackgroundColor3 = OSCURO; l.Text = "🔍"; l.TextScaled = true; l.ZIndex = 56; l.Parent = b; redondo(l, 17)
			l.Activated:Connect(o.lupa)
		end
		return b
	end
	-- Lugar vacío con «+»
	local function huecoUI(x, y, w, h, txt, fn)
		local b = Instance.new("TextButton"); b.Size = UDim2.new(0, w, 0, h); b.Position = UDim2.new(0, x, 0, y); b.Text = ""; b.BackgroundColor3 = HUECO; b.AutoButtonColor = fn ~= nil; b.ZIndex = 52; b.Parent = cuerpo; redondo(b, 8)
		borde(b, OSCURO, 2)
		if fn then texto(b, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0.5, txt and -40 or -22), Text = "+", TextColor3 = MORADO, ZIndex = 53 }); b.Activated:Connect(fn) end
		if txt then texto(b, { Size = UDim2.new(1, -10, 0, 20), Position = UDim2.new(0, 5, 0.5, 8), Text = txt, TextColor3 = GRIS, ZIndex = 53 }) end
		return b
	end
	local function flechas(paginas, y)
		if paginas <= 1 then return end
		local a = boton(cuerpo, { Size = UDim2.new(0, 90, 0, 40), Position = UDim2.new(0.5, -200, 0, y), Text = "◀", BackgroundColor3 = pagG > 1 and OSCURO or HUECO, TextColor3 = BLANCO })
		local s = boton(cuerpo, { Size = UDim2.new(0, 90, 0, 40), Position = UDim2.new(0.5, 110, 0, y), Text = "▶", BackgroundColor3 = pagG < paginas and OSCURO or HUECO, TextColor3 = BLANCO })
		texto(cuerpo, { Size = UDim2.new(0, 180, 0, 26), Position = UDim2.new(0.5, -90, 0, y + 7), Text = string.format("Página %d de %d", pagG, paginas), TextColor3 = GRIS })
		a.Activated:Connect(function() if pagG > 1 then pagG -= 1; pintar() end end)
		s.Activated:Connect(function() if pagG < paginas then pagG += 1; pintar() end end)
	end
	local function ayuda(y, t, color) texto(cuerpo, { Size = UDim2.new(1, -40, 0, 24), Position = UDim2.new(0, 20, 0, y), Text = t, TextColor3 = color or GRIS }) end
	local function vacio(emoji, t, t2, txtBoton, fn)
		texto(cuerpo, { Size = UDim2.new(1, 0, 0, 80), Position = UDim2.new(0, 0, 0, 130), Text = emoji })
		texto(cuerpo, { Size = UDim2.new(1, -40, 0, 34), Position = UDim2.new(0, 20, 0, 220), Text = t })
		texto(cuerpo, { Size = UDim2.new(1, -40, 0, 24), Position = UDim2.new(0, 20, 0, 260), Text = t2, TextColor3 = GRIS })
		if txtBoton then boton(cuerpo, { Size = UDim2.new(0, 320, 0, 58), Position = UDim2.new(0.5, -160, 0, 306), Text = txtBoton }).Activated:Connect(fn) end
	end

	-- 1 · Envíos: un espacio por sobre
	local function pintarEnvios()
		local y = 64
		if (estado.paquete or 0) > 0 then
			local b = boton(cuerpo, { Size = UDim2.new(1, -40, 0, 62), Position = UDim2.new(0, 20, 0, y), Text = string.format("📦 ¡Llegó tu paquete! Tócalo para abrirlo (%d carta%s)", estado.paquete, estado.paquete == 1 and "" or "s") })
			b.Activated:Connect(function()
				local r = Remotos.Coleccion:InvokeServer("abrirPaquete")
				if r and r.ok then estado = r.estado; if r.perfil then pintarPerfil(r.perfil) end; ir("gradeadas"); if mostrarPaquete then mostrarPaquete(r.paquete) end end
			end)
			y += 76
		end
		local envios, ordenEnv = {}, {}
		for k, g in ipairs(estado.gradeando) do
			local id = g.envio or ("suelta" .. k)
			if not envios[id] then envios[id] = { cartas = {}, listoDia = g.listoDia, tier = g.tier }; table.insert(ordenEnv, id) end
			table.insert(envios[id].cartas, g.clave)
		end
		local NOMBRE_SV = {}; for _, sv in ipairs(estado.servicios) do NOMBRE_SV[sv.id] = sv.icono .. " " .. sv.nombre end
		local sobre = estado.sobreGradeo or {}
		local W, H = 166, 262
		for i = 1, math.max(estado.maxGradeo or 5, #ordenEnv) do
			if i > 5 then break end
			local x = 10 + (i - 1) * (W + 12)
			local e = ordenEnv[i] and envios[ordenEnv[i]]
			if e then
				local faltan = e.listoDia - estado.dia
				local f = Instance.new("Frame"); f.Size = UDim2.new(0, W, 0, H); f.Position = UDim2.new(0, x, 0, y); f.BackgroundColor3 = CARPETA; f.ZIndex = 51; f.Parent = cuerpo; redondo(f, 12)
				for k = math.min(3, #e.cartas), 1, -1 do -- abanico con las primeras cartas del sobre
					local img = arte(f, e.cartas[k], 84, 118, 55 - k); img.AnchorPoint = Vector2.new(0.5, 0.5); img.Position = UDim2.new(0.5, (k - 1) * 20 - math.min(2, #e.cartas - 1) * 10, 0, 76); img.Rotation = (k - 1) * 8 - 6
				end
				texto(f, { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.new(0, 6, 0, 146), Text = string.format("%d carta%s", #e.cartas, #e.cartas == 1 and "" or "s"), ZIndex = 56 })
				texto(f, { Size = UDim2.new(1, -12, 0, 20), Position = UDim2.new(0, 6, 0, 172), Text = NOMBRE_SV[e.tier] or "", TextColor3 = GRIS, ZIndex = 56 })
				local et = texto(f, { Size = UDim2.new(1, -16, 0, 44), Position = UDim2.new(0, 8, 1, -54), Text = faltan <= 0 and "Llega al abrir mañana" or string.format("Falta%s %d día%s", faltan == 1 and "" or "n", faltan, faltan == 1 and "" or "s"), BackgroundTransparency = 0, BackgroundColor3 = faltan <= 0 and VERDE or OSCURO, TextColor3 = faltan <= 0 and FONDO or BLANCO, ZIndex = 56 }); redondo(et, 8)
			elseif i == #ordenEnv + 1 then
				local b = boton(cuerpo, { Size = UDim2.new(0, W, 0, H), Position = UDim2.new(0, x, 0, y), Text = "", BackgroundColor3 = VERDE })
				texto(b, { Size = UDim2.new(1, 0, 0, 90), Position = UDim2.new(0, 0, 0, 40), Text = #sobre > 0 and "✉️" or "+", TextColor3 = FONDO, ZIndex = 53 })
				texto(b, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 0, 140), Text = #sobre > 0 and "Continuar" or "Nuevo envío", TextColor3 = FONDO, ZIndex = 53 })
				texto(b, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0, 174), Text = #sobre > 0 and string.format("Llevas %d de %d cartas", #sobre, estado.maxPorSobre or 8) or string.format("Hasta %d cartas", estado.maxPorSobre or 8), TextColor3 = FONDO, ZIndex = 53 })
				b.Activated:Connect(function() ir("armar") end)
			else huecoUI(x, y, W, H, "Libre") end
		end
		y += H + 16
		ayuda(y, "Manda tus mejores cartas a calificar: regresan con una nota del 1 al 10, y con 10 valen 5 veces más.")
		if estado.probNota then
			local PX = 60
			local grupos, resto = {}, 0
			for _, par in ipairs(estado.probNota) do if par[1] >= 7 then table.insert(grupos, { par[1] .. "/10", par[2], colorNota(par[1]) }) else resto += par[2] end end
			table.insert(grupos, { "6 o menos", resto, Color3.fromRGB(150, 145, 175) })
			for i, g in ipairs(grupos) do
				local t = texto(cuerpo, { Size = UDim2.new(0, 148, 0, 34), Position = UDim2.new(0, PX + (i - 1) * 158, 0, y + 34), Text = string.format("%s: %s%%", g[1], tostring(math.floor(g[2] * 1000 + 0.5) / 10)), BackgroundTransparency = 0, BackgroundColor3 = g[3], TextColor3 = FONDO }); redondo(t, 8)
			end
		end
	end

	-- 2 · Armar el envío: 4 × 2 a la izquierda, servicio y total a la derecha
	local function pintarArmar()
		local sobre, maxS = estado.sobreGradeo or {}, estado.maxPorSobre or 8
		for i = 1, maxS do
			local col, fil = (i - 1) % 4, (i - 1) // 4
			local x, y = 14 + col * 128, 60 + fil * 210
			local c = sobre[i]
			if c then
				cartaUI(x, y, 112, c, { pie = "$" .. fmt(Sobres.info(c).valor) }, function() local r = accion("quitarSobre", i); if r and r.ok then pintar() end end)
				local q = texto(cuerpo, { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(0, x + 98, 0, y - 6), Text = "✕", BackgroundTransparency = 0, BackgroundColor3 = ROJO, ZIndex = 57 }); redondo(q, 15)
			else huecoUI(x, y, 120, 191, i == #sobre + 1 and "Agregar" or nil, function() ir("elegir") end) end
		end
		texto(cuerpo, { Size = UDim2.new(0, 500, 0, 22), Position = UDim2.new(0, 14, 0, 484), Text = #sobre > 0 and "Toca una carta para sacarla del sobre" or "Toca un «+» para elegir tus cartas", TextColor3 = GRIS })
		local P = Instance.new("Frame"); P.Size = UDim2.new(0, 346, 0, 440); P.Position = UDim2.new(0, 540, 0, 60); P.BackgroundColor3 = CARPETA; P.ZIndex = 51; P.Parent = cuerpo; redondo(P, 14)
		texto(P, { Size = UDim2.new(1, -24, 0, 28), Position = UDim2.new(0, 12, 0, 10), Text = "¿Qué tan rápido?", TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left })
		local elegido
		for i, sv in ipairs(estado.servicios) do
			local bloqueado = sv.nivel and (estado.nivel or 1) < sv.nivel
			if bloqueado and servicio == sv.id then servicio = estado.servicios[1].id end
			local activo = servicio == sv.id
			if activo then elegido = sv end
			local b = boton(P, { Size = UDim2.new(1, -24, 0, 66), Position = UDim2.new(0, 12, 0, 46 + (i - 1) * 74), Text = "", BackgroundColor3 = activo and ORO or OSCURO })
			local tinta = activo and FONDO or BLANCO
			texto(b, { Size = UDim2.new(0.58, 0, 0, 26), Position = UDim2.new(0, 4, 0, 2), Text = (activo and "✓ " or "") .. sv.icono .. " " .. sv.nombre, TextColor3 = tinta, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53 })
			texto(b, { Size = UDim2.new(0.58, 0, 0, 20), Position = UDim2.new(0, 4, 0, 32), Text = bloqueado and ("🔒 Nivel " .. sv.nivel) or string.format("Regresa en %d día%s", sv.dias, sv.dias > 1 and "s" or ""), TextColor3 = activo and FONDO or GRIS, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53 })
			texto(b, { Size = UDim2.new(0.38, 0, 0, 30), Position = UDim2.new(0.6, 0, 0, 13), Text = "$" .. fmt(sv.costo) .. " c/u", TextColor3 = tinta, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 53 })
			b.Activated:Connect(function() if bloqueado then avisar("🔒 Se abre en el nivel " .. sv.nivel) else servicio = sv.id; pintar() end end)
		end
		elegido = elegido or estado.servicios[1]
		texto(P, { Size = UDim2.new(0.55, 0, 0, 26), Position = UDim2.new(0, 14, 0, 292), Text = string.format("%d carta%s × $%s", #sobre, #sobre == 1 and "" or "s", fmt(elegido.costo)), TextColor3 = GRIS, TextXAlignment = Enum.TextXAlignment.Left })
		texto(P, { Size = UDim2.new(0.4, 0, 0, 34), Position = UDim2.new(0.6, -14, 0, 288), Text = "$" .. fmt(elegido.costo * #sobre), TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Right })
		local bE = boton(P, { Size = UDim2.new(1, -24, 0, 62), Position = UDim2.new(0, 12, 0, 330), Text = #sobre > 0 and "📮 Enviar" or "Agrega cartas primero", BackgroundColor3 = #sobre > 0 and VERDE or APAGADO })
		bE.Activated:Connect(function()
			if #sobre == 0 then ir("elegir"); return end
			local res = accion("enviarSobre", nil, elegido.id)
			if res and res.ok then ir("envios"); avisar(string.format("📮 Enviado: %d carta%s por $%s · regresa el Día %d", res.nueva.n, res.nueva.n == 1 and "" or "s", fmt(res.nueva.costo), res.nueva.dia)) end
		end)
		local bV = boton(P, { Size = UDim2.new(1, -24, 0, 34), Position = UDim2.new(0, 12, 0, 398), Text = "⬅ Volver a Envíos", BackgroundColor3 = OSCURO, TextColor3 = BLANCO })
		bV.Activated:Connect(function() ir("envios") end)
	end

	-- 3 · Elegir cartas: pantalla completa; tocar = palomita, la lupa = verla en grande
	local function pintarElegir()
		local sobre, maxS = estado.sobreGradeo or {}, estado.maxPorSobre or 8
		local enSobre = {}
		for _, c in ipairs(sobre) do enSobre[c] = (enSobre[c] or 0) + 1 end
		local lista = {}
		local deColec = {}
		if colecG ~= "todas" then for _, n in ipairs(LISTAS[colecG] or {}) do deColec[n] = true end end
		for _, c in ipairs(paraGradear()) do if colecG == "todas" or deColec[c.n] then table.insert(lista, c) end end
		local x = 14
		local function chip(id, t)
			local activo = colecG == id
			local w = (id == "todas") and 84 or 122
			local b = boton(cuerpo, { Size = UDim2.new(0, w, 0, 36), Position = UDim2.new(0, x, 0, 54), Text = t, BackgroundColor3 = activo and ORO or OSCURO, TextColor3 = activo and FONDO or BLANCO })
			b.Activated:Connect(function() colecG = id; pagG = 1; pintar() end)
			x += w + 6
		end
		chip("todas", "Todas"); for i, c in ipairs(COLECS) do if i <= 5 then chip(c[1], c[2]) end end
		local bL = boton(cuerpo, { Size = UDim2.new(0, 126, 0, 40), Position = UDim2.new(1, -136, 0, 52), Text = string.format("✓ Listo %d/%d", #sobre, maxS), BackgroundColor3 = VERDE })
		bL.Activated:Connect(function() ir("armar") end)
		local POR = 14
		local paginas = math.max(1, math.ceil(#lista / POR)); pagG = math.clamp(pagG, 1, paginas)
		if #lista == 0 then vacio("🃏", "No tienes cartas para gradear aquí", "Las comunes no se gradean. Abre sobres para conseguir mejores.") end
		for s = 1, POR do
			local c = lista[(pagG - 1) * POR + s]
			if not c then break end
			local col, fil = (s - 1) % 7, (s - 1) // 7
			local puestas = enSobre[c.clave] or 0
			cartaUI(14 + col * 126, 104 + fil * 196, 106, c.clave, { pie = string.format("$%s → $%s", fmt(c.valor), fmt(c.valor * (estado.mult[10] or 5))), colorPie = c.valor >= 3 and VERDE or GRIS, copias = c.copias, marca = puestas > 0 and (puestas > 1 and tostring(puestas) or "✓") or nil,
				lupa = function() abrirZoom(c.n) end }, function()
				-- toca: agrega; si ya están todas sus copias (o el sobre está lleno y ella está dentro), la quita
				if puestas > 0 and (puestas >= c.copias or #sobre >= maxS) then
					local i = table.find(sobre, c.clave); local r = accion("quitarSobre", i); if r and r.ok then pintar() end
				elseif #sobre >= maxS then avisar("✉️ El sobre ya tiene 8 cartas: toca «Listo» para enviarlo")
				else local r = accion("alSobre", c.clave); if r and r.ok then pintar() end end
			end)
		end
		flechas(paginas, 498)
	end

	-- Ficha de una gradeada: grande y con todo lo que se puede hacer con ella
	local function pintarFicha(g, donde)
		local inf = Sobres.info(g.clave)
		cartaUI(70, 60, 270, g.clave, { nota = g.nota, pie = "$" .. fmt(g.valor) })
		local x = 400
		texto(cuerpo, { Size = UDim2.new(0, 480, 0, 40), Position = UDim2.new(0, x, 0, 60), Text = inf.nombre, TextXAlignment = Enum.TextXAlignment.Left })
		texto(cuerpo, { Size = UDim2.new(0, 480, 0, 26), Position = UDim2.new(0, x, 0, 104), Text = string.format("%s · %d/10 %s", inf.rarezaNombre, g.nota, estado.etiquetas[g.nota] or ""), TextColor3 = colorNota(g.nota), TextXAlignment = Enum.TextXAlignment.Left })
		texto(cuerpo, { Size = UDim2.new(0, 480, 0, 26), Position = UDim2.new(0, x, 0, 136), Text = string.format("Sin gradear valía $%s · ahora vale $%s", fmt(inf.valor), fmt(g.valor)), TextXAlignment = Enum.TextXAlignment.Left })
		local cara = g.valor > (estado.topeCliente or 500)
		if cara then texto(cuerpo, { Size = UDim2.new(0, 480, 0, 24), Position = UDim2.new(0, x, 0, 168), Text = "💎 Ningún cliente la paga: úsala de premio en un torneo o presúmela", TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left }) end
		local y = 204
		local function opcion(t, t2, color, tinta, fn)
			local b = boton(cuerpo, { Size = UDim2.new(0, 470, 0, 66), Position = UDim2.new(0, x, 0, y), Text = "", BackgroundColor3 = color })
			texto(b, { Size = UDim2.new(1, -10, 0, 28), Position = UDim2.new(0, 5, 0, 2), Text = t, TextColor3 = tinta, ZIndex = 53 })
			texto(b, { Size = UDim2.new(1, -10, 0, 20), Position = UDim2.new(0, 5, 0, 33), Text = t2, TextColor3 = tinta, ZIndex = 53 })
			b.Activated:Connect(fn); y += 76
		end
		local function hacer(ac, a, b, destino, msg) local r = accion(ac, a, b); if r and r.ok then ir(destino); avisar(r.nueva and r.nueva.texto or msg) end end
		if donde ~= "vitrina" then
			local llena = #estado.vitrina >= estado.maxVitrina
			opcion("🖼️ A la vitrina", llena and "Tu vitrina está llena" or (cara and "Para presumirla: nadie trae tanto dinero" or "Un coleccionista te paga el valor completo"), llena and APAGADO or MORADO, BLANCO, function()
				if llena then return end
				if donde == "coleccion" then hacer("deColeccion", g.id, nil, "coleccion", "🖼️ De regreso en la vitrina") else hacer("resolver", g.id, "vitrina", "gradeadas", "🖼️ A la vitrina") end
			end)
		end
		if donde ~= "coleccion" then
			local llena = #(estado.coleccionPersonal or {}) >= MAX_COLEC
			local ok = estado.tieneColeccion and not llena
			opcion("⭐ A mi colección", not estado.tieneColeccion and "🔒 Compra el mueble en 🛠️ Construir (nivel 5, $600)" or (llena and "Tu colección ya tiene 6 cartas" or "No se vende; a veces llega un cliente VIP 💎"), ok and ORO or APAGADO, ok and FONDO or BLANCO, function()
				if ok then hacer("aColeccion", g.id, nil, donde, "⭐ Ya está en tu colección") elseif not estado.tieneColeccion then avisar("⭐ Compra la «Vitrina de colección personal» en 🛠️ Construir") end
			end)
		end
		if donde == "gradeadas" then
			local venta = math.max(0.5, math.floor(g.valor * 0.55 * 2) / 2)
			opcion("💰 Vender ya por $" .. fmt(venta), "Dinero al instante, pero solo el 55 % de su valor", VERDE, FONDO, function() hacer("resolver", g.id, "vender", "gradeadas", "Vendida") end)
		end
		boton(cuerpo, { Size = UDim2.new(0, 200, 0, 44), Position = UDim2.new(0, x, 0, y + 4), Text = "⬅ Volver", BackgroundColor3 = OSCURO, TextColor3 = BLANCO }).Activated:Connect(function() fichaG = nil; pintar() end)
	end
	-- Cuadrícula de 6 × 2 para gradeadas, vitrina y colección. total = lugares (con «+» en los vacíos); nil = solo las que haya
	local function cuadricula(lista, donde, total, alVacio)
		local n = math.max(#lista, total or 0)
		local paginas = math.max(1, math.ceil(n / 12)); pagG = math.clamp(pagG, 1, paginas)
		for s = 1, 12 do
			local i = (pagG - 1) * 12 + s
			if i > n then break end
			local x, y = 14 + ((s - 1) % 6) * 147, 80 + ((s - 1) // 6) * 222
			local g = lista[i]
			if g then
				local cara = donde == "vitrina" and g.valor > (estado.topeCliente or 500)
				cartaUI(x, y, 112, g.clave, { nota = g.nota, pie = (cara and "💎 " or "") .. "$" .. fmt(g.valor), colorPie = donde == "vitrina" and not cara and VERDE or ORO }, function() fichaG = g.id; pintar() end)
			else huecoUI(x, y, 120, 217, nil, alVacio) end
		end
		flechas(paginas, 522)
	end

	local function pintarGradeo()
		-- sub-pestañas: una por tarea, con globito rojo si hay algo pendiente
		local listas = { gradeadas = estado.gradeListas, vitrina = estado.vitrina, coleccion = estado.coleccionPersonal or {} }
		local activaSub = (sub == "armar" or sub == "elegir") and "envios" or sub
		local TABS = {
			{ "envios", "✉️ Envíos", estado.paquete or 0 },
			{ "gradeadas", "🏅 Gradeadas", #estado.gradeListas },
			{ "vitrina", string.format("🖼️ Vitrina %d/%d", #estado.vitrina, estado.maxVitrina), 0 },
			{ "coleccion", "⭐ Mi colección", 0 },
			{ "mesa", string.format("🏷️ Mesa %d/%d", #estado.mesa, estado.maxMesa), 0 },
		}
		for i, t in ipairs(TABS) do
			local activa = activaSub == t[1]
			local b = boton(cuerpo, { Size = UDim2.new(0, 156, 0, 42), Position = UDim2.new(0, 74 + (i - 1) * 163, 0, 0), Text = t[2], BackgroundColor3 = activa and ORO or OSCURO, TextColor3 = activa and FONDO or BLANCO })
			if t[3] > 0 then local gl = texto(b, { Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(1, -14, 0, -12), Text = tostring(t[3]), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(230, 60, 70), ZIndex = 58 }); redondo(gl, 13) end
			b.Activated:Connect(function() ir(t[1]) end)
		end
		if fichaG and listas[sub] then
			for _, g in ipairs(listas[sub]) do if g.id == fichaG then pintarFicha(g, sub); return end end
			fichaG = nil
		end
		if sub == "armar" then pintarArmar()
		elseif sub == "elegir" then pintarElegir()
		elseif sub == "gradeadas" then
			if #estado.gradeListas == 0 then vacio("🏅", "Aquí llegan tus cartas gradeadas", "Manda un envío y, cuando regrese, decide qué hacer con cada una.", "✉️ Ir a Envíos", function() ir("envios") end)
			else ayuda(50, "Toca una carta para ponerla en la vitrina, guardarla en tu colección o venderla"); cuadricula(estado.gradeListas, "gradeadas") end
		elseif sub == "vitrina" then
			ayuda(50, "A la venta: los coleccionistas pagan el valor completo. 💎 = ningún cliente trae tanto dinero")
			cuadricula(estado.vitrina, "vitrina", estado.maxVitrina, function() ir("gradeadas") end)
		elseif sub == "coleccion" then
			if not estado.tieneColeccion then vacio("⭐", "Tu colección personal", "Presume hasta 6 gradeadas. Compra la «Vitrina de colección personal» en 🛠️ Construir (nivel 5, $600).")
			else ayuda(50, "No están a la venta. Muy de vez en cuando llega un cliente VIP 💎 y te ofrece mucho dinero"); cuadricula(listas.coleccion, "coleccion", MAX_COLEC, function() ir("gradeadas") end) end
		elseif sub == "mesa" then
			ayuda(50, "Cartas sueltas a la venta. Toca una para quitarla, o un «+» para elegir otra del álbum")
			local n = math.max(#estado.mesa, estado.maxMesa)
			for i = 1, math.min(n, 16) do
				local x, y = 14 + ((i - 1) % 8) * 110, 84 + ((i - 1) // 8) * 190
				local m = estado.mesa[i]
				if m then cartaUI(x, y, 94, m.clave, { pie = "$" .. fmt(m.precio) }, function() local r = accion("quitarMesa", i); if r and r.ok then avisar("De regreso en tu álbum"); pintar() end end)
				else huecoUI(x, y, 102, 166, nil, function() vista = "album"; filtro = "tengo"; ordenPor = "precio"; pagina = 1; pintar() end) end
			end
		else pintarEnvios() end
	end

	pintar = function()
		for _, h in ipairs(cuerpo:GetChildren()) do h:Destroy() end
		local unicas, o = 0, otros()
		for _, n in ipairs(LISTAS[colec]) do local a, b = cuenta(n); if a + b > 0 or o[n] then unicas += 1 end end
		titulo.Text = vista == "gradeo" and "🏅 Gradeo y venta" or string.format("📒 %s · %d / %d", nombreColec(colec), unicas, #LISTAS[colec])
		tabAlbum.BackgroundColor3 = vista == "album" and ORO or Color3.fromRGB(60, 48, 110); tabAlbum.TextColor3 = vista == "album" and FONDO or Color3.new(1, 1, 1)
		tabGradeo.BackgroundColor3 = vista == "gradeo" and ORO or Color3.fromRGB(60, 48, 110); tabGradeo.TextColor3 = vista == "gradeo" and FONDO or Color3.new(1, 1, 1)
		if vista == "album" then pintarAlbum() else pintarGradeo() end
	end

	-- si vienes de Gradeo al álbum, se ordena por precio (para encontrar rápido qué conviene gradear)
	tabAlbum.Activated:Connect(function() if vista == "gradeo" then ordenPor = "precio"; pagina = 1 end; vista = "album"; pintar() end)
	tabGradeo.Activated:Connect(function() vista = "gradeo"; sub = "envios"; fichaG = nil; accion("ver"); pintar() end)
	cerrar.Activated:Connect(function() capa.Visible = false; zoom.Visible = false end)

	local function abrir(enVista)
		if accion("ver") then
			vista = enVista or vista
			if vista == "gradeo" then -- abre donde hay algo pendiente
				fichaG = nil; pagG = 1
				sub = (estado.paquete or 0) > 0 and "envios" or (#estado.gradeListas > 0 and "gradeadas" or "envios")
			end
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
