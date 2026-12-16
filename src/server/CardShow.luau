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
local Seguro = require(script.Parent:WaitForChild("Seguro"))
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
local JUGADORES_TORNEO = 8
local vistaTorneo, premioTorneo -- adelante
local RIVALES = { "Toñito", "La Güera", "El Profe", "Memo", "Dani", "Chuy", "Valeria", "El Primo", "Pau", "Rodo", "Ximena", "Lalo" }
local CAJA = 10
local SUELTAS_POR_CARPETA = 10 -- las sueltas viajan en carpetas: 10 cartas = 1 espacio de la maleta
local MAX_SUELTAS_LISTA = 160

local function r2(v) return math.floor(v * 100 + 0.5) / 100 end
local function r05(v) return math.max(0.5, math.floor(v * 2 + 0.5) / 2) end
-- Precio «bonito»: desde $10 en pesos enteros (nada de $21.50), abajo de $10 en medios
local function redondo(v) if v >= 9.75 then return math.floor(v + 0.5) end return r05(v) end
local function paso(v) return v < 10 and 0.5 or v < 50 and 1 or v < 200 and 5 or 10 end
-- Sube/baja al siguiente escalón exacto: 8.5 → 9 → 9.5 → 10 → 11 … (los decimales se emparejan)
local function subir(v) local s = paso(v); return redondo((math.floor(v / s + 1e-6) + 1) * s) end
local function bajar(v) local s = paso(v - 0.01); return math.max(0.5, redondo((math.ceil(v / s - 1e-6) - 1) * s)) end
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
	local max = redondo(valor * dem * (0.95 + math.random() * 0.35))
	local oferta = math.min(max, redondo(max * (0.68 + math.random() * 0.17)))
	return { valor = valor, max = max, oferta = oferta, rondas = 0, paciencia = 3 + (math.random() < 0.4 and 1 or 0) }
end
-- Ya no acepta casi siempre: mientras más cerca de su máximo pidas, menos probable que diga que sí;
-- muchas veces contraoferta (sube un poco) y si te pasas de su máximo o se le acaba la paciencia, se va.
local function contraoferta(t, precio)
	t.rondas += 1
	if precio <= t.oferta then return { acepta = true } end
	if precio <= t.max then
		local cerca = (precio - t.oferta) / math.max(0.5, t.max - t.oferta) -- 0 = lo que ofrece, 1 = su máximo
		local prob = 0.55 * (1 - cerca) ^ 1.4 + (t.rondas >= 2 and 0.12 or 0)
		if precio - t.oferta <= paso(t.oferta) then prob = math.max(prob, 0.6) end -- ya casi: suele cerrar
		if math.random() < prob then return { acepta = true } end
	end
	if precio > t.max * 1.5 or t.rondas >= t.paciencia then return { seVa = true } end
	local sube = redondo(t.oferta + (math.min(precio, t.max) - t.oferta) * (0.3 + math.random() * 0.35))
	t.oferta = math.min(t.max, math.max(subir(t.oferta), sube))
	return { nuevaOferta = t.oferta }
end
local function nuevoPuestoPrecio(valor)
	return { pide = redondo(valor * (1.15 + math.random() * 0.45)), minimo = redondo(valor * (0.95 + math.random() * 0.2)), intentos = 0 }
end

-- Invitación: casi siempre una de las 3 sedes más grandes que tu reputación permite (web: nuevaInvitacion)
local function nuevaInvitacion(p)
	local ok = {}
	for _, s in ipairs(D.SHOWS) do if (p.rep or 0) >= s.rep and s.id ~= (p.csUltimo or "") then table.insert(ok, s) end end
	if #ok == 0 then table.insert(ok, D.SHOWS[1]) end
	local top = {}
	for i = math.max(1, #ok - 2), #ok do table.insert(top, ok[i]) end
	local s = math.random() < 0.75 and una(top) or una(ok)
	return { id = s.id, dia = p.tienda.dia + 2, inscrito = false, maleta = { cajasObj = {}, sueltas = {}, gradeadas = {} } }
end

-- La maleta guarda las cosas de verdad: las cajas salen de la plataforma (o de tus manos) y las gradeadas
-- salen de la vitrina o de «gradeadas listas», así ya no se pueden vender mientras esperas el show.
local function normalizarMaleta(m)
	m.cajasObj = m.cajasObj or {}
	m.cajas = nil -- formato anterior: solo contaba cajas que seguían en la plataforma
	m.sueltas = m.sueltas or {}
	local g = {}
	for _, x in ipairs(m.gradeadas or {}) do if type(x) == "table" then table.insert(g, x) end end -- los números viejos eran posiciones de la vitrina: siguen ahí
	m.gradeadas = g
end
local function espacioUsado(m)
	return #m.cajasObj * D.ESPACIO.caja + math.ceil(#m.sueltas / SUELTAS_POR_CARPETA) * D.ESPACIO.suelta + #m.gradeadas * D.ESPACIO.gradeada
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
	CardShow._shows = shows -- para las pruebas del simulador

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
			if #p.vitrina < Coleccion.maxVitrina(p) then table.insert(p.vitrina, g) else table.insert(p.gradeListas, g) end -- sin perder la calificación
		end
		p.csStock = nil
		local t = Tienda.de(j)
		if t then t:cambioCajas(); t:pintarExhibicion() end
	end

	-- Lo que estaba en la maleta (sin haber ido al show) regresa a su lugar
	local function devolverMaleta(j, p)
		local m = p.cs and p.cs.maleta
		if not m then return end
		normalizarMaleta(m)
		p.tienda.cajas = p.tienda.cajas or {}
		for _, c in ipairs(m.cajasObj) do c.mano = nil; c.lleva = nil; table.insert(p.tienda.cajas, c) end
		Coleccion.asegurar(p)
		for _, g in ipairs(m.gradeadas) do
			local o = g.origen; g.origen = nil
			if o == "vitrina" and #p.vitrina < Coleccion.maxVitrina(p) then table.insert(p.vitrina, g) else table.insert(p.gradeListas, g) end
		end
		m.cajasObj, m.gradeadas, m.sueltas = {}, {}, {}
		local t = Tienda.de(j)
		if t then t:cambioCajas(); t:pintarExhibicion() end
	end

	-- ===== Invitaciones (web: revisarInvitacion) =====
	local function revisar(j, p, alEntrar, desdeResumen)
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
			devolverMaleta(j, p)
			p.cs = nil; p.csProxima = dia + 1
			if fue and s then avisar(string.format("😢 Te perdiste %s %s. Te volverán a invitar pronto.", articulo(s), s.nombre)) end
		end
		if not p.cs and (p.csProxima == nil or dia >= p.csProxima) then
			p.cs = nuevaInvitacion(p)
			local s = sede(p)
			task.delay(alEntrar and 6 or 2.5, function()
				if j.Parent then avisar(string.format("📨 ¡Te invitaron %s %s (%s) el día %d! Revisa 🎪 Card Show", alA(s), s.nombre, s.ciudad, p.cs and p.cs.dia or dia + 2)) end
				-- 7.16: la primera vez se explica qué es un Card Show
				if j.Parent and t and t.explicar then
					t:explicar("cardshow", "🎪", "¡Te invitaron a un Card Show!", "Un Card Show es una feria de cartas en otra ciudad. Te inscribes, llenas tu maleta con sobres y cartas de tu colección y, el día del show, pones tu puesto: los visitantes se acercan, te ofrecen un precio y tú regateas. Lo encuentras en 🎪 Card Show.")
				end
			end)
		end
		if p.cs and p.cs.inscrito and dia == p.cs.dia and t and t.abrirMenu and not desdeResumen then -- desde el cierre del día lo ofrece el resumen
			task.delay(alEntrar and 5 or 1.5, function() if j.Parent and not shows[j] then t.abrirMenu("cardshow") end end)
		end
	end
	CardShow.revisar = revisar
	-- Para la etiqueta fija y el cierre del día: a qué show vas y cuántos días faltan
	CardShow.info = function(p)
		if not p.cs then return nil end
		local s = sede(p)
		if not s then return nil end
		return { nombre = s.nombre, ciudad = s.ciudad, articulo = articulo(s), dia = p.cs.dia, faltan = p.cs.dia - p.tienda.dia, inscrito = p.cs.inscrito == true }
	end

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
				normalizarMaleta(m)
				v.usado = espacioUsado(m)
				-- cajas con sobres en la plataforma o en tus manos, por tipo, y las que ya van en la maleta
				local hay, llevo, mano = {}, {}, nil
				for _, c in ipairs(p.tienda.cajas or {}) do
					if c.n > 0 and not c.lleva then hay[c.tipo] = (hay[c.tipo] or 0) + 1; if c.mano then mano = c.tipo end end
				end
				for _, c in ipairs(m.cajasObj) do llevo[c.tipo] = (llevo[c.tipo] or 0) + 1 end
				v.cajas = {}
				for _, tipo in ipairs(Sobres.TIPOS) do
					if (hay[tipo] or 0) > 0 or (llevo[tipo] or 0) > 0 then
						table.insert(v.cajas, { tipo = tipo, nombre = Sobres.datos.sobres[tipo].corto, llevo = llevo[tipo] or 0, hay = hay[tipo] or 0, enMano = mano == tipo, precio = r05(valorSobre(p, tipo) * s.demanda.sobres) })
					end
				end
				v.mano = mano ~= nil
				-- gradeadas: las que ya van en la maleta, las de la vitrina y las que regresaron del gradeo sin acomodar
				v.gradeadas = {}
				Coleccion.asegurar(p)
				local function agrega(g, donde, va)
					table.insert(v.gradeadas, { id = g.id, clave = g.clave, nota = g.nota, precio = math.floor(g.valor * s.demanda.gradeadas + 0.5), llevo = va, donde = donde })
				end
				for _, g in ipairs(m.gradeadas) do agrega(g, g.origen == "vitrina" and "vitrina" or "listas", true) end
				for _, g in ipairs(p.vitrina) do agrega(g, "vitrina", false) end
				for _, g in ipairs(p.gradeListas) do agrega(g, "listas", false) end
				local ks = {}
				for k, n in pairs(p.coleccion) do if n > 0 and Sobres.info(k).rareza ~= "trofeo" then table.insert(ks, k) end end
				table.sort(ks, function(a, b) local va, vb = Sobres.info(a).valor, Sobres.info(b).valor; if va ~= vb then return va > vb end return a < b end)
				v.sueltas = {}
				v.porCarpeta = SUELTAS_POR_CARPETA
				v.nSueltas = #m.sueltas
				v.totalSueltas = #ks
				for i = 1, math.min(MAX_SUELTAS_LISTA, #ks) do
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

	-- ===== Tu stand con mercancía: cartas acostadas, cajas de sobres y gradeadas en su mica =====
	local ArteSobres = require(Compartido:WaitForChild("ArteSobres"))
	local function pintarStand(sh)
		local sal = sh.salon
		if sal.mercancia then sal.mercancia:Destroy() end
		local f = Instance.new("Folder"); f.Name = "MiMercancia"; f.Parent = sal.modelo
		sal.mercancia = f
		local B, st = sal.B, sh.stock
		local y = 4.72
		-- Gradeadas: de pie al fondo de la mesa, en su mica, con la calificación arriba
		for i, g in ipairs(st.gradeadas) do
			if i > 7 then break end
			local x = -4.6 + (i - 1) * 1.5
			local mica = parte({ Name = "Gradeada", Size = Vector3.new(1.3, 1.9, 0.14), CFrame = CFrame.new(B + Vector3.new(x, y + 1.05, -9.05)) * CFrame.Angles(math.rad(-12), 0, 0),
				Color = Color3.fromRGB(225, 236, 255), Material = Enum.Material.Glass, Transparency = 0.15, CanCollide = false, CastShadow = false }, f)
			Tienda.cartaEnPieza(mica, g.clave, Enum.NormalId.Back)
			local tag = parte({ Name = "Nota", Size = Vector3.new(1.3, 0.38, 0.16), CFrame = mica.CFrame * CFrame.new(0, 1.12, 0), Color = Color3.fromRGB(176, 108, 255), CanCollide = false }, f)
			local gg = Instance.new("SurfaceGui"); gg.Face = Enum.NormalId.Back; gg.PixelsPerStud = 60; gg.Parent = tag
			local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1, 1); l.BackgroundTransparency = 1; l.TextScaled = true; l.Font = Enum.Font.FredokaOne; l.TextColor3 = Color3.new(1, 1, 1); l.Text = "🏅 " .. g.nota .. "/10"; l.Parent = gg
		end
		-- Sueltas: acostadas al frente, mirando a los visitantes
		for i, k in ipairs(st.sueltas) do
			if i > 12 then break end
			local col, fil = (i - 1) % 6, math.floor((i - 1) / 6)
			local c = parte({ Name = "Suelta", Size = Vector3.new(1.05, 0.04, 1.45), Position = B + Vector3.new(-4.8 + col * 1.2 + fil * 0.3, y, -7.75 + fil * 0.2 + 0.6), CanCollide = false, Transparency = 1 }, f)
			Tienda.cartaEnPieza(c, k, Enum.NormalId.Top)
		end
		if #st.sueltas > 12 then -- la carpeta con las demás
			local cp = parte({ Name = "Carpeta", Size = Vector3.new(1.6, 0.35, 2), Position = B + Vector3.new(3.4, y + 0.15, -7.6), Color = Color3.fromRGB(46, 30, 96), CanCollide = false }, f)
			local gg = Instance.new("SurfaceGui"); gg.Face = Enum.NormalId.Top; gg.PixelsPerStud = 40; gg.Parent = cp
			local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1, 1); l.BackgroundTransparency = 1; l.TextScaled = true; l.Font = Enum.Font.FredokaOne; l.TextColor3 = Color3.fromRGB(255, 210, 61); l.Text = "📒 +" .. (#st.sueltas - 12); l.Parent = gg
		end
		-- Sobres: una caja abierta por tipo con sobres parados
		local k = 0
		for tipo, n in pairs(st.sobres) do
			if n > 0 then
				local x = 4.6 - k * 1.7
				local def = Sobres.datos.sobres[tipo]
				parte({ Name = "CajaSobres", Size = Vector3.new(1.5, 0.6, 1.1), Position = B + Vector3.new(x, y + 0.3, -8.8), Color = Color3.fromRGB(196, 150, 95), Material = Enum.Material.Cardboard, CanCollide = false }, f)
				for q = 0, math.min(3, n - 1) do
					local sob = parte({ Name = "Sobre", Size = Vector3.new(0.75, 1.05, 0.06), CFrame = CFrame.new(B + Vector3.new(x - 0.3 + q * 0.2, y + 0.95, -8.95 + q * 0.18)), Transparency = ArteSobres[tipo] and 1 or 0,
						Color = Color3.fromHex((string.gsub(def.color, "#", ""))), CanCollide = false, CastShadow = false }, f)
					if ArteSobres[tipo] then
						local gg = Instance.new("SurfaceGui"); gg.Face = Enum.NormalId.Back; gg.PixelsPerStud = 80; gg.LightInfluence = 0; gg.Parent = sob
						local im = Instance.new("ImageLabel"); im.Size = UDim2.fromScale(1, 1); im.BackgroundTransparency = 1; im.ScaleType = Enum.ScaleType.Fit; im.Image = ArteSobres[tipo]; im.Parent = gg
					end
				end
				k += 1
				if k >= 3 then break end
			end
		end
		if #st.gradeadas == 0 and #st.sueltas == 0 and k == 0 then
			local l = parte({ Name = "Vacio", Size = Vector3.new(6, 0.05, 1.2), Position = B + Vector3.new(0, y, -7.6), CanCollide = false, Color = Color3.fromRGB(250, 248, 242) }, f)
			local gg = Instance.new("SurfaceGui"); gg.Face = Enum.NormalId.Top; gg.PixelsPerStud = 40; gg.Parent = l
			local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.TextScaled = true; t.Font = Enum.Font.FredokaOne; t.TextColor3 = Color3.fromRGB(120, 110, 150); t.Text = "Hoy vengo a comprar 🛒"; t.Parent = gg
		end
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
		eCS:FireClient(j, "salir")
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
			if not sh.fin and math.floor(sh.t * 2) % 2 == 0 then eCS:FireClient(sh.j, "estado", estadoShow(sh)) end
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
		normalizarMaleta(m)
		local st = { sobres = {}, sueltas = {}, gradeadas = {} }
		for _, c in ipairs(m.cajasObj) do st.sobres[c.tipo] = (st.sobres[c.tipo] or 0) + c.n end
		for _, k in ipairs(m.sueltas) do
			if (p.coleccion[k] or 0) > 0 then p.coleccion[k] -= 1; if p.coleccion[k] <= 0 then p.coleccion[k] = nil end; table.insert(st.sueltas, k) end
		end
		for _, g in ipairs(m.gradeadas) do g.origen = nil; table.insert(st.gradeadas, g) end
		m.cajasObj, m.gradeadas, m.sueltas = {}, {}, {}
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
		sh.premioTorneo = premioTorneo(s)
		CardShow._ultimoPremio = sh.premioTorneo -- para el simulador
		pintarStand(sh)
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
		sh.salon.pTorneo.Triggered:Connect(function(quien) if quien == j then eCS:FireClient(j, "torneo", vistaTorneo(sh)) end end)
		shows[j] = sh
		if j.Character then j.Character:PivotTo(CFrame.lookAt(sh.salon.entrada, sh.salon.entrada + Vector3.new(0, 0, -1))) end
		if sh.avisar then sh.avisar("🎪 " .. (s.saludo or "¡Llegaste!") .. " Atiende tu stand y date una vuelta por los puestos.") end
		task.spawn(correr, sh)
		return true
	end

	-- ===== Torneo del show: cuadro de 8, premio según la sede, inscripción gratis (regla de Roblox, ver abajo) =====
	premioTorneo = function(s)
		local idx = 1
		for i, x in ipairs(D.SHOWS) do if x.id == s.id then idx = i end end
		local rar = idx >= 7 and "mitica" or idx >= 4 and "dia_de_muertos" or idx >= 2 and "arte_especial" or "despertar"
		local clave = cartaDeRareza(rar)
		local nota = idx >= 5 and 10 or 9
		local valor = Coleccion.valorGradeada(clave, nota)
		local dinero = 20 + idx * 10
		local total = valor + dinero
		-- Entrega 8 · regla de Roblox: la inscripción es GRATIS. Cobrar dinero del juego para jugar duelos con suerte
		-- y pagar el premio en ese mismo dinero cuenta como «apuesta simulada» y no está permitido en Roblox.
		return { clave = clave, nota = nota, valor = valor, dinero = dinero, segundo = math.floor(dinero / 2), total = total, cuota = 0 }
	end
	vistaTorneo = function(sh)
		local tn, pr, p = sh.torneo, sh.premioTorneo, sh.p
		local v = { premio = { clave = pr.clave, nombre = Sobres.info(pr.clave).nombre, nota = pr.nota, valor = redondo(pr.valor), dinero = pr.dinero, segundo = pr.segundo, total = redondo(pr.total) },
			cuota = pr.cuota, rondasNombres = RONDAS_TORNEO, mazo = Duelo.miMazo(p), dinero = p.dinero, terminado = sh.fin }
		if tn then
			v.inscrito = true; v.estado = tn.estado; v.ronda = tn.ronda; v.jug = tn.jug; v.rondas = tn.rondas
		end
		return v
	end

	-- Vista del trato de venta
	local function vistaTrato(sh)
		local tr = sh.trato
		local w, t = tr.v.want, tr.v.trato
		return { nombre = w.nombre, tipo = w.tipo, clave = w.clave, nota = w.nota, pack = w.pack, n = w.n, oferta = t.oferta, precio = tr.precio,
			tienda = redondo(w.valor), lo = redondo(w.valor * w.dem * 0.95), hi = redondo(w.valor * w.dem * 1.3), intentos = t.paciencia - t.rondas, msg = tr.msg, cerrado = tr.cerrado }
	end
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

	Seguro.invocar(fCS, function(j, accion, a, b)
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
			normalizarMaleta(m)
			if accion == "caja" then
				if typeof(a) ~= "string" or not Sobres.datos.sobres[a] then return { ok = false } end
				if b == 1 then
					if espacioUsado(m) + D.ESPACIO.caja > s.espacio then return { ok = false, error = "Ya no cabe en tu maleta" } end
					-- primero la que traes en las manos; si no, la más llena de la plataforma
					local elegida
					for _, c in ipairs(p.tienda.cajas or {}) do if c.tipo == a and c.mano and c.n > 0 then elegida = c end end
					if not elegida then
						for _, c in ipairs(p.tienda.cajas or {}) do if c.tipo == a and not c.mano and not c.lleva and c.n > 0 and (not elegida or c.n > elegida.n) then elegida = c end end
					end
					if not elegida then return { ok = false, error = "No tienes más cajas de ese sobre en tu plataforma de entregas" } end
					table.remove(p.tienda.cajas, table.find(p.tienda.cajas, elegida))
					local eraMano = elegida.mano
					elegida.mano = nil
					table.insert(m.cajasObj, elegida)
					res.msg = eraMano and "🧳 Guardaste en la maleta la caja que traías en las manos" or "🧳 Caja guardada en la maleta: ya no está en tu plataforma"
				else
					local k
					for i = #m.cajasObj, 1, -1 do if m.cajasObj[i].tipo == a then k = i; break end end
					if not k then return { ok = false } end
					table.insert(p.tienda.cajas, table.remove(m.cajasObj, k))
					res.msg = "📦 La caja regresó a tu plataforma de entregas"
				end
				if t then t:cambioCajas() end
			elseif accion == "suelta" then
				if typeof(a) ~= "string" or not pcall(Sobres.info, a) then return { ok = false } end
				if b == 1 then
					local llevo = 0; for _, x in ipairs(m.sueltas) do if x == a then llevo += 1 end end
					if (p.coleccion[a] or 0) <= llevo then return { ok = false, error = "No tienes más copias" } end
					table.insert(m.sueltas, a)
					if espacioUsado(m) > s.espacio then table.remove(m.sueltas); return { ok = false, error = "Ya no cabe otra carpeta en tu maleta" } end
				else
					local i = table.find(m.sueltas, a); if i then table.remove(m.sueltas, i) end
				end
			else
				local id = tonumber(a)
				if not id then return { ok = false } end
				Coleccion.asegurar(p)
				local function buscar(lista) for i, g in ipairs(lista) do if g.id == id then return i end end end
				local k = buscar(m.gradeadas)
				if k then -- sale de la maleta y regresa a donde estaba
					local g = table.remove(m.gradeadas, k)
					local o = g.origen; g.origen = nil
					if o == "vitrina" and #p.vitrina < Coleccion.maxVitrina(p) then table.insert(p.vitrina, g) else table.insert(p.gradeListas, g) end
				else
					if espacioUsado(m) + D.ESPACIO.gradeada > s.espacio then return { ok = false, error = "Ya no cabe en tu maleta" } end
					local iv, il = buscar(p.vitrina), buscar(p.gradeListas)
					if iv then local g = table.remove(p.vitrina, iv); g.origen = "vitrina"; table.insert(m.gradeadas, g)
					elseif il then local g = table.remove(p.gradeListas, il); g.origen = "listas"; table.insert(m.gradeadas, g)
					else return { ok = false, error = "Esa gradeada ya no está (¿la vendiste?)" } end
				end
				if t then t:pintarExhibicion() end
			end
		elseif accion == "noIr" then
			if p.cs and not sh then devolverMaleta(j, p); p.cs = nil; p.csProxima = p.tienda.dia + 2; res.msg = "No fuiste al Card Show. Te volverán a invitar pronto." end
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
			sh.trato = { v = mejor, precio = redondo(math.max(subir(tt.oferta), w.valor * w.dem)) }
			return { ok = true, trato = vistaTrato(sh) }
		elseif accion == "venta" then
			local tr = sh and sh.trato
			if not tr or tr.cerrado then return { ok = false } end
			local v = tr.v
			local w, tt = v.want, v.trato
			local function cerrarTr() sh.trato = nil end
			if a == "menos" then tr.precio = bajar(tr.precio); return { ok = true, trato = vistaTrato(sh) }
			elseif a == "mas" then tr.precio = subir(tr.precio); return { ok = true, trato = vistaTrato(sh) }
			elseif a == "salir" then cerrarTr(); return { ok = true } -- el visitante sigue esperando
			elseif a == "no" then cerrarTr(); globo(v.npc, una(FRASES.no), 3); aPasear(sh, v); return { ok = true, cerrado = true } end
			local precio = a == "acepta" and tt.oferta or tr.precio
			if a ~= "acepta" then
				local r = contraoferta(tt, tr.precio)
				if r.seVa then
					tr.cerrado = true; cerrarTr(); globo(v.npc, una(FRASES.no), 3); aPasear(sh, v); p.rep = math.max(0, (p.rep or 0) - 1)
					return { ok = true, cerrado = true, final = "😤 «No, gracias, está muy caro.» Se fue sin comprar.", msg = "😤 Se fue: pediste demasiado" }
				elseif not r.acepta then
					tr.msg = string.format("«No tanto… te ofrezco $%s» (le quedan %d intento%s)", Coleccion.fmt(r.nuevaOferta), tt.paciencia - tt.rondas, tt.paciencia - tt.rondas == 1 and "" or "s")
					globo(v.npc, "Te ofrezco $" .. Coleccion.fmt(r.nuevaOferta), 3)
					return { ok = true, trato = vistaTrato(sh) }
				end
			end
			-- ¡Vendido! (7.15: antes no se revisaba que siguiera en el stock y la misma carta se cobraba a varios visitantes)
			local st = sh.stock
			local quedaba
			if w.tipo == "sobres" then quedaba = (st.sobres[w.pack] or 0) >= w.n
			elseif w.tipo == "suelta" then quedaba = table.find(st.sueltas, w.clave) ~= nil
			else quedaba = table.find(st.gradeadas, w.g) ~= nil end
			if not quedaba then
				tr.cerrado = true; cerrarTr(); globo(v.npc, "Ah… ya la vendiste 😕", 3); aPasear(sh, v)
				return { ok = true, cerrado = true, final = "😕 Ya no la tienes: se la vendiste a otro visitante.", msg = "😕 Ya no está en tu puesto" }
			end
			if w.tipo == "sobres" then st.sobres[w.pack] -= w.n
			elseif w.tipo == "suelta" then table.remove(st.sueltas, table.find(st.sueltas, w.clave))
			else table.remove(st.gradeadas, table.find(st.gradeadas, w.g)) end
			p.dinero = r2(p.dinero + precio)
			local ref = w.valor * w.dem
			local puntos = precio < w.valor * 0.8 and 0 or (precio >= w.valor and precio <= ref * 1.15) and 2 or 1
			p.rep = math.floor(((p.rep or 0) + puntos * math.min(1, w.valor / 5)) * 10 + 0.5) / 10
			table.insert(sh.ventas, { nombre = w.nombre, precio = precio, valor = w.valor })
			Progreso.darXP(p, w.tipo == "gradeada" and 15 or 6, t and t.alSubir)
			globo(v.npc, una(FRASES.deal), 3); v.visitas = 9; aPasear(sh, v)
			cerrarTr()
			pintarStand(sh)
			return { ok = true, cerrado = true, final = string.format("🤝 «¡Va, trato hecho en $%s!»", Coleccion.fmt(precio)), msg = string.format("🤝 ¡Vendido en $%s!%s", Coleccion.fmt(precio), precio > w.valor and string.format(" (+$%s sobre su valor en tienda)", Coleccion.fmt(r05(precio - w.valor))) or ""), perfil = resumen(p, j) }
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
				oferta = math.min(it.pide, redondo(oferta))
				local acepta = oferta >= it.pide
				if not acepta and oferta >= it.minimo then
					-- arriba de su mínimo: acepta más seguido mientras más cerca estés de lo que pide
					local k = (oferta - it.minimo) / math.max(0.5, it.pide - it.minimo)
					acepta = math.random() < 0.3 + 0.6 * k
					if not acepta then
						it.intentos += 1
						it.pide = math.max(subir(oferta), redondo(it.pide - (it.pide - oferta) * (0.35 + math.random() * 0.3)))
						if it.pide <= oferta then acepta = true
						else
							return { ok = true, puesto = vistaPuesto(sh, i), contra = it.pide, msg = "«Mmm… ni tú ni yo: te la dejo en $" .. Coleccion.fmt(it.pide) .. "»" }
						end
					end
				end
				if not acepta and oferta < it.minimo then
					it.intentos += 1
					if it.intentos >= 3 then it.enojado = true; return { ok = true, puesto = vistaPuesto(sh, i), msg = "«Ya no te rebajo nada. Si la quieres, son $" .. Coleccion.fmt(it.pide) .. "»" } end
					it.pide = math.max(it.minimo, redondo(it.pide - (it.pide - oferta) * (0.3 + math.random() * 0.3)))
					return { ok = true, puesto = vistaPuesto(sh, i), msg = "«No, no… lo menos que te la dejo es $" .. Coleccion.fmt(it.pide) .. "»" .. (it.intentos == 2 and "\n⚠️ Último intento: si vuelves a ofrecer menos, ya no te rebaja" or "") }
				end
			end
			local precio = modo == "ofrece" and oferta or it.pide
			if p.dinero < precio then return { ok = false, error = "No te alcanza" } end
			if it.nota > 0 and #p.vitrina + #sh.stock.gradeadas >= Coleccion.maxVitrina(p) then return { ok = false, error = "Tu vitrina ya está llena (" .. Coleccion.maxVitrina(p) .. "). Vende alguna gradeada primero." } end
			p.dinero = r2(p.dinero - precio); it.vendido = true
			if it.nota > 0 then table.insert(sh.stock.gradeadas, { id = p.sigId or 1, clave = it.clave, nota = it.nota, valor = it.valor }); p.sigId = (p.sigId or 1) + 1
			else table.insert(sh.stock.sueltas, it.clave) end
			table.insert(sh.compras, { nombre = Sobres.info(it.clave).nombre, precio = precio, valor = it.valor })
			pintarStand(sh)
			return { ok = true, puesto = vistaPuesto(sh, i), msg = string.format("¡Es tuya por $%s!%s", Coleccion.fmt(precio), precio < it.valor and " Buen negocio 👌" or ""), perfil = resumen(p, j) }
		elseif accion == "torneoVer" then
			if not sh then return { ok = false } end
			return { ok = true, torneo = vistaTorneo(sh) }
		elseif accion == "torneoInscribir" then
			if not sh or sh.fin then return { ok = false, error = "El show ya terminó" } end
			if sh.torneo then return { ok = false, error = "Ya estás inscrito" } end
			local pr = sh.premioTorneo
			if #Duelo.miMazo(p) < 5 then return { ok = false, error = "Necesitas al menos 5 cartas distintas de criaturas para jugar" } end
			local nombres = table.clone(RIVALES)
			for i = #nombres, 2, -1 do local k = math.random(1, i); nombres[i], nombres[k] = nombres[k], nombres[i] end
			local jug = { j.DisplayName .. " (tú)" }
			for i = 1, JUGADORES_TORNEO - 1 do jug[i + 1] = nombres[i] end
			sh.torneo = { jug = jug, rondas = { { 1, 2, 3, 4, 5, 6, 7, 8 } }, ronda = 1, estado = "jugando" }
			return { ok = true, torneo = vistaTorneo(sh), perfil = resumen(p, j), msg = "🏆 ¡Inscrito al torneo! Te toca " .. RONDAS_TORNEO[1] }
		elseif accion == "torneoJugar" then
			if not sh or sh.fin then return { ok = false } end
			local tn = sh.torneo
			if not tn or tn.estado ~= "jugando" then return { ok = false, error = "No tienes partida pendiente en el torneo" } end
			local r = tn.ronda
			local actual = tn.rondas[r]
			local rival = actual[2] -- tú siempre estás en el primer lugar de tu llave
			local ok, err = Calle.dueloBot(j, { nombre = tn.jug[rival], titulo = "Torneo · " .. RONDAS_TORNEO[r], fuerza = Duelo.FUERZA.torneo[r], listo = Duelo.LISTO.torneo[r],
				alTerminar = function(gano, rendido)
					local pr = sh.premioTorneo
					-- se juegan las demás llaves de la ronda
					local function avanzar(lista, tuGanas)
						local sig = {}
						for m = 1, #lista, 2 do
							local a2, b2 = lista[m], lista[m + 1]
							if a2 == 1 then table.insert(sig, tuGanas and 1 or b2)
							elseif b2 == 1 then table.insert(sig, tuGanas and 1 or a2)
							else table.insert(sig, math.random() < 0.5 and a2 or b2) end
						end
						return sig
					end
					local sig = avanzar(actual, gano and not rendido)
					table.insert(tn.rondas, sig)
					if not gano or rendido then
						-- se termina de jugar el resto del torneo para que veas quién ganó
						while #tn.rondas[#tn.rondas] > 1 do table.insert(tn.rondas, avanzar(tn.rondas[#tn.rondas], false)) end
						if r == 3 and not rendido then
							tn.estado = "subcampeon"
							p.dinero = r2(p.dinero + pr.segundo); p.sobresRegalo.origen = (p.sobresRegalo.origen or 0) + 1; p.rep += 3
							Progreso.darXP(p, 30, t and t.alSubir)
							sh.torneoTexto = "🥈 Subcampeón del torneo"
						else
							tn.estado = "eliminado"
							Progreso.darXP(p, rendido and 0 or (10 + (r - 1) * 10), t and t.alSubir)
							sh.torneoTexto = rendido and "Te retiraste del torneo" or ("Quedaste en " .. RONDAS_TORNEO[r])
						end
					elseif r < 3 then
						tn.ronda = r + 1
						Progreso.darXP(p, 10, t and t.alSubir)
					else
						tn.estado = "campeon"
						p.dinero = r2(p.dinero + pr.dinero); p.rep += 6; p.trofeos = (p.trofeos or 0) + 1
						table.insert(sh.stock.gradeadas, { id = p.sigId or 1, clave = pr.clave, nota = pr.nota, valor = pr.valor }); p.sigId = (p.sigId or 1) + 1
						Progreso.darXP(p, 40, t and t.alSubir)
						sh.torneoTexto = "🏆 ¡Campeón del torneo!"
						pintarStand(sh)
					end
					task.delay(2.5, function() if shows[j] == sh then eCS:FireClient(j, "torneoAct", vistaTorneo(sh)) end end)
					if tn.estado == "campeon" then return string.format("🏆 ¡GANASTE EL TORNEO! Te llevas %s %d/10 + $%d", Sobres.info(pr.clave).nombre, pr.nota, pr.dinero) end
					if tn.estado == "subcampeon" then return string.format("🥈 Perdiste la final: subcampeón · $%d + sobre Origen", pr.segundo) end
					if tn.estado == "eliminado" then return rendido and "Te retiraste del torneo" or ("❌ Quedaste eliminado en " .. RONDAS_TORNEO[r]) end
					return "✅ ¡Ganaste " .. RONDAS_TORNEO[r] .. "! Sigue: " .. RONDAS_TORNEO[r + 1] .. ". Te abro el cuadro del torneo."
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
	end)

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
