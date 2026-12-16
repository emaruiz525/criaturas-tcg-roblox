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
	local ordenPor = "numero" -- "numero" o "precio" (de la más cara a la más barata)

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
	-- Cartas que tienes aunque no estén en la carpeta (vitrina, gradeo, mesa): cuentan como «tengo»
	local function otros()
		local o = {}
		for _, g in ipairs(estado.vitrina) do o[tonumber((string.gsub(g.clave, "%*", "")))] = true end
		for _, g in ipairs(estado.gradeando) do o[tonumber((string.gsub(g.clave, "%*", "")))] = true end
		for _, g in ipairs(estado.gradeListas) do o[tonumber((string.gsub(g.clave, "%*", "")))] = true end
		for _, m in ipairs(estado.mesa) do o[tonumber((string.gsub(m.clave, "%*", "")))] = true end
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
				if res and res.ok then zoom.Visible = false; avisar(string.format("✉️ Al sobre (%d/%d) · mándalo en 🏅 Gradeo", res.nueva.n, estado.maxPorSobre or 8)) end
			end)
			local bIr = boton(zEsc, { Size = UDim2.new(0, 150, 0, 56), Position = UDim2.new(0, x + 300, 0, 260), ZIndex = 56, Text = "Ver el sobre", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
			bIr.Activated:Connect(function() zoom.Visible = false; vista = "gradeo"; pintar() end)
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
		local TW = math.floor((880 - (#COLECS - 1) * 6) / #COLECS)
		for i, c in ipairs(COLECS) do
			local tengo, total = 0, #LISTAS[c[1]]
			for _, n in ipairs(LISTAS[c[1]]) do local a, b = cuenta(n); if a + b > 0 or o0[n] then tengo += 1 end end
			local activa = c[1] == colec
			local t = boton(cuerpo, { Size = UDim2.new(0, TW, 0, 46), Position = UDim2.new(0, 10 + (i - 1) * (TW + 6), 0, 0), Text = "", BackgroundColor3 = activa and ORO or Color3.fromRGB(60, 48, 110) })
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

	-- ===== Vista: gradeo, gradeadas, mesa =====
	local function pintarGradeo()
		local scroll = Instance.new("ScrollingFrame"); scroll.Size = UDim2.new(1, -20, 1, -10); scroll.Position = UDim2.new(0, 10, 0, 0); scroll.BackgroundTransparency = 1
		scroll.ScrollBarThickness = 8; scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; scroll.CanvasSize = UDim2.new(); scroll.ZIndex = 51; scroll.Parent = cuerpo
		local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 8); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Parent = scroll
		local orden = 0
		local GRIS = Color3.fromRGB(200, 190, 240)
		local function seccion(t) orden += 1; texto(scroll, { Size = UDim2.new(1, 0, 0, 30), Text = t, TextColor3 = ORO, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = orden }) end
		local function nota(t) orden += 1; texto(scroll, { Size = UDim2.new(1, 0, 0, 22), Text = t, TextColor3 = GRIS, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = orden }) end
		local function fila(clave, t1, t2, col2)
			orden += 1
			local f = Instance.new("Frame"); f.Size = UDim2.new(1, -12, 0, 76); f.BackgroundColor3 = CARPETA; f.LayoutOrder = orden; f.ZIndex = 51; f.Parent = scroll; redondo(f, 12)
			local img = arte(f, clave, 48, 67, 52); img.Position = UDim2.new(0, 8, 0, 4)
			texto(f, { Size = UDim2.new(0, 420, 0, 30), Position = UDim2.new(0, 70, 0, 8), Text = t1, TextXAlignment = Enum.TextXAlignment.Left })
			texto(f, { Size = UDim2.new(0, 420, 0, 24), Position = UDim2.new(0, 70, 0, 42), Text = t2, TextColor3 = col2 or GRIS, TextXAlignment = Enum.TextXAlignment.Left })
			return f
		end
		if (estado.paquete or 0) > 0 then
			orden += 1
			local b = boton(scroll, { Size = UDim2.new(0, 420, 0, 50), Text = string.format("📦 ¡Llegó tu paquete! Ábrelo (%d carta%s)", estado.paquete, estado.paquete == 1 and "" or "s"), LayoutOrder = orden, BackgroundColor3 = ORO })
			b.Activated:Connect(function()
				local r = Remotos.Coleccion:InvokeServer("abrirPaquete")
				if r and r.ok then estado = r.estado; if r.perfil then pintarPerfil(r.perfil) end; pintar(); if mostrarPaquete then mostrarPaquete(r.paquete) end end
			end)
		end
		if #estado.gradeListas > 0 then
			seccion("📬 ¡Regresaron del gradeo! Elige qué hacer")
			for _, g in ipairs(estado.gradeListas) do
				local f = fila(g.clave, Sobres.info(g.clave).nombre .. " · " .. g.nota .. "/10", (estado.etiquetas[g.nota] or "") .. " · ahora vale $" .. fmt(g.valor), ORO)
				local llena = #estado.vitrina >= estado.maxVitrina
				local bV = boton(f, { Size = UDim2.new(0, 150, 0, 50), Position = UDim2.new(1, -330, 0, 13), Text = llena and "Vitrina llena" or "🖼️ A la vitrina", BackgroundColor3 = llena and Color3.fromRGB(90, 85, 110) or MORADO, TextColor3 = Color3.new(1, 1, 1) })
				local venta = math.max(0.5, math.floor(g.valor * 0.55 * 2) / 2)
				local bS = boton(f, { Size = UDim2.new(0, 160, 0, 50), Position = UDim2.new(1, -170, 0, 13), Text = "Vender ya · $" .. fmt(venta) })
				bV.Activated:Connect(function() if llena then return end; local r = accion("resolver", g.id, "vitrina"); if r and r.ok then avisar(r.nueva and r.nueva.texto or "Listo"); pintar() end end)
				bS.Activated:Connect(function() local r = accion("resolver", g.id, "vender"); if r and r.ok then avisar(r.nueva and r.nueva.texto or "Vendida"); pintar() end end)
			end
			nota("«Vender ya» paga el 55 %. En la vitrina, un coleccionista te paga el valor completo.")
		end
		-- ✉️ El sobre que estás armando: hasta 8 cartas; el servicio que elijas aplica a todo el sobre
		local sobre = estado.sobreGradeo or {}
		local maxS = estado.maxPorSobre or 8
		seccion(string.format("✉️ Tu sobre de gradeo (%d / %d cartas) · sobres en camino: %d / %d", #sobre, maxS, estado.sobresEnCamino or 0, estado.maxGradeo))
		if #sobre == 0 then nota("Vacío. Agrega cartas con «➕ Al sobre» (abajo) o desde el álbum. Como en la vida real: hasta 8 por sobre.") end
		local cuentaEnSobre = {}
		for i, c in ipairs(sobre) do
			cuentaEnSobre[c] = (cuentaEnSobre[c] or 0) + 1
			local inf = Sobres.info(c)
			local f = fila(c, inf.nombre .. (c:find("%*") and " ✦" or ""), string.format("%s · vale $%s · con 10/10 valdría $%s", inf.rarezaNombre, fmt(inf.valor), fmt(inf.valor * (estado.mult[10] or 5))), GRIS)
			local b = boton(f, { Size = UDim2.new(0, 130, 0, 50), Position = UDim2.new(1, -140, 0, 13), Text = "Quitar", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
			b.Activated:Connect(function() local r = accion("quitarSobre", i); if r and r.ok then pintar() end end)
		end
		if #sobre > 0 then
			orden += 1
			local filaS = Instance.new("Frame"); filaS.Size = UDim2.new(1, -12, 0, 70); filaS.BackgroundTransparency = 1; filaS.LayoutOrder = orden; filaS.ZIndex = 51; filaS.Parent = scroll
			for i, sv in ipairs(estado.servicios) do
				local bloqueado = sv.nivel and (estado.nivel or 1) < sv.nivel
				local b = boton(filaS, { Size = UDim2.new(0, 250, 0, 64), Position = UDim2.new(0, (i - 1) * 260, 0, 0), ZIndex = 52,
					Text = string.format("%s Mandar %s · $%s\n%s", sv.icono, sv.nombre, fmt(sv.costo * #sobre), bloqueado and ("🔒 Nivel " .. sv.nivel) or (string.format("$%s c/u · regresa en %d día%s", fmt(sv.costo), sv.dias, sv.dias > 1 and "s" or ""))),
					BackgroundColor3 = bloqueado and Color3.fromRGB(90, 85, 110) or ORO })
				b.Activated:Connect(function()
					if bloqueado then return end
					local res = accion("enviarSobre", nil, sv.id)
					if res and res.ok then avisar(string.format("✉️ Sobre enviado (%d carta%s, $%s) · regresa el Día %d", res.nueva.n, res.nueva.n == 1 and "" or "s", fmt(res.nueva.costo), res.nueva.dia)); pintar() end
				end)
			end
			nota("El servicio aplica a todo el sobre: si es Exprés, todas van Exprés y se cobra Exprés por cada carta.")
		end
		-- Las que más conviene gradear: de la más cara a la más barata
		local cand = paraGradear()
		seccion("💡 Para gradear · de la más cara a la más barata")
		if #cand == 0 then nota("Aún no tienes cartas que se puedan gradear (las comunes no se gradean).") end
		for i, c in ipairs(cand) do
			if i > 10 then break end
			local inf = Sobres.info(c.clave)
			local f = fila(c.clave, inf.nombre .. (c.clave:find("%*") and " ✦" or ""), string.format("%s · vale $%s · con 10/10 valdría $%s · tienes %d", inf.rarezaNombre, fmt(c.valor), fmt(c.valor * (estado.mult[10] or 5)), c.copias), c.valor >= 3 and VERDE or GRIS)
			local quedan = c.copias - (cuentaEnSobre[c.clave] or 0)
			local lleno = #sobre >= maxS
			local b = boton(f, { Size = UDim2.new(0, 150, 0, 50), Position = UDim2.new(1, -160, 0, 13), Text = (quedan <= 0 and "Ya en el sobre") or (lleno and "Sobre lleno") or "➕ Al sobre", BackgroundColor3 = (quedan <= 0 or lleno) and Color3.fromRGB(90, 85, 110) or ORO })
			b.Activated:Connect(function()
				if quedan <= 0 or lleno then return end
				local r = accion("alSobre", c.clave); if r and r.ok then pintar() end
			end)
		end
		if #cand > 10 then
			orden += 1
			local b = boton(scroll, { Size = UDim2.new(0, 360, 0, 40), Text = "Ver todas en el álbum (ordenadas por precio)", LayoutOrder = orden })
			b.Activated:Connect(function() vista = "album"; ordenPor = "precio"; filtro = "tengo"; pagina = 1; pintar() end)
		end
		if estado.probNota then
			local t = {}
			for _, par in ipairs(estado.probNota) do if par[1] >= 7 then table.insert(t, string.format("%d → %s%%", par[1], tostring(math.floor(par[2] * 1000 + 0.5) / 10))) end end
			local resto = 0
			for _, par in ipairs(estado.probNota) do if par[1] < 7 then resto += par[2] end end
			table.insert(t, string.format("6 o menos → %s%%", tostring(math.floor(resto * 1000 + 0.5) / 10)))
			nota("📊 Calificación que puede salir: " .. table.concat(t, " · "))
		end
		seccion(string.format("📮 Sobres en camino (%d / %d)", estado.sobresEnCamino or 0, estado.maxGradeo))
		if #estado.gradeando == 0 then nota("Nada por ahora. Arma un sobre arriba y mándalo.") end
		local envios, ordenEnv = {}, {}
		for k, g in ipairs(estado.gradeando) do
			local id = g.envio or ("suelta" .. k)
			if not envios[id] then envios[id] = { cartas = {}, listoDia = g.listoDia, tier = g.tier }; table.insert(ordenEnv, id) end
			table.insert(envios[id].cartas, g.clave)
		end
		local NOMBRE_SV = {}; for _, sv in ipairs(estado.servicios) do NOMBRE_SV[sv.id] = sv.icono .. " " .. sv.nombre end
		for n, id in ipairs(ordenEnv) do
			local e = envios[id]
			local faltan = e.listoDia - estado.dia
			local nombres = {}
			for _, c in ipairs(e.cartas) do table.insert(nombres, Sobres.info(c).nombre) end
			local f = fila(e.cartas[1], string.format("Sobre %d · %d carta%s · %s", n, #e.cartas, #e.cartas == 1 and "" or "s", NOMBRE_SV[e.tier] or ""),
				(faltan <= 0 and "Regresa al abrir el próximo día" or ("Regresa el Día " .. e.listoDia .. " (faltan " .. faltan .. " día" .. (faltan > 1 and "s" or "") .. ")")) .. " · " .. table.concat(nombres, ", "))
		end
		seccion(string.format("🖼️ En la vitrina (%d / %d) · los coleccionistas pagan el valor completo", #estado.vitrina, estado.maxVitrina))
		if #estado.vitrina == 0 then nota("Vacía. Cuando regrese una carta del gradeo, mándala aquí.") end
		local tope = estado.topeCliente or 500
		for _, g in ipairs(estado.vitrina) do
			local cara = g.valor > tope
			local f = fila(g.clave, Sobres.info(g.clave).nombre .. " · " .. g.nota .. "/10",
				cara and ("💎 Vale $" .. fmt(g.valor) .. ": ningún cliente la paga. Ponla de premio en un torneo") or ("A la venta en $" .. fmt(g.valor)), cara and ORO or VERDE)
			if estado.tieneColeccion then
				local llena = #(estado.coleccionPersonal or {}) >= 6
				local b = boton(f, { Size = UDim2.new(0, 170, 0, 50), Position = UDim2.new(1, -180, 0, 13), Text = llena and "Colección llena" or "⭐ A mi colección", BackgroundColor3 = llena and Color3.fromRGB(90, 85, 110) or ORO })
				b.Activated:Connect(function() if llena then return end; local r = accion("aColeccion", g.id); if r and r.ok then avisar("⭐ A tu vitrina de colección"); pintar() end end)
			end
		end
		-- ⭐ Colección personal (7.16): no están a la venta; de vez en cuando llega un VIP 💎 a ofrecer
		if estado.tieneColeccion then
			seccion(string.format("⭐ Mi colección (%d / 6) · no están a la venta; a veces llega un cliente VIP 💎", #(estado.coleccionPersonal or {})))
			if #(estado.coleccionPersonal or {}) == 0 then nota("Vacía. Pasa aquí tus mejores gradeadas con «⭐ A mi colección».") end
			for _, g in ipairs(estado.coleccionPersonal or {}) do
				local f = fila(g.clave, Sobres.info(g.clave).nombre .. " · " .. g.nota .. "/10", "Vale $" .. fmt(g.valor) .. " · en tu colección", ORO)
				local b = boton(f, { Size = UDim2.new(0, 170, 0, 50), Position = UDim2.new(1, -180, 0, 13), Text = "🖼️ A la vitrina", BackgroundColor3 = MORADO, TextColor3 = Color3.new(1, 1, 1) })
				b.Activated:Connect(function() local r = accion("deColeccion", g.id); if r and r.ok then pintar() end end)
			end
		end
		seccion(string.format("🏷️ En la mesa de sueltas (%d / %d)", #estado.mesa, estado.maxMesa))
		if #estado.mesa == 0 then nota("La mesa está vacía. Abre una carta del álbum y elige un precio.") end
		for i, m in ipairs(estado.mesa) do
			local f = fila(m.clave, Sobres.info(m.clave).nombre, "A la venta en $" .. fmt(m.precio), ORO)
			local b = boton(f, { Size = UDim2.new(0, 170, 0, 50), Position = UDim2.new(1, -180, 0, 13), Text = "Quitar de la mesa", BackgroundColor3 = Color3.fromRGB(60, 48, 110), TextColor3 = Color3.new(1, 1, 1) })
			b.Activated:Connect(function() local r = accion("quitarMesa", i); if r and r.ok then pintar() end end)
		end
	end

	pintar = function()
		for _, h in ipairs(cuerpo:GetChildren()) do h:Destroy() end
		local unicas, o = 0, otros()
		for _, n in ipairs(LISTAS[colec]) do local a, b = cuenta(n); if a + b > 0 or o[n] then unicas += 1 end end
		titulo.Text = string.format("📒 %s · %d / %d", nombreColec(colec), unicas, #LISTAS[colec])
		tabAlbum.BackgroundColor3 = vista == "album" and ORO or Color3.fromRGB(60, 48, 110); tabAlbum.TextColor3 = vista == "album" and FONDO or Color3.new(1, 1, 1)
		tabGradeo.BackgroundColor3 = vista == "gradeo" and ORO or Color3.fromRGB(60, 48, 110); tabGradeo.TextColor3 = vista == "gradeo" and FONDO or Color3.new(1, 1, 1)
		if vista == "album" then pintarAlbum() else pintarGradeo() end
	end

	-- si vienes de Gradeo al álbum, se ordena por precio (para encontrar rápido qué conviene gradear)
	tabAlbum.Activated:Connect(function() if vista == "gradeo" then ordenPor = "precio"; pagina = 1 end; vista = "album"; pintar() end)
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
