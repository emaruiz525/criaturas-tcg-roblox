--!nocheck
-- Card Shows (entrega 7), con las reglas de la web (src/data/cardshow.js y Game.js):
--   · Desde el nivel 3 llegan invitaciones a una sede según tu reputación ⭐ (9 sedes, de CDMX a la Expo Nacional).
--   · Te inscribes (cuota del stand) y armas tu maleta: cajas cerradas (3 espacios), cartas sueltas y gradeadas (1 cada una).
--   · El día del show viajas a un salón aparte: los visitantes llegan a tu stand, te ofrecen y tú regateas;
--     también puedes comprarle a los otros vendedores (regateando) y entrar al torneo del show.
--   · Al terminar: resumen, reputación ganada y lo que no vendiste regresa a tu tienda. Ese día cuenta como un día de tienda.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Sobres = require(Compartido:WaitForChild("Sobres"))
local Duelo = require(Compartido:WaitForChild("Duelo"))
local D = require(Compartido:WaitForChild("Datos"):WaitForChild("CardShows"))

local CardShow = {}

local SHOW_POR_ID = {}
for _, s in ipairs(D.SHOWS) do SHOW_POR_ID[s.id] = s end
local EL_ICON = { fuego = "🔥", agua = "💧", tierra = "🌿", aire = "🌪️", luz = "✨", sombra = "🌑" }
local FRASES = {
	browse = { "¡Cuántos stands! 🤩", "Vine desde lejos para esto", "Busco algo especial hoy", "Este show está enorme", "¿Ya viste lo que trae ese stand?" },
	ask = { "¿Cuánto por %s?", "Me interesa %s", "Oye, ¿y %s?", "Quiero %s, ¿le hacemos?" },
	deal = { "¡Trato hecho! 🤝", "¡Buenísimo, gracias!", "Justo lo que buscaba", "¡Me lo llevo!" },
	no = { "Mmm, muy caro, paso", "Ni modo, otro día", "Está bien caro…", "Mejor sigo viendo" },
	wait = { "¿Me atiendes? 🙋", "¿Hola? Quiero comprar", "Aquí espero…" },
	tired = { "Ya me cansé de esperar", "Nadie atiende este stand…" },
	vendor = { "¡Pásele, pásele!", "¡Gradeadas a buen precio!", "¡Llévele, llévele!", "Aquí tengo lo que buscas" },
}
local RONDAS_TORNEO = { "Cuartos de final", "Semifinal", "Gran final" }
local RIVALES = { "Toñito", "La Güera", "El Profe", "Memo", "Dani", "Chuy", "Valeria", "El Primo", "Sofi", "Beto", "Ximena", "Lalo" }
local CAJA = 10

local function r2(v) return math.floor(v * 100 + 0.5) / 100 end
local function r05(v) return math.max(0.5, math.floor(v * 2 + 0.5) / 2) end
local function hex(h) return Color3.fromHex((string.gsub(h, "#", ""))) end
local function una(lista) return lista[math.random(1, #lista)] end
local function frase(ciudad, clave, general)
	local f = ciudad and ciudad.frases and ciudad.frases[clave]
	if f and math.random() < 0.55 then return una(f) end
	return una(FRASES[general or clave])
end
local function articulo(s) return s.art == "la" and "la" or "el" end
local function alA(s) return s.art == "la" and "a la" or "al" end

-- ===== Regateo (web: nuevoTrato, contraoferta, nuevoPuestoPrecio) =====
local function nuevoTrato(valor, dem)
	local max = math.floor(valor * dem * (0.95 + math.random() * 0.35) * 2 + 0.5) / 2
	local oferta = math.max(0.5, math.floor(max * (0.68 + math.random() * 0.17) * 2 + 0.5) / 2)
	return { valor = valor, max = max, oferta = oferta, rondas = 0, paciencia = 3 }
end
local function contraoferta(t, precio)
	t.rondas += 1
	if precio <= t.oferta then return { acepta = true } end
	if precio <= t.max then
		local cerca = (precio - t.oferta) / math.max(0.5, t.max - t.oferta)
		if math.random() > cerca * 0.8 then return { acepta = true } end
	end
	if precio > t.max * 1.5 or t.rondas >= t.paciencia then return { seVa = true } end
	local sube = math.floor((t.oferta + (math.min(precio, t.max) - t.oferta) * (0.4 + math.random() * 0.3)) * 2 + 0.5) / 2
	t.oferta = math.max(t.oferta + 0.5, math.min(sube, t.max))
	return { nuevaOferta = t.oferta }
end
local function nuevoPuestoPrecio(valor)
	return { pide = math.floor(valor * (1.15 + math.random() * 0.45) * 2 + 0.5) / 2, minimo = math.floor(valor * (0.95 + math.random() * 0.2) * 2 + 0.5) / 2, intentos = 0 }
end

-- Invitación: casi siempre una de las 3 sedes más grandes que tu reputación permite (web: nuevaInvitacion)
local function nuevaInvitacion(p)
	local ok = {}
	for _, s in ipairs(D.SHOWS) do if (p.rep or 0) >= s.rep and s.id ~= (p.csUltimo or "") then table.insert(ok, s) end end
	if #ok == 0 then table.insert(ok, D.SHOWS[1]) end
	local top = {}
	for i = math.max(1, #ok - 2), #ok do table.insert(top, ok[i]) end
	local s = math.random() < 0.75 and una(top) or una(ok)
	return { id = s.id, dia = p.tienda.dia + 2, inscrito = false, maleta = { cajas = {}, sueltas = {}, gradeadas = {} } }
end

local function espacioUsado(m)
	local n = 0
	for _, c in pairs(m.cajas) do n += c * D.ESPACIO.caja end
	return n + #m.sueltas * D.ESPACIO.suelta + #m.gradeadas * D.ESPACIO.gradeada
end

-- Carta al azar de una rareza (para la mercancía de los otros vendedores)
local porRareza = {}
for n, c in pairs(Sobres.cartas) do
	if n <= 206 and c.en_sobres then porRareza[c.rareza] = porRareza[c.rareza] or {}; table.insert(porRareza[c.rareza], tostring(n)) end
end
local function cartaDeRareza(r) local l = porRareza[r] or porRareza.rara; return l[math.random(1, #l)] end

function CardShow.iniciar(deps)
	local Perfiles, Tienda, Progreso, Coleccion, Personas, Calle = deps.Perfiles, deps.Tienda, deps.Progreso, deps.Coleccion, deps.Personas, deps.Calle
	local resumen, remotos = deps.resumen, deps.remotos
	local fCS = Instance.new("RemoteFunction"); fCS.Name = "CardShow"; fCS.Parent = remotos
	local eCS = Instance.new("RemoteEvent"); eCS.Name = "CardShowEv"; eCS.Parent = remotos
	local shows = {} -- [Player] = show en curso

	local function asegurar(p)
		p.rep = p.rep or 0
		p.csHechos = p.csHechos or 0
	end
	local function sede(p) return p.cs and SHOW_POR_ID[p.cs.id] end
	local function valorSobre(p, tipo) return (p.mercado and p.mercado[tipo]) or Sobres.datos.sobres[tipo].mercado end
	local function demSuelta(clave, s)
		return s.demanda.sueltas * ((s.fav and Sobres.info(clave).carta.elemento == s.fav) and D.FAV_EXTRA or 1)
	end

	-- ===== Lo que viaja: regresar a la tienda lo que no se vendió =====
	local function regresarStock(j, p, st)
		if not st then return end
		p.tienda.cajas = p.tienda.cajas or {}
		for tipo, n in pairs(st.sobres) do
			local r = n
			while r > 0 do local c = math.min(CAJA, r); table.insert(p.tienda.cajas, { tipo = tipo, n = c }); r -= c end
		end
		for _, k in ipairs(st.sueltas) do p.coleccion[k] = (p.coleccion[k] or 0) + 1 end
		Coleccion.asegurar(p)
		for _, g in ipairs(st.gradeadas) do
			if #p.vitrina < Coleccion.MAX_VITRINA then table.insert(p.vitrina, g) else p.coleccion[g.clave] = (p.coleccion[g.clave] or 0) + 1 end
		end
		p.csStock = nil
		local t = Tienda.de(j)
		if t then t:cambioCajas(); t:pintarExhibicion() end
	end

	-- ===== Invitaciones (web: revisarInvitacion) =====
	local function revisar(j, p, alEntrar)
		asegurar(p)
		local t = Tienda.de(j)
		local avisar = t and t.avisar or function() end
		if p.csStock and not shows[j] then -- se salió a la mitad de un show: sus cosas regresan
			regresarStock(j, p, p.csStock)
			p.cs = nil; p.csProxima = p.tienda.dia + 2
			avisar("🎪 Regresaron a tu tienda las cosas que llevabas al Card Show")
		end
		if p.nivel < D.CS_NIVEL then return end
		local dia = p.tienda.dia
		if p.cs and dia > p.cs.dia then
			local s, fue = sede(p), p.cs.inscrito
			p.cs = nil; p.csProxima = dia + 1
			if fue and s then avisar(string.format("😢 Te perdiste %s %s. Te volverán a invitar pronto.", articulo(s), s.nombre)) end
		end
		if not p.cs and (p.csProxima == nil or dia >= p.csProxima) then
			p.cs = nuevaInvitacion(p)
			local s = sede(p)
			task.delay(alEntrar and 6 or 2.5, function()
				if j.Parent then avisar(string.format("📨 ¡Te invitaron %s %s (%s) el día %d! Revisa 🎪 Card Show", alA(s), s.nombre, s.ciudad, p.cs and p.cs.dia or dia + 2)) end
			end)
		end
		if p.cs and p.cs.inscrito and dia == p.cs.dia and t and t.abrirMenu then
			task.delay(alEntrar and 5 or 1.5, function() if j.Parent and not shows[j] then t.abrirMenu("cardshow") end end)
		end
	end
	CardShow.revisar = revisar

	-- ===== Vista del panel (invitación y maleta) =====
	local function vista(j, p)
		asegurar(p)
		local t = Tienda.de(j)
		local s = sede(p)
		local sedes = {}
		for _, x in ipairs(D.SHOWS) do table.insert(sedes, { ciudad = x.ciudad, nombre = x.nombre, rep = x.rep, ok = p.rep >= x.rep }) end
		local v = { rep = math.floor(p.rep), hechos = p.csHechos, nivel = p.nivel, nivelMin = D.CS_NIVEL, sedes = sedes, dia = p.tienda.dia, enShow = shows[j] ~= nil,
			proxima = p.csProxima and math.max(1, p.csProxima - p.tienda.dia) or 1, abierta = t and t.abierta }
		if s then
			local d = s.demanda
			local mas, mejor = "sobres", d.sobres
			for k, txt in pairs({ sueltas = "cartas sueltas", gradeadas = "gradeadas" }) do if d[k] > mejor then mejor = d[k]; mas = txt end end
			v.inv = { nombre = s.nombre, ciudad = s.ciudad, lugar = s.lugar, dia = p.cs.dia, faltan = p.cs.dia - p.tienda.dia, cuota = s.cuota, espacio = s.espacio,
				mas = mas == "sobres" and "sobres" or mas, fav = s.fav and (EL_ICON[s.fav] .. " " .. Duelo.EL_NOM[s.fav]) or nil, inscrito = p.cs.inscrito, articulo = articulo(s) }
			if p.cs.inscrito then
				local m = p.cs.maleta
				v.usado = espacioUsado(m)
				-- cajas cerradas que hay en la plataforma de entregas, por tipo
				local hay = {}
				for _, c in ipairs(p.tienda.cajas or {}) do if not c.mano and c.n >= CAJA then hay[c.tipo] = (hay[c.tipo] or 0) + 1 end end
				v.cajas = {}
				for _, tipo in ipairs({ "origen", "premium", "navidad" }) do
					if (hay[tipo] or 0) > 0 or (m.cajas[tipo] or 0) > 0 then
						table.insert(v.cajas, { tipo = tipo, nombre = Sobres.datos.sobres[tipo].corto, llevo = m.cajas[tipo] or 0, hay = hay[tipo] or 0, precio = r05(valorSobre(p, tipo) * s.demanda.sobres) })
					end
				end
				v.gradeadas = {}
				Coleccion.asegurar(p)
				for i, g in ipairs(p.vitrina) do
					table.insert(v.gradeadas, { i = i, clave = g.clave, nota = g.nota, precio = math.floor(g.valor * s.demanda.gradeadas + 0.5), llevo = table.find(m.gradeadas, i) ~= nil })
				end
				local ks = {}
				for k, n in pairs(p.coleccion) do if n > 0 and Sobres.info(k).rareza ~= "trofeo" then table.insert(ks, k) end end
				table.sort(ks, function(a, b) local va, vb = Sobres.info(a).valor, Sobres.info(b).valor; if va ~= vb then return va > vb end return a < b end)
				v.sueltas = {}
				for i = 1, math.min(40, #ks) do
					local k = ks[i]
					local llevo = 0
					for _, x in ipairs(m.sueltas) do if x == k then llevo += 1 end end
					table.insert(v.sueltas, { clave = k, tengo = p.coleccion[k], llevo = llevo, precio = r05(Coleccion.valorSuelta(k) * demSuelta(k, s)), fav = s.fav and Sobres.info(k).carta.elemento == s.fav })
				end
			end
		end
		return v
	end

	-- ===== El salón del show =====
	local function parte(props, padre)
		local q = Instance.new("Part"); q.Anchored = true; q.TopSurface = Enum.SurfaceType.Smooth; q.BottomSurface = Enum.SurfaceType.Smooth; q.Material = Enum.Material.SmoothPlastic
		for k, val in pairs(props) do q[k] = val end
		q.Parent = padre
		return q
	end
	local function cartel(base, texto, color, fondo)
		local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.PixelsPerStud = 30; g.Parent = base
		local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(0.94, 0.84); l.Position = UDim2.fromScale(0.03, 0.08); l.BackgroundTransparency = 1; l.TextScaled = true
		l.Font = Enum.Font.FredokaOne; l.TextColor3 = color or Color3.new(1, 1, 1); l.Text = texto; l.Parent = g
		if fondo then base.Color = fondo end
		return l
	end
	local function globo(npc, texto, seg)
		local cab = npc and npc:FindFirstChild("Head")
		if not cab then return end
		local b = cab:FindFirstChild("Globo"); if b then b:Destroy() end
		if not texto then return end
		b = Instance.new("BillboardGui"); b.Name = "Globo"; b.Size = UDim2.new(0, 210, 0, 50); b.StudsOffset = Vector3.new(0, 3.2, 0); b.AlwaysOnTop = true; b.MaxDistance = 70; b.Parent = cab
		local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1, 1); l.BackgroundColor3 = Color3.new(1, 1, 1); l.TextScaled = true; l.Font = Enum.Font.FredokaOne
		l.TextColor3 = Color3.fromRGB(27, 21, 56); l.Text = texto; l.Parent = b
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = l
		if seg then task.delay(seg, function() if b.Parent then b:Destroy() end end) end
	end
	local function prompt(padre, accion, objeto)
		local pp = Instance.new("ProximityPrompt"); pp.Style = Enum.ProximityPromptStyle.Custom; pp.ActionText = accion; pp.ObjectText = objeto
		pp.HoldDuration = 0; pp.MaxActivationDistance = 10; pp.RequiresLineOfSight = false; pp.Parent = padre
		return pp
	end

	-- Construye el salón (un lugar aparte, lejos de la calle). Devuelve el modelo, la entrada y los puntos de interés.
	local function construirSalon(j, sh, s, vend)
		local t = Tienda.de(j)
		local lote = t and t.lote or 1
		local B = Vector3.new(((lote - 1) % 6) * 150 - 375, 0, 400 + math.floor((lote - 1) / 6) * 150) -- lejos de la calle, sobre el terreno
		local m = Instance.new("Model"); m.Name = "CardShow_" .. j.Name
		m:SetAttribute("Dueno", j.UserId)
		local tema = s.tema
		local piso = { hex(tema.piso[1]), hex(tema.piso[2]) }
		for ix = 0, 6 do for iz = 0, 4 do
			parte({ Name = "Piso", Size = Vector3.new(12, 1, 13), Position = B + Vector3.new(-36 + ix * 12, 0.5, -26 + iz * 13), Color = piso[(ix + iz) % 2 + 1] }, m)
		end end
		parte({ Name = "Alfombra", Size = Vector3.new(84, 0.1, 7), Position = B + Vector3.new(0, 1.05, -2), Color = hex(tema.alfombra), Material = Enum.Material.Fabric, CanCollide = false }, m)
		parte({ Name = "AlfombraEntrada", Size = Vector3.new(8, 0.1, 30), Position = B + Vector3.new(0, 1.06, 15), Color = hex(tema.alfombra), Material = Enum.Material.Fabric, CanCollide = false }, m)
		local pared = hex(tema.pared)
		parte({ Name = "Fondo", Size = Vector3.new(86, 24, 1), Position = B + Vector3.new(0, 12, -33), Color = pared }, m)
		parte({ Name = "Izq", Size = Vector3.new(1, 24, 66), Position = B + Vector3.new(-42.5, 12, 0), Color = pared }, m)
		parte({ Name = "Der", Size = Vector3.new(1, 24, 66), Position = B + Vector3.new(42.5, 12, 0), Color = pared }, m)
		for _, lado in ipairs({ -1, 1 }) do parte({ Name = "Frente", Size = Vector3.new(36, 24, 1), Position = B + Vector3.new(lado * 25, 12, 33), Color = pared }, m) end
		parte({ Name = "Dintel", Size = Vector3.new(14, 10, 1), Position = B + Vector3.new(0, 19, 33), Color = pared }, m)
		local arco = hex(tema.arco)
		for _, lado in ipairs({ -1, 1 }) do parte({ Name = "Arco", Size = Vector3.new(1.6, 14, 1.6), Position = B + Vector3.new(lado * 7.2, 7.5, 32.4), Color = arco }, m) end
		parte({ Name = "ArcoArriba", Size = Vector3.new(16, 1.6, 1.6), Position = B + Vector3.new(0, 14.3, 32.4), Color = arco }, m)
		for _, x in ipairs({ -40, -20, 0, 20, 40 }) do -- tiras de luz arriba de las paredes
			parte({ Name = "Luz", Size = Vector3.new(14, 0.4, 0.4), Position = B + Vector3.new(x, 22, -32.3), Color = hex(tema.luz), Material = Enum.Material.Neon, CanCollide = false }, m)
		end
		local manta = parte({ Name = "Manta", Size = Vector3.new(44, 8, 0.4), CFrame = CFrame.lookAt(B + Vector3.new(0, 15, -32.2), B + Vector3.new(0, 15, 0)) }, m)
		cartel(manta, "🎪 " .. s.nombre .. "\n" .. s.ciudad .. " · " .. (s.lugar or ""), Color3.new(1, 1, 1), arco)
		local afuera = parte({ Name = "Letrero", Size = Vector3.new(14, 3, 0.4), CFrame = CFrame.lookAt(B + Vector3.new(0, 17, 33.8), B + Vector3.new(0, 17, 60)) }, m)
		cartel(afuera, s.nombre, Color3.new(1, 1, 1), arco)
		parte({ Name = "Explanada", Size = Vector3.new(40, 1, 20), Position = B + Vector3.new(0, 0.5, 43), Color = Color3.fromRGB(180, 180, 188), Material = Enum.Material.Pavement }, m)

		-- Tu stand (al centro, mirando a la entrada)
		local miMesa = parte({ Name = "MiStand", Size = Vector3.new(11, 3.4, 3), Position = B + Vector3.new(0, 2.7, -8), Color = Color3.fromRGB(108, 60, 224), Material = Enum.Material.Fabric }, m)
		parte({ Name = "Cubierta", Size = Vector3.new(11.4, 0.3, 3.4), Position = B + Vector3.new(0, 4.55, -8), Color = Color3.fromRGB(250, 248, 242) }, m)
		for _, x in ipairs({ -5.6, 5.6 }) do parte({ Name = "Poste", Size = Vector3.new(0.4, 9, 0.4), Position = B + Vector3.new(x, 5.5, -10), Color = Color3.fromRGB(46, 30, 96) }, m) end
		local lona = parte({ Name = "Lona", Size = Vector3.new(12, 2.4, 0.3), CFrame = CFrame.lookAt(B + Vector3.new(0, 9.4, -10), B + Vector3.new(0, 9.4, 10)) }, m)
		cartel(lona, "⭐ Tienda de " .. j.DisplayName, Color3.fromRGB(255, 210, 61), Color3.fromRGB(46, 30, 96))
		local pAtender = prompt(miMesa, "Atender visitante", "Tu stand")
		-- Torneo del show (al fondo)
		local esc = parte({ Name = "Torneo", Size = Vector3.new(12, 1.2, 6), Position = B + Vector3.new(0, 1.6, -28), Color = Color3.fromRGB(46, 30, 96) }, m)
		parte({ Name = "Borde", Size = Vector3.new(12.4, 0.3, 6.4), Position = B + Vector3.new(0, 2.25, -28), Color = Color3.fromRGB(255, 210, 61), Material = Enum.Material.Neon, CanCollide = false }, m)
		local cT = parte({ Name = "CartelTorneo", Size = Vector3.new(10, 2.2, 0.3), CFrame = CFrame.lookAt(B + Vector3.new(0, 6.5, -30.8), B + Vector3.new(0, 6.5, 0)) }, m)
		cartel(cT, "🏆 TORNEO DEL SHOW", Color3.fromRGB(46, 30, 96), Color3.fromRGB(255, 210, 61))
		local pTorneo = prompt(esc, "Entrar al torneo", "Torneo del show")
		pTorneo.MaxActivationDistance = 12

		-- Puestos de otros vendedores: 4 al fondo y 4 enfrente
		local puestos = {}
		local lugares = { { -30, -20, 1 }, { -16, -20, 1 }, { 16, -20, 1 }, { 30, -20, 1 }, { -30, 14, -1 }, { -16, 14, -1 }, { 16, 14, -1 }, { 30, 14, -1 } }
		for i, l in ipairs(lugares) do
			local v = vend[i]
			local c = B + Vector3.new(l[1], 0, l[2])
			local mira = Vector3.new(0, 0, l[3])
			local color = hex(v.color)
			local mesa = parte({ Name = "Puesto", Size = Vector3.new(9, 3.4, 3), CFrame = CFrame.lookAt(c + Vector3.new(0, 2.7, 0), c + Vector3.new(0, 2.7, 0) + mira), Color = color, Material = Enum.Material.Fabric }, m)
			parte({ Name = "Cubierta", Size = Vector3.new(9.4, 0.3, 3.4), Position = c + Vector3.new(0, 4.55, 0), Color = Color3.fromRGB(242, 242, 242) }, m)
			for k = 0, 5 do
				local q = parte({ Name = "Mercancia", Size = k % 3 == 0 and Vector3.new(0.9, 1.2, 0.2) or Vector3.new(0.7, 0.08, 0.95), CanCollide = false, CastShadow = false,
					Position = c + Vector3.new(-3.2 + k * 1.3, k % 3 == 0 and 5.3 or 4.75, (k % 2) * 0.4 * -l[3]), Color = ({ Color3.fromRGB(255, 122, 61), Color3.fromRGB(212, 160, 23), Color3.fromRGB(232, 232, 232), Color3.fromRGB(59, 155, 255) })[k % 4 + 1] }, m)
				if k % 3 == 0 then q.CFrame = CFrame.lookAt(q.Position, q.Position + mira) * CFrame.Angles(math.rad(-15), 0, 0) end
			end
			for _, dx in ipairs({ -4.6, 4.6 }) do parte({ Name = "Poste", Size = Vector3.new(0.3, 9, 0.3), Position = c + Vector3.new(dx, 5.5, -l[3] * 2), Color = Color3.fromRGB(59, 42, 30) }, m) end
			for _, cara in ipairs({ 1, -1 }) do
				local pl = c + Vector3.new(0, 9.4, -l[3] * 2 + cara * 0.12)
				local ln = parte({ Name = "Lona", Size = Vector3.new(9.6, 2.2, 0.1), CFrame = CFrame.lookAt(pl, pl + Vector3.new(0, 0, cara)), CanCollide = false }, m)
				cartel(ln, v.nombre .. " · " .. v.lema, Color3.new(1, 1, 1), color)
			end
			local pp = prompt(mesa, "Ver puesto", v.nombre)
			puestos[i] = { mesa = mesa, frente = c + Vector3.new(0, 3, l[3] * 3.2), atras = c + Vector3.new(0, 3, -l[3] * 2.2), mira = mira, prompt = pp, v = v }
		end
		m.Parent = workspace
		return { modelo = m, B = B, entrada = B + Vector3.new(0, 3.5, 26), miFrente = B + Vector3.new(0, 3, -4.8), pAtender = pAtender, pTorneo = pTorneo, puestos = puestos }
	end

	-- ===== Gente del show =====
	local function puntoPasillo(sh)
		local z = math.random() < 0.7 and (-5 + math.random() * 8) or (math.random() < 0.5 and -14 or 8)
		return sh.salon.B + Vector3.new((math.random() - 0.5) * 70, 3, z)
	end
	local function caminar(hum, destino)
		if hum and hum.Parent then hum:MoveTo(destino) end
	end
	local function hayStock(st)
		for _, n in pairs(st.sobres) do if n > 0 then return true end end
		return #st.sueltas > 0 or #st.gradeadas > 0
	end
	local function pickWant(sh, v)
		local st, s, p = sh.stock, sh.s, sh.p
		local d = s.demanda
		local ops = {}
		for k, n in pairs(st.sobres) do if n > 0 then table.insert(ops, { "sobres", d.sobres, k }) end end
		if #st.sueltas > 0 then table.insert(ops, { "suelta", d.sueltas * 1.2 }) end
		if #st.gradeadas > 0 then table.insert(ops, { "gradeada", d.gradeadas * (v.coleccionista and 2.5 or 1.1) }) end
		if #ops == 0 then return nil end
		local tot = 0; for _, o in ipairs(ops) do tot += o[2] end
		local r, o = math.random() * tot, ops[1]
		for _, x in ipairs(ops) do r -= x[2]; if r <= 0 then o = x; break end end
		if o[1] == "sobres" then
			local n = math.min(st.sobres[o[3]], 1 + math.random(0, 3))
			return { tipo = "sobres", pack = o[3], n = n, valor = valorSobre(p, o[3]) * n, dem = d.sobres, nombre = string.format("%d sobre%s %s", n, n > 1 and "s" or "", Sobres.datos.sobres[o[3]].corto) }
		elseif o[1] == "suelta" then
			table.sort(st.sueltas, function(a, b) return Coleccion.valorSuelta(a) * demSuelta(a, s) > Coleccion.valorSuelta(b) * demSuelta(b, s) end)
			local k = st.sueltas[math.random(1, math.min(4, #st.sueltas))]
			return { tipo = "suelta", clave = k, valor = Coleccion.valorSuelta(k), dem = demSuelta(k, s), nombre = Sobres.info(k).nombre }
		end
		local g = st.gradeadas[math.random(1, #st.gradeadas)]
		return { tipo = "gradeada", g = g, clave = g.clave, nota = g.nota, valor = g.valor, dem = d.gradeadas, nombre = Sobres.info(g.clave).nombre .. " " .. g.nota .. "/10" }
	end
	local function liberar(sh, v) if v.slot and sh.slots[v.slot] == v then sh.slots[v.slot] = nil end; v.slot = nil end
	local function aPasear(sh, v) liberar(sh, v); v.estado = "pasea"; v.espera = 0; caminar(v.hum, puntoPasillo(sh)); v.timer = 4 + math.random() * 4 end
	local function nuevoVisitante(sh)
		local x = (math.random() - 0.5) * 8
		local npc, hum = Personas.cliente(sh.salon.B + Vector3.new(x, 3.5, 27), math.random() < 0.2) -- aparecen entrando por el arco
		if not npc then return end
		npc.Parent = sh.salon.modelo
		local v = { npc = npc, hum = hum, estado = "pasea", visitas = 0, timer = 3, coleccionista = math.random() < 0.25 }
		table.insert(sh.gente, v)
		caminar(hum, puntoPasillo(sh))
	end
	local SLOTS = { -3.5, 0, 3.5 }

	local function estadoShow(sh)
		local esperando = 0
		for _, v in ipairs(sh.gente) do if v.estado == "espera" then esperando += 1 end end
		local vendido = 0; for _, x in ipairs(sh.ventas) do vendido += x.precio end
		return { nombre = sh.s.nombre, ciudad = sh.s.ciudad, restante = math.max(0, math.floor(D.DURACION - sh.t)), esperando = esperando, vendido = r2(vendido), ventas = #sh.ventas, cerrando = sh.t >= D.DURACION }
	end

	local function terminar(sh)
		if sh.fin then return end
		sh.fin = true
		local j, p, s = sh.j, sh.p, sh.s
		local v, c, valor = 0, 0, 0
		for _, x in ipairs(sh.ventas) do v += x.precio; valor += x.valor end
		for _, x in ipairs(sh.compras) do c += x.precio end
		p.rep = (p.rep or 0) + 5; p.csHechos = (p.csHechos or 0) + 1
		local st = sh.stock
		local quedan = #st.sueltas + #st.gradeadas
		for _, n in pairs(st.sobres) do quedan += n end
		for _, g in ipairs(sh.gente) do globo(g.npc, nil); caminar(g.hum, sh.salon.B + Vector3.new(0, 3, 45)) end
		eCS:FireClient(j, "fin", {
			nombre = s.nombre, ventas = #sh.ventas, vendido = r2(v), sobreValor = r2(v - valor), compras = #sh.compras, gastado = r2(c), cuota = s.cuota,
			rep = math.floor(p.rep) - math.floor(sh.repAntes), repTotal = math.floor(p.rep), quedan = quedan, torneo = sh.torneoTexto,
			ciudades = p.rep >= 25 and sh.repAntes < 25,
		})
	end

	local function volver(j)
		local sh = shows[j]
		if not sh then return end
		if not sh.fin then terminar(sh) end
		local p = sh.p
		regresarStock(j, p, sh.stock)
		p.csUltimo = sh.s.id
		p.cs = nil; p.csProxima = p.tienda.dia + 3 + math.random(0, 1)
		p.tienda.dia += 1 -- el día del show cuenta como un día
		shows[j] = nil
		if sh.salon.modelo then sh.salon.modelo:Destroy() end
		local t = Tienda.de(j)
		if t and j.Character then j.Character:PivotTo(CFrame.new(t.spawn)) end
		if t then t:emitir() end
		revisar(j, p, false)
		task.spawn(Perfiles.guardar, j, false)
	end

	-- Ciclo del show: llega gente, pasea, algunos van a tu stand y esperan
	local function correr(sh)
		local spawnT = 0
		while not sh.fin and sh.j.Parent and shows[sh.j] == sh do
			task.wait(0.5)
			sh.t += 0.5
			local abierto = sh.t < D.DURACION
			local objetivo = math.floor(12 * sh.s.gente + 0.5)
			spawnT -= 0.5
			if abierto and spawnT <= 0 and #sh.gente < objetivo then task.spawn(nuevoVisitante, sh); spawnT = 1.5 + math.random() * 1.5 end
			if not abierto and not sh.avisoCierre then
				sh.avisoCierre = true
				sh.t2 = 0
				if sh.avisar then sh.avisar("🔔 El Card Show está cerrando. Atiende a los últimos.") end
			end
			for i = #sh.gente, 1, -1 do
				local v = sh.gente[i]
				if not v.npc.Parent then table.remove(sh.gente, i); continue end
				v.timer -= 0.5
				if v.estado == "pasea" and v.timer <= 0 then
					local libre
					for k = 1, 3 do if not sh.slots[k] then libre = k; break end end
					if abierto and libre and hayStock(sh.stock) and math.random() < 0.38 and v.visitas < 2 then
						sh.slots[libre] = v; v.slot = libre; v.visitas += 1; v.estado = "vaStand"; v.timer = 7
						caminar(v.hum, sh.salon.miFrente + Vector3.new(SLOTS[libre], 0, 0))
					elseif not abierto then
						v.estado = "sale"; caminar(v.hum, sh.salon.B + Vector3.new(0, 3, 30)); v.timer = 8
					elseif math.random() < 0.4 then
						local pu = sh.salon.puestos[math.random(1, #sh.salon.puestos)]
						caminar(v.hum, pu.frente + Vector3.new((math.random() - 0.5) * 4, 0, 0)); v.timer = 5 + math.random() * 4
						if math.random() < 0.3 then globo(v.npc, frase(sh.s, "browse"), 3) end
					else
						caminar(v.hum, puntoPasillo(sh)); v.timer = 4 + math.random() * 4
					end
				elseif v.estado == "vaStand" then
					local raiz = v.npc:FindFirstChild("HumanoidRootPart")
					local llego = raiz and (raiz.Position - (sh.salon.miFrente + Vector3.new(SLOTS[v.slot], 0, 0))).Magnitude < 3.5
					if llego or v.timer <= 0 then
						v.want = pickWant(sh, v)
						if not v.want then aPasear(sh, v)
						else
							v.estado = "espera"; v.espera = 35; v.trato = nuevoTrato(v.want.valor, v.want.dem)
							if raiz then raiz.CFrame = CFrame.lookAt(raiz.Position, Vector3.new(sh.salon.B.X + SLOTS[v.slot], raiz.Position.Y, sh.salon.B.Z - 8)) end
							globo(v.npc, string.format(una(FRASES.ask), v.want.nombre))
							if sh.avisar then sh.avisar("🙋 Alguien quiere comprar en tu stand: toca «Atender visitante»") end
						end
					end
				elseif v.estado == "espera" then
					if not (sh.trato and sh.trato.v == v) then
						v.espera -= 0.5
						if v.espera < 12 and not v.avisado then v.avisado = true; globo(v.npc, una(FRASES.wait)) end
						if v.espera <= 0 then globo(v.npc, una(FRASES.tired), 3); aPasear(sh, v) end
					end
				elseif v.estado == "sale" and v.timer <= 0 then
					v.npc:Destroy(); table.remove(sh.gente, i)
				end
			end
			for _, pu in ipairs(sh.salon.puestos) do
				pu.globoT = (pu.globoT or math.random(3, 10)) - 0.5
				if pu.globoT <= 0 then pu.globoT = 8 + math.random() * 10; if math.random() < 0.5 then globo(pu.npc, frase(sh.s, "vendor"), 4) end end
			end
			local alguien = false
			for _, v in ipairs(sh.gente) do if v.estado == "espera" or v.estado == "vaStand" then alguien = true end end
			if not abierto and not alguien and not sh.trato then
				sh.t2 = (sh.t2 or 0) + 0.5
				if sh.t2 > 3 or #sh.gente == 0 then terminar(sh) end
			end
			if math.floor(sh.t * 2) % 2 == 0 then eCS:FireClient(sh.j, "estado", estadoShow(sh)) end
		end
	end

	local function entrar(j, p)
		local t = Tienda.de(j)
		local s = sede(p)
		if not s or not p.cs.inscrito then return false, "No estás inscrito en un Card Show" end
		if p.tienda.dia < p.cs.dia then return false, "El show es el día " .. p.cs.dia end
		if t and t.abierta then return false, "Cierra tu tienda primero: el día del show tu tienda no abre" end
		if shows[j] then return false, "Ya estás en el show" end
		-- Sacar de la tienda lo que va en la maleta
		local m = p.cs.maleta
		local st = { sobres = {}, sueltas = {}, gradeadas = {} }
		for tipo, n in pairs(m.cajas) do
			for _ = 1, n do
				for i, c in ipairs(p.tienda.cajas) do
					if c.tipo == tipo and not c.mano and c.n >= CAJA then table.remove(p.tienda.cajas, i); st.sobres[tipo] = (st.sobres[tipo] or 0) + c.n; break end
				end
			end
		end
		for _, k in ipairs(m.sueltas) do
			if (p.coleccion[k] or 0) > 0 then p.coleccion[k] -= 1; if p.coleccion[k] <= 0 then p.coleccion[k] = nil end; table.insert(st.sueltas, k) end
		end
		local idx = table.clone(m.gradeadas); table.sort(idx, function(a, b) return a > b end)
		for _, i in ipairs(idx) do if p.vitrina[i] then table.insert(st.gradeadas, table.remove(p.vitrina, i)) end end
		p.csStock = st
		if t then t:cambioCajas(); t:pintarExhibicion() end
		-- Vendedores: los de la ciudad primero y luego los generales
		local vend = {}
		for _, v in ipairs(s.vendedores or {}) do table.insert(vend, { nombre = v[1], lema = v[2], color = v[3] }) end
		local gen = table.clone(D.VENDEDORES)
		for i = #gen, 2, -1 do local k = math.random(1, i); gen[i], gen[k] = gen[k], gen[i] end
		for _, v in ipairs(gen) do if #vend >= 8 then break end table.insert(vend, v) end
		local sh = { j = j, p = p, s = s, stock = st, gente = {}, slots = {}, ventas = {}, compras = {}, t = 0, repAntes = p.rep or 0, avisar = t and t.avisar }
		sh.salon = construirSalon(j, sh, s, vend)
		-- mercancía de cada puesto: 3 cartas raras o mejores, algunas gradeadas
		for _, pu in ipairs(sh.salon.puestos) do
			pu.items = {}
			for _ = 1, 3 do
				local r = math.random()
				local rar = r < 0.05 and "mitica" or r < 0.25 and "dia_de_muertos" or r < 0.5 and "arte_especial" or r < 0.75 and "despertar" or "rara"
				local k = cartaDeRareza(rar)
				local nota = math.random() < 0.4 and math.max(6, math.random(6, 10)) or 0
				local valor = nota > 0 and Coleccion.valorGradeada(k, nota) or Coleccion.valorSuelta(k)
				local precio = nuevoPuestoPrecio(valor)
				table.insert(pu.items, { clave = k, nota = nota, valor = valor, pide = precio.pide, minimo = precio.minimo, intentos = 0 })
			end
			task.spawn(function()
				local npc = Personas.cliente(pu.atras, false)
				if npc then
					npc.Parent = sh.salon.modelo
					local raiz = npc:FindFirstChild("HumanoidRootPart")
					if raiz then raiz.Anchored = true; raiz.CFrame = CFrame.lookAt(pu.atras, pu.atras + pu.mira) end
					pu.npc = npc
				end
			end)
			pu.prompt.Triggered:Connect(function(quien) if quien == j then eCS:FireClient(j, "abrirPuesto", table.find(sh.salon.puestos, pu)) end end)
		end
		sh.salon.pAtender.Triggered:Connect(function(quien) if quien == j then eCS:FireClient(j, "atender") end end)
		sh.salon.pTorneo.Triggered:Connect(function(quien) if quien == j then eCS:FireClient(j, "torneo") end end)
		shows[j] = sh
		if j.Character then j.Character:PivotTo(CFrame.lookAt(sh.salon.entrada, sh.salon.entrada + Vector3.new(0, 0, -1))) end
		if sh.avisar then sh.avisar("🎪 " .. (s.saludo or "¡Llegaste!") .. " Atiende tu stand y date una vuelta por los puestos.") end
		task.spawn(correr, sh)
		return true
	end

	-- Vista del trato de venta
	local function vistaTrato(sh)
		local tr = sh.trato
		local w, t = tr.v.want, tr.v.trato
		return { nombre = w.nombre, tipo = w.tipo, clave = w.clave, nota = w.nota, pack = w.pack, n = w.n, oferta = t.oferta, precio = tr.precio,
			tienda = r05(w.valor), lo = r05(w.valor * w.dem * 0.95), hi = r05(w.valor * w.dem * 1.3), intentos = t.paciencia - t.rondas, msg = tr.msg, cerrado = tr.cerrado }
	end
	local function paso(v) return v < 10 and 0.5 or v < 50 and 1 or v < 200 and 5 or 10 end
	local function vistaPuesto(sh, i)
		local pu = sh.salon.puestos[i]
		local items = {}
		for k, it in ipairs(pu.items) do
			local inf = Sobres.info(it.clave)
			table.insert(items, { k = k, clave = it.clave, nombre = inf.nombre, nota = it.nota, valor = it.valor, pide = it.pide, vendido = it.vendido, enojado = it.enojado,
				intentos = it.intentos, tengo = sh.p.coleccion[it.clave] or 0, rareza = inf.rarezaNombre })
		end
		return { i = i, nombre = pu.v.nombre, lema = pu.v.lema, items = items }
	end

	fCS.OnServerInvoke = function(j, accion, a, b)
		local p = Perfiles.cargados[j]
		if not p then return { ok = false, error = "Tu partida aún no carga" } end
		asegurar(p)
		local t = Tienda.de(j)
		local sh = shows[j]
		local res = { ok = true }
		if accion == "ver" then
			-- nada: solo regresa la vista
		elseif accion == "inscribir" then
			local s = sede(p)
			if not s or p.cs.inscrito then return { ok = false, error = "No hay invitación" } end
			if p.dinero < s.cuota then return { ok = false, error = "Necesitas $" .. s.cuota .. " para el stand" } end
			p.dinero = r2(p.dinero - s.cuota); p.cs.inscrito = true
			res.msg = p.tienda.dia >= p.cs.dia and "✅ ¡Inscrito! Arma tu maleta y toca «Ir al Card Show»" or "✅ ¡Inscrito! Ahora prepara tu maleta"
		elseif accion == "caja" or accion == "suelta" or accion == "gradeada" then
			local s = sede(p)
			if not s or not p.cs.inscrito or sh then return { ok = false, error = "Primero inscríbete" } end
			local m = p.cs.maleta
			if accion == "caja" then
				if typeof(a) ~= "string" or not Sobres.datos.sobres[a] then return { ok = false } end
				local d = b == 1 and 1 or -1
				local n = (m.cajas[a] or 0) + d
				local hay = 0
				for _, c in ipairs(p.tienda.cajas or {}) do if c.tipo == a and not c.mano and c.n >= CAJA then hay += 1 end end
				if n < 0 then return { ok = false } end
				if d > 0 and n > hay then return { ok = false, error = "No tienes más cajas cerradas de ese sobre en tu plataforma de entregas" } end
				if d > 0 and espacioUsado(m) + D.ESPACIO.caja > s.espacio then return { ok = false, error = "Ya no cabe en tu maleta" } end
				m.cajas[a] = n
			elseif accion == "suelta" then
				if typeof(a) ~= "string" or not pcall(Sobres.info, a) then return { ok = false } end
				if b == 1 then
					local llevo = 0; for _, x in ipairs(m.sueltas) do if x == a then llevo += 1 end end
					if (p.coleccion[a] or 0) <= llevo then return { ok = false, error = "No tienes más copias" } end
					if espacioUsado(m) + 1 > s.espacio then return { ok = false, error = "Ya no cabe en tu maleta" } end
					table.insert(m.sueltas, a)
				else
					local i = table.find(m.sueltas, a); if i then table.remove(m.sueltas, i) end
				end
			else
				local i = tonumber(a)
				if not i or not p.vitrina[i] then return { ok = false } end
				local k = table.find(m.gradeadas, i)
				if k then table.remove(m.gradeadas, k)
				else
					if espacioUsado(m) + 1 > s.espacio then return { ok = false, error = "Ya no cabe en tu maleta" } end
					table.insert(m.gradeadas, i)
				end
			end
		elseif accion == "noIr" then
			if p.cs and not sh then p.cs = nil; p.csProxima = p.tienda.dia + 2; res.msg = "No fuiste al Card Show. Te volverán a invitar pronto." end
		elseif accion == "ir" then
			local ok, err = entrar(j, p)
			if not ok then return { ok = false, error = err } end
			res.cerrar = true
		elseif accion == "terminar" then
			if sh and not sh.fin then
				for _, v in ipairs(sh.gente) do if v.estado == "espera" then globo(v.npc, una(FRASES.no), 3) end end
				terminar(sh)
			end
			return { ok = true }
		elseif accion == "volver" then
			volver(j)
			return { ok = true, perfil = resumen(p, j) }
		elseif accion == "atender" then
			if not sh or sh.fin then return { ok = false } end
			local mejor
			for _, v in ipairs(sh.gente) do if v.estado == "espera" and (not mejor or v.espera < mejor.espera) then mejor = v end end
			if not mejor then return { ok = false, error = "Todavía nadie se acerca a tu stand. ¡Ya vendrán!" } end
			local w, tt = mejor.want, mejor.trato
			sh.trato = { v = mejor, precio = math.floor(math.max(tt.oferta, w.valor * w.dem) * 2 + 0.5) / 2 }
			return { ok = true, trato = vistaTrato(sh) }
		elseif accion == "venta" then
			local tr = sh and sh.trato
			if not tr or tr.cerrado then return { ok = false } end
			local v = tr.v
			local w, tt = v.want, v.trato
			local function cerrarTr() sh.trato = nil end
			if a == "menos" then tr.precio = math.max(0.5, math.floor((tr.precio - paso(tr.precio)) * 2 + 0.5) / 2); return { ok = true, trato = vistaTrato(sh) }
			elseif a == "mas" then tr.precio = math.floor((tr.precio + paso(tr.precio)) * 2 + 0.5) / 2; return { ok = true, trato = vistaTrato(sh) }
			elseif a == "salir" then cerrarTr(); return { ok = true } -- el visitante sigue esperando
			elseif a == "no" then cerrarTr(); globo(v.npc, una(FRASES.no), 3); aPasear(sh, v); return { ok = true, cerrado = true } end
			local precio = a == "acepta" and tt.oferta or tr.precio
			if a ~= "acepta" then
				local r = contraoferta(tt, tr.precio)
				if r.seVa then
					tr.cerrado = true; cerrarTr(); globo(v.npc, una(FRASES.no), 3); aPasear(sh, v); p.rep = math.max(0, (p.rep or 0) - 1)
					return { ok = true, cerrado = true, msg = "😤 Se fue: pediste demasiado" }
				elseif not r.acepta then
					tr.msg = string.format("«Mmm… te doy $%s» (le quedan %d intento%s)", Coleccion.fmt(r.nuevaOferta), tt.paciencia - tt.rondas, tt.paciencia - tt.rondas == 1 and "" or "s")
					return { ok = true, trato = vistaTrato(sh) }
				end
			end
			-- ¡Vendido!
			local st = sh.stock
			if w.tipo == "sobres" then st.sobres[w.pack] -= w.n
			elseif w.tipo == "suelta" then local i = table.find(st.sueltas, w.clave); if i then table.remove(st.sueltas, i) end
			else local i = table.find(st.gradeadas, w.g); if i then table.remove(st.gradeadas, i) end end
			p.dinero = r2(p.dinero + precio)
			local ref = w.valor * w.dem
			local puntos = precio < w.valor * 0.8 and 0 or (precio >= w.valor and precio <= ref * 1.15) and 2 or 1
			p.rep = math.floor(((p.rep or 0) + puntos * math.min(1, w.valor / 5)) * 10 + 0.5) / 10
			table.insert(sh.ventas, { nombre = w.nombre, precio = precio, valor = w.valor })
			Progreso.darXP(p, w.tipo == "gradeada" and 15 or 6, t and t.alSubir)
			globo(v.npc, una(FRASES.deal), 3); v.visitas = 9; aPasear(sh, v)
			cerrarTr()
			return { ok = true, cerrado = true, msg = string.format("🤝 ¡Vendido en $%s!%s", Coleccion.fmt(precio), precio > w.valor and string.format(" (+$%s sobre su valor en tienda)", Coleccion.fmt(r05(precio - w.valor))) or ""), perfil = resumen(p, j) }
		elseif accion == "puesto" then
			if not sh then return { ok = false } end
			local i = tonumber(a)
			if not i or not sh.salon.puestos[i] then return { ok = false } end
			return { ok = true, puesto = vistaPuesto(sh, i) }
		elseif accion == "comprar" then
			if not sh then return { ok = false } end
			local i = tonumber(a)
			local pu = i and sh.salon.puestos[i]
			local it = pu and pu.items[tonumber(b and b.k) or 0]
			if not it or it.vendido then return { ok = false, error = "Ya no está" } end
			local modo, oferta = b.modo, tonumber(b.oferta)
			if modo == "ofrece" then
				if it.enojado then return { ok = false, error = "Ya no te rebaja nada" } end
				if not oferta or oferta <= 0 then return { ok = false } end
				oferta = math.min(it.pide, r05(oferta))
				if oferta < it.minimo then
					it.intentos += 1
					if it.intentos >= 3 then it.enojado = true; return { ok = true, puesto = vistaPuesto(sh, i), msg = "«Ya no te rebajo nada. Si la quieres, son $" .. Coleccion.fmt(it.pide) .. "»" } end
					it.pide = math.max(it.minimo, math.floor((it.pide - (it.pide - oferta) * (0.3 + math.random() * 0.3)) * 2 + 0.5) / 2)
					return { ok = true, puesto = vistaPuesto(sh, i), msg = "«No, no… lo menos que te la dejo es $" .. Coleccion.fmt(it.pide) .. "»" .. (it.intentos == 2 and "\n⚠️ Último intento: si vuelves a ofrecer menos, ya no te rebaja" or "") }
				end
			end
			local precio = modo == "ofrece" and oferta or it.pide
			if p.dinero < precio then return { ok = false, error = "No te alcanza" } end
			if it.nota > 0 and #p.vitrina + #sh.stock.gradeadas >= Coleccion.MAX_VITRINA then return { ok = false, error = "Tu vitrina ya está llena (6). Vende alguna gradeada primero." } end
			p.dinero = r2(p.dinero - precio); it.vendido = true
			if it.nota > 0 then table.insert(sh.stock.gradeadas, { id = p.sigId or 1, clave = it.clave, nota = it.nota, valor = it.valor }); p.sigId = (p.sigId or 1) + 1
			else table.insert(sh.stock.sueltas, it.clave) end
			table.insert(sh.compras, { nombre = Sobres.info(it.clave).nombre, precio = precio, valor = it.valor })
			return { ok = true, puesto = vistaPuesto(sh, i), msg = string.format("¡Es tuya por $%s!%s", Coleccion.fmt(precio), precio < it.valor and " Buen negocio 👌" or ""), perfil = resumen(p, j) }
		elseif accion == "torneo" then
			if not sh or sh.fin then return { ok = false } end
			if sh.torneoHecho then return { ok = false, error = "Ya jugaste el torneo de este show" } end
			local r = sh.torneoRonda or 0
			local ok, err = Calle.dueloBot(j, { nombre = RIVALES[math.random(1, #RIVALES)], titulo = "Torneo · " .. RONDAS_TORNEO[r + 1], fuerza = Duelo.FUERZA.torneo[r + 1],
				alTerminar = function(gano, rendido)
					if rendido then sh.torneoHecho = true; sh.torneoTexto = "Te retiraste del torneo"; return "Te retiraste del torneo: sin premio" end
					if not gano then
						sh.torneoHecho = true
						Progreso.darXP(p, 10 + r * 10, t and t.alSubir)
						if r == 2 then
							p.sobresRegalo.origen = (p.sobresRegalo.origen or 0) + 1; p.rep += 3
							sh.torneoTexto = "🥈 Subcampeón del torneo"
							return "🥈 Subcampeón: sobre Origen de regalo · +3 ⭐ · +" .. (10 + r * 10) .. " XP"
						end
						sh.torneoTexto = "Quedaste en " .. RONDAS_TORNEO[r + 1]
						return "Quedaste en " .. RONDAS_TORNEO[r + 1] .. " · +" .. (10 + r * 10) .. " XP"
					end
					if r < 2 then
						sh.torneoRonda = r + 1
						Progreso.darXP(p, 10, t and t.alSubir)
						return "¡Pasas a " .. RONDAS_TORNEO[r + 2] .. "! Vuelve al escenario del torneo · +10 XP"
					end
					sh.torneoHecho = true
					p.sobresRegalo.premium = (p.sobresRegalo.premium or 0) + 1; p.dinero = r2(p.dinero + 50); p.rep += 6
					p.trofeos = (p.trofeos or 0) + 1
					Progreso.darXP(p, 40, t and t.alSubir)
					sh.torneoTexto = "🏆 ¡Campeón del torneo!"
					return "🏆 ¡CAMPEÓN! Sobre Premium de regalo · $50 · +6 ⭐ · +40 XP"
				end })
			if not ok then return { ok = false, error = err } end
			return { ok = true }
		else
			return { ok = false, error = "Acción inválida" }
		end
		res.vista = vista(j, p)
		res.perfil = resumen(p, j)
		if t then t:emitir() end
		return res
	end

	Players.PlayerRemoving:Connect(function(j)
		local sh = shows[j]
		if sh then
			sh.fin = true
			-- lo que llevaba ya está guardado en su partida (csStock) y regresa a su tienda al volver a entrar
			if sh.salon.modelo then sh.salon.modelo:Destroy() end
			shows[j] = nil
		end
	end)
	CardShow.enShow = function(j) return shows[j] ~= nil end
end

return CardShow
