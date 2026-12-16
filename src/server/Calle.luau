--!nocheck
-- Multijugador (entrega 6): la calle con las tiendas del servidor, visitas, compra en la mesa de un amigo,
-- intercambio de cartas (los dos confirman) y duelos entre jugadores (más el duelo de práctica contra la compu).
-- Todo se decide aquí en el servidor; el cliente solo pinta.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Sobres = require(Compartido:WaitForChild("Sobres"))
local Duelo = require(Compartido:WaitForChild("Duelo"))
local Seguro = require(script.Parent:WaitForChild("Seguro"))

local Calle = {}

local MAX_OFERTA = 6
local INVITACION_SEG = 30
local RIVALES = { "Toñito", "La Güera", "El Profe", "Memo", "Dani", "Chuy", "Valeria", "El Primo", "Sofi", "Beto", "Ximena", "Lalo" }

function Calle.iniciar(deps)
	local Perfiles, Tienda, Progreso, Coleccion = deps.Perfiles, deps.Tienda, deps.Progreso, deps.Coleccion
	local resumen, remotos = deps.resumen, deps.remotos
	local fCalle = Instance.new("RemoteFunction"); fCalle.Name = "Calle"; fCalle.Parent = remotos
	local eCalle = Instance.new("RemoteEvent"); eCalle.Name = "CalleEv"; eCalle.Parent = remotos
	local rng = Random.new()

	local invitaciones = {} -- [para] = { de = Player, tipo = "intercambio"|"duelo", t = os.clock() }
	local tratos = {}        -- [Player] = trato compartido por los dos
	local duelos = {}        -- [Player] = duelo (en práctica solo hay un jugador)

	local function avisar(j, msg) local t = Tienda.de(j); if t and t.avisar then t.avisar(msg) end end
	local function ocupado(j) return tratos[j] ~= nil or duelos[j] ~= nil end
	local function nombre(j) return j.DisplayName end
	local function porId(id) for _, j in ipairs(Players:GetPlayers()) do if j.UserId == id then return j end end end
	-- 7.15: guardar tras un trato, pero sin saturar el DataStore (máximo uno cada 6 s por jugador; si llega otro
	-- antes, se junta en uno solo un poco después)
	local ultimoGuardado, guardadoPendiente = {}, {}
	local function guardar(j)
		local ahora = os.clock()
		local falta = 6 - (ahora - (ultimoGuardado[j] or -100))
		if falta <= 0 then
			ultimoGuardado[j] = ahora
			task.spawn(Perfiles.guardar, j, false)
		elseif not guardadoPendiente[j] then
			guardadoPendiente[j] = true
			task.delay(falta, function()
				guardadoPendiente[j] = nil
				if j.Parent and Perfiles.cargados[j] then ultimoGuardado[j] = os.clock(); Perfiles.guardar(j, false) end
			end)
		end
	end
	-- 7.15: la experiencia por jugar con un amigo tiene tope diario por pareja (antes se podía subir de nivel
	-- intercambiando la misma carta de ida y vuelta con una cuenta alterna)
	local TOPE_XP_PAREJA = 6
	local function xpAmigo(p, otro, xp, alSubir)
		if not p or not otro or xp <= 0 then return 0 end
		local hoy = os.date("!%Y%m%d")
		p.xpAmigos = p.xpAmigos or {}
		if p.xpAmigos.dia ~= hoy then p.xpAmigos = { dia = hoy } end
		local k = tostring(otro.UserId)
		local n = p.xpAmigos[k] or 0
		if n >= TOPE_XP_PAREJA then return 0 end
		p.xpAmigos[k] = n + 1
		Progreso.darXP(p, xp, alSubir)
		return xp
	end

	local function cartaInfo(clave)
		local i = Sobres.info(clave)
		return { clave = clave, nombre = i.nombre, valor = i.valor, rareza = i.rarezaNombre, el = i.carta.elemento }
	end

	-- ===== Intercambio =====
	local function estadoTrato(tr, para)
		local otro = tr.a == para and tr.b or tr.a
		local function lado(j)
			local l, v = {}, 0
			for _, k in ipairs(tr.oferta[j]) do local c = cartaInfo(k); v += c.valor; table.insert(l, c) end
			return { cartas = l, valor = math.floor(v * 100 + 0.5) / 100, acepto = tr.acepto[j] == true }
		end
		return { otro = nombre(otro), yo = lado(para), el = lado(otro), venta = tr.venta, soyVendedor = tr.venta and tr.vendedor == para, precio = tr.precio or 0,
			dinero = Perfiles.cargados[para] and Perfiles.cargados[para].dinero }
	end
	local function pintarTrato(tr)
		for _, j in ipairs({ tr.a, tr.b }) do
			if j.Parent then eCalle:FireClient(j, "trato", estadoTrato(tr, j), Perfiles.cargados[j] and Perfiles.cargados[j].coleccion) end
		end
	end
	local function cerrarTrato(tr, msg)
		for _, j in ipairs({ tr.a, tr.b }) do
			tratos[j] = nil
			if j.Parent then eCalle:FireClient(j, "tratoFin", msg) end
		end
	end
	local function ofrecidas(tr, j, clave)
		local n = 0
		for _, k in ipairs(tr.oferta[j]) do if k == clave then n += 1 end end
		return n
	end
	local function ejecutarTrato(tr)
		local pa, pb = Perfiles.cargados[tr.a], Perfiles.cargados[tr.b]
		if not pa or not pb then return cerrarTrato(tr, "El intercambio se canceló") end
		-- Se revisa de nuevo que cada quien siga teniendo lo que ofreció (sin pausas: nadie puede cambiar nada a la mitad)
		for _, par in ipairs({ { tr.a, pa }, { tr.b, pb } }) do
			local cuenta = {}
			for _, k in ipairs(tr.oferta[par[1]]) do cuenta[k] = (cuenta[k] or 0) + 1 end
			for k, n in pairs(cuenta) do
				if (par[2].coleccion[k] or 0) < n then return cerrarTrato(tr, "Alguien ya no tiene una de las cartas: se canceló") end
			end
		end
		local function mover(de, a, lista)
			for _, k in ipairs(lista) do
				de.coleccion[k] -= 1; if de.coleccion[k] <= 0 then de.coleccion[k] = nil end
				a.coleccion[k] = (a.coleccion[k] or 0) + 1
			end
		end
		if tr.venta then
			-- venta directa: las cartas del vendedor por dinero del comprador
			local comprador = tr.vendedor == tr.a and tr.b or tr.a
			local pc, pv = Perfiles.cargados[comprador], Perfiles.cargados[tr.vendedor]
			local precio = tr.precio or 0
			if pc.dinero < precio then return cerrarTrato(tr, "💸 A " .. nombre(comprador) .. " ya no le alcanzaba: se canceló la venta") end
			pc.dinero = Coleccion.r2(pc.dinero - precio); pv.dinero = Coleccion.r2(pv.dinero + precio)
			mover(pv, pc, tr.oferta[tr.vendedor])
			local n = #tr.oferta[tr.vendedor]
			for _, par in ipairs({ { tr.a, pa }, { tr.b, pb } }) do xpAmigo(par[2], par[1] == tr.a and tr.b or tr.a, 5, Tienda.de(par[1]) and Tienda.de(par[1]).alSubir); guardar(par[1]) end
			for _, j in ipairs({ tr.a, tr.b }) do tratos[j] = nil end
			for _, j in ipairs({ tr.a, tr.b }) do
				local msg = j == tr.vendedor and string.format("💰 ¡Vendiste %d carta%s a %s por $%s! +5 XP", n, n == 1 and "" or "s", nombre(comprador), Coleccion.fmt(precio))
					or string.format("🛒 ¡Compraste %d carta%s a %s por $%s! +5 XP", n, n == 1 and "" or "s", nombre(tr.vendedor), Coleccion.fmt(precio))
				if j.Parent then eCalle:FireClient(j, "tratoFin", msg, resumen(Perfiles.cargados[j], j)) end
			end
			return
		end
		mover(pa, pb, tr.oferta[tr.a]); mover(pb, pa, tr.oferta[tr.b])
		for _, par in ipairs({ { tr.a, pa }, { tr.b, pb } }) do
			Progreso.sumar(par[2], "intercambios", 1)
			xpAmigo(par[2], par[1] == tr.a and tr.b or tr.a, 5, Tienda.de(par[1]) and Tienda.de(par[1]).alSubir)
			guardar(par[1])
		end
		for _, j in ipairs({ tr.a, tr.b }) do tratos[j] = nil end
		for _, j in ipairs({ tr.a, tr.b }) do
			if j.Parent then eCalle:FireClient(j, "tratoFin", "🔁 ¡Intercambio hecho! +5 XP", resumen(Perfiles.cargados[j], j)) end
		end
	end

	-- ===== Marcador cara a cara (7.13): cuántas veces le has ganado a cada amigo =====
	local function marcador(p, otro, resultado)
		p.caraCara = p.caraCara or {}
		local k = tostring(otro.UserId)
		local m = p.caraCara[k] or { g = 0, p = 0, e = 0 }
		m.nombre = nombre(otro)
		if resultado then m[resultado] = (m[resultado] or 0) + 1 end
		p.caraCara[k] = m
		return { yo = m.g, el = m.p, empates = m.e, nombre = m.nombre }
	end
	local function verMarcador(p, otro)
		local m = p.caraCara and p.caraCara[tostring(otro.UserId)]
		if not m then return nil end
		return { yo = m.g or 0, el = m.p or 0, empates = m.e or 0 }
	end

	-- ===== Duelos =====
	-- Iniciativa: en las rondas impares juega primero el rival (boca arriba) y tú respondes; en las pares al revés
	local function ladoB(d) return d.practica and "bot" or d.b end
	local function lider(d) return Duelo.liderRival(d.ronda + 1) and ladoB(d) or d.a end
	local function libresBot(d) local l = {}; for _, k in ipairs(d.botTodas) do if not d.botUsadas[k] then table.insert(l, k) end end; return l end
	-- Si a la compu le toca empezar, pone su carta en la mesa de una vez
	local function prepararRonda(d)
		if d.practica and lider(d) == "bot" and not d.elegida.bot then
			local l = libresBot(d)
			if #l > 0 then d.elegida.bot = l[rng:NextInteger(1, #l)] end
		end
	end
	local function estadoDuelo(d, para)
		local otro = d.practica and "bot" or (d.a == para and d.b or d.a)
		local mano = {}
		local rivalLista = d.practica and d.botTodas or d.mazo[otro]
		local rivalUsadas = d.practica and d.botUsadas or d.usadas[otro]
		local elRival = {}
		for _, k in ipairs(rivalLista) do if not rivalUsadas[k] then table.insert(elRival, Sobres.info(k).carta.elemento) end end
		for _, k in ipairs(d.mazo[para]) do
			local el = Sobres.info(k).carta.elemento
			local fuerte = Duelo.VENTAJA[el]
			local contra = 0 -- cuántas cartas del rival que quedan le ganan por elemento
			for _, e in ipairs(elRival) do if e == fuerte then contra += 1 end end
			table.insert(mano, { clave = k, nombre = Sobres.info(k).nombre, poder = Duelo.poder(k).total, elemento = Duelo.EL_NOM[el] or "", el = el, fuerte = fuerte, ventajas = contra, usada = d.usadas[para][k] == true })
		end
		-- la mano del rival se ve boca abajo, pero con su elemento: así puedes planear tus ventajas
		local lidR = lider(d)
		local enMesaK = lidR ~= para and d.elegida[lidR] or nil
		local rival = {}
		for _, k in ipairs(rivalLista) do
			local usada = rivalUsadas[k] == true
			local enMesa = k == enMesaK
			table.insert(rival, { el = Sobres.info(k).carta.elemento, usada = usada, enMesa = enMesa, clave = (usada or enMesa) and k or nil })
		end
		local lid = lider(d)
		local soyLider = lid == para
		local cartaLider = (not soyLider and d.elegida[lid]) and cartaInfo(d.elegida[lid]) or nil
		if cartaLider then cartaLider.poder = Duelo.poder(d.elegida[lid]).total end
		return { rival = d.practica and d.nombreBot or nombre(otro), practica = d.practica, titulo = d.titulo, mano = mano, cartasRival = rival, soyLider = soyLider, cartaLider = cartaLider, yo = d.puntos[para], el = d.puntos[otro],
			ronda = d.ronda, elegi = d.elegida[para] ~= nil, ultima = d.ultima and d.ultima[para], fin = d.fin and d.fin[para], historial = d.historial and d.historial[para] }
	end
	local function lados(d) return d.practica and { d.a } or { d.a, d.b } end
	local function pintarDuelo(d)
		for _, j in ipairs(lados(d)) do if j.Parent then eCalle:FireClient(j, "duelo", estadoDuelo(d, j)) end end
	end
	local function terminarDuelo(d, ganador, motivo)
		if d.fin then return end -- 7.15: si alguien salía justo al terminar, se terminaba dos veces (doble premio)
		d.fin = {}
		for _, j in ipairs(lados(d)) do
			duelos[j] = nil
			local p = Perfiles.cargados[j]
			local gano = ganador == j
			local empate = ganador == "empate"
			if p then
				p.duelos = p.duelos or { g = 0, p = 0 }
				local xp
				if d.alTerminar then xp = 0
				elseif d.practica then xp = gano and 5 or 0
				else xp = gano and 15 or (empate and 8 or 5) end
				if gano then p.duelos.g += 1; Progreso.sumar(p, "duelosGanados", 1, Tienda.de(j) and Tienda.de(j).avisar) elseif not empate then p.duelos.p += 1 end
				-- contra un amigo: misión extra y marcador cara a cara (se guarda en el perfil de cada uno)
				local cc
				if not d.practica then
					local otro = d.a == j and d.b or d.a
					local av = Tienda.de(j) and Tienda.de(j).avisar
					Progreso.sumar(p, "duelosAmigo", 1, av)
					if gano then Progreso.sumar(p, "duelosAmigoGanados", 1, av) end
					cc = marcador(p, otro, gano and "g" or (empate and "e" or "p"))
				end
				if xp > 0 then
					if d.practica then Progreso.darXP(p, xp, Tienda.de(j) and Tienda.de(j).alSubir)
					else xp = xpAmigo(p, d.a == j and d.b or d.a, xp, Tienda.de(j) and Tienda.de(j).alSubir) end
				end
				local extra
				if d.alTerminar then extra = d.alTerminar(gano, motivo ~= nil and string.find(motivo, "rindió") ~= nil) end
				d.fin[j] = { gano = gano, empate = empate, xp = xp, motivo = extra or motivo, record = p.duelos, perfil = resumen(p, j), caraCara = cc }
			end
		end
		pintarDuelo(d)
	end
	local function resolverRonda(d)
		local A = d.a
		local B = d.practica and "bot" or d.b
		local ka, kb = d.elegida[A], d.elegida[B]
		local r = Duelo.ronda(ka, kb)
		d.ronda += 1
		d.usadas[A][ka] = true; if not d.practica then d.usadas[B][kb] = true else d.botUsadas[kb] = true end
		d.total[A] += r.pa.total; d.total[B] += r.pb.total
		if r.gana == "a" then d.puntos[A] += 1 elseif r.gana == "b" then d.puntos[B] += 1 end
		local function vista(mia, suya, pm, ps, gane)
			return { mia = cartaInfo(mia), suya = cartaInfo(suya), pm = pm, ps = ps, resultado = gane, desempate = r.desempate }
		end
		d.ultima = {
			[A] = vista(ka, kb, r.pa, r.pb, r.gana == "a" and "gane" or r.gana == "b" and "perdi" or "empate"),
		}
		if not d.practica then d.ultima[B] = vista(kb, ka, r.pb, r.pa, r.gana == "b" and "gane" or r.gana == "a" and "perdi" or "empate") end
		d.historial = d.historial or {}
		for _, j in ipairs(lados(d)) do d.historial[j] = d.historial[j] or {}; table.insert(d.historial[j], d.ultima[j].resultado) end
		d.elegida = {}
		local acabo = d.puntos[A] >= 3 or d.puntos[B] >= 3 or d.ronda >= 5
		if not acabo then prepararRonda(d) end
		pintarDuelo(d)
		if d.puntos[A] >= 3 or d.puntos[B] >= 3 or d.ronda >= 5 then
			d.terminando = true
			task.delay(1.6, function()
				if d.puntos[A] ~= d.puntos[B] then terminarDuelo(d, d.puntos[A] > d.puntos[B] and A or B)
				elseif d.total[A] ~= d.total[B] then terminarDuelo(d, d.total[A] > d.total[B] and A or B, "Empataron en rondas: gana quien sumó más poder")
				else terminarDuelo(d, d.practica and "bot" or "empate", "Empate exacto en rondas y en poder") end
			end)
		end
	end
	local function nuevoDuelo(a, b, opciones)
		local pa = Perfiles.cargados[a]
		local ma = Duelo.miMazo(pa)
		if #ma < 5 then return false, "Necesitas 5 criaturas en tu álbum para jugar (tienes " .. #ma .. "). Abre más sobres." end
		local d = { a = a, b = b, practica = b == nil, mazo = { [a] = ma }, usadas = { [a] = {} }, elegida = {}, puntos = { [a] = 0 }, total = { [a] = 0 }, ronda = 0 }
		if b then
			local mb = Duelo.miMazo(Perfiles.cargados[b])
			if #mb < 5 then return false, nombre(b) .. " todavía no tiene 5 criaturas para jugar" end
			d.mazo[b] = mb; d.usadas[b] = {}; d.puntos[b] = 0; d.total[b] = 0
			duelos[b] = d
		else
			d.nombreBot = (opciones and opciones.nombre) or RIVALES[rng:NextInteger(1, #RIVALES)]
			d.titulo = opciones and opciones.titulo
			d.alTerminar = opciones and opciones.alTerminar
			d.botTodas = Duelo.mazoPractica(ma, rng, Duelo.objetivos(ma, (opciones and opciones.fuerza) or Duelo.FUERZA.practica)); d.botUsadas = {}; d.puntos.bot = 0; d.total.bot = 0
			d.listo = (opciones and opciones.listo) or Duelo.LISTO.practica -- qué tan seguido la compu responde con la carta justa
		end
		duelos[a] = d
		prepararRonda(d)
		pintarDuelo(d)
		return true
	end

	-- ===== Visitas: mesa y vitrina del dueño =====
	local function vistaTienda(t)
		local p = t.perfil
		Coleccion.asegurar(p)
		local mesa, vit = {}, {}
		for i, m in ipairs(p.mesa) do local c = cartaInfo(m.clave); c.precio = m.precio; c.i = i; table.insert(mesa, c) end
		for _, g in ipairs(p.vitrina) do local c = cartaInfo(g.clave); c.nota = g.nota; c.valor = g.valor; table.insert(vit, c) end
		return { dueno = t.jugador.UserId, nombre = nombre(t.jugador), mesa = mesa, vitrina = vit }
	end
	Tienda.alVisitar = function(quien, t) eCalle:FireClient(quien, "visita", vistaTienda(t)) end

	local function irA(j, t)
		local char = j.Character
		if not char or not t then return end
		local destino = t.o + Vector3.new(0, 3.5, 27)
		char:PivotTo(CFrame.lookAt(destino, t.o + Vector3.new(0, 3.5, 0)))
	end

	local ultima = {}
	Seguro.invocar(fCalle, function(j, accion, a, b)
		local p = Perfiles.cargados[j]
		if not p then return { ok = false, error = "Tu partida aún no carga" } end
		local ahora = os.clock()
		if accion ~= "lista" then
			if ultima[j] and ahora - ultima[j] < 0.2 then return { ok = false, error = "Más despacio" } end
			ultima[j] = ahora
		end
		if accion == "lista" then
			local l = {}
			for _, o in ipairs(Players:GetPlayers()) do
				local po = Perfiles.cargados[o]
				if po then
					table.insert(l, { id = o.UserId, nombre = nombre(o), nivel = po.nivel, yo = o == j, ocupado = ocupado(o),
						record = po.duelos or { g = 0, p = 0 }, mazo = #Duelo.miMazo(po), caraCara = o ~= j and verMarcador(p, o) or nil,
						meAyuda = Tienda.de(j) ~= nil and Tienda.de(j).ayudante == o, leAyudo = Tienda.de(o) ~= nil and Tienda.de(o).ayudante == j })
				end
			end
			table.sort(l, function(x, y) if x.yo ~= y.yo then return x.yo end return x.nombre < y.nombre end)
			local mio = {}
			for _, k in ipairs(Duelo.miMazo(p)) do table.insert(mio, { clave = k, nombre = Sobres.info(k).nombre, poder = Duelo.poder(k).total, el = Sobres.info(k).carta.elemento }) end
			local tMia = Tienda.de(j)
			return { ok = true, jugadores = l, mazo = mio, ayudante = tMia and tMia.ayudante and nombre(tMia.ayudante) or nil, elegido = p.mazo ~= nil and #p.mazo > 0, record = p.duelos or { g = 0, p = 0 } }
		elseif accion == "misCartas" then
			-- criaturas que puedes usar en duelos (una por criatura: la normal y la brillante son la misma)
			local vistos, l = {}, {}
			local ks = {}
			for k, n in pairs(p.coleccion or {}) do if n > 0 and Duelo.jugable(k) then table.insert(ks, k) end end
			table.sort(ks, function(x, y) local px, py = Duelo.poder(x).total, Duelo.poder(y).total; if px ~= py then return px > py end return x < y end)
			for _, k in ipairs(ks) do
				local base = Duelo.base(k)
				if not vistos[base] then vistos[base] = true; table.insert(l, { clave = k, nombre = Sobres.info(k).nombre, poder = Duelo.poder(k).total, el = Sobres.info(k).carta.elemento }) end
			end
			return { ok = true, cartas = l, mazo = Duelo.miMazo(p), elegido = p.mazo ~= nil and #p.mazo > 0, ventaja = Duelo.VENTAJA }
		elseif accion == "guardarMazo" then
			if typeof(a) ~= "table" then return { ok = false } end
			if #a == 0 then p.mazo = nil; return { ok = true, msg = "🃏 Mazo automático: tus 5 criaturas más fuertes" } end
			if #a ~= 5 then return { ok = false, error = "El mazo lleva exactamente 5 criaturas" } end
			local vistos, m = {}, {}
			for _, k in ipairs(a) do
				if typeof(k) ~= "string" or (p.coleccion[k] or 0) <= 0 or not Duelo.jugable(k) then return { ok = false, error = "No tienes una de esas cartas" } end
				local base = Duelo.base(k)
				if vistos[base] then return { ok = false, error = "No puedes repetir la misma criatura" } end
				vistos[base] = true; table.insert(m, k)
			end
			p.mazo = m
			return { ok = true, msg = "🃏 ¡Mazo guardado! Lo usas en duelos, práctica y torneos" }
		elseif accion == "ir" then
			if Calle.enShow and Calle.enShow(j) then return { ok = false, error = "Estás en el Card Show: termina primero" } end
			local o = porId(a)
			local t = o and Tienda.de(o)
			if not t then return { ok = false, error = "Esa tienda ya no está" } end
			irA(j, t)
			if o ~= j then avisar(o, "👋 " .. nombre(j) .. " vino a visitar tu tienda") end
			return { ok = true }
		elseif accion == "invitar" then
			if Calle.enShow and (Calle.enShow(j) or (porId(a) and Calle.enShow(porId(a)))) then return { ok = false, error = "Alguno de los dos está en un Card Show" } end
			local o = porId(a)
			if not o or o == j then return { ok = false, error = "Ese jugador ya no está" } end
			if b ~= "intercambio" and b ~= "duelo" and b ~= "venta" and b ~= "ayudante" then return { ok = false, error = "Invitación inválida" } end
			if b == "ayudante" then
				local tMia = Tienda.de(j)
				if not tMia then return { ok = false, error = "Tu tienda aún no carga" } end
				if tMia.ayudante then return { ok = false, error = nombre(tMia.ayudante) .. " ya te está ayudando: quítalo primero" } end
				if Tienda.ayudando[o] then return { ok = false, error = nombre(o) .. " ya está ayudando en otra tienda" } end
				if Tienda.ayudando[j] then return { ok = false, error = "Primero deja de ayudar en la otra tienda" } end
			end
			-- Entrega 8 · regla de Roblox (IsPaidItemTradingAllowed): donde la ley no permite intercambiar lo que salió
			-- de objetos al azar pagados, no hay intercambio ni venta entre jugadores (las cartas pueden venir de sobres pagados)
			if (b == "intercambio" or b == "venta") then
				if j:GetAttribute("SinIntercambioPagado") then return { ok = false, error = "En tu país Roblox no permite intercambiar ni vender cartas entre jugadores" } end
				if o:GetAttribute("SinIntercambioPagado") then return { ok = false, error = "En el país de " .. nombre(o) .. " Roblox no permite intercambiar ni vender cartas entre jugadores" } end
			end
			if ocupado(j) then return { ok = false, error = "Termina primero lo que estás haciendo" } end
			if ocupado(o) then return { ok = false, error = nombre(o) .. " está ocupado en otro intercambio o duelo" } end
			if b == "duelo" and #Duelo.miMazo(p) < 5 then return { ok = false, error = "Necesitas 5 criaturas en tu álbum para jugar" } end
			invitaciones[o] = { de = j, tipo = b, t = ahora }
			eCalle:FireClient(o, "invitacion", { de = j.UserId, nombre = nombre(j), tipo = b, seg = INVITACION_SEG })
			return { ok = true, msg = "✉️ Invitación enviada a " .. nombre(o) }
		elseif accion == "responder" then
			local inv = invitaciones[j]
			invitaciones[j] = nil
			if not inv or inv.de.UserId ~= a or ahora - inv.t > INVITACION_SEG + 2 or not inv.de.Parent then return { ok = false, error = "La invitación ya venció" } end
			if b ~= true then avisar(inv.de, "🙅 " .. nombre(j) .. " no aceptó tu invitación"); return { ok = true } end
			if ocupado(j) or ocupado(inv.de) then return { ok = false, error = "Alguno de los dos ya está ocupado" } end
			if inv.tipo == "ayudante" then
				local tDueno = Tienda.de(inv.de)
				if not tDueno then return { ok = false, error = "Esa tienda ya no está" } end
				local ok, err = tDueno:ponerAyudante(j)
				if not ok then return { ok = false, error = err } end
				irA(j, tDueno)
				return { ok = true, msg = "🤝 Ahora ayudas en la tienda de " .. nombre(inv.de) .. ": carga cajas, acomoda y cobra" }
			end
			if (inv.tipo == "intercambio" or inv.tipo == "venta") and (j:GetAttribute("SinIntercambioPagado") or inv.de:GetAttribute("SinIntercambioPagado")) then
				return { ok = false, error = "En el país de alguno de los dos Roblox no permite intercambiar ni vender cartas entre jugadores" }
			end
			if inv.tipo == "intercambio" or inv.tipo == "venta" then
				local tr = { a = inv.de, b = j, oferta = { [inv.de] = {}, [j] = {} }, acepto = {}, venta = inv.tipo == "venta", vendedor = inv.de, precio = 0 }
				tratos[inv.de] = tr; tratos[j] = tr
				pintarTrato(tr)
				return { ok = true }
			else
				local ok, err = nuevoDuelo(inv.de, j)
				if not ok then avisar(inv.de, err); return { ok = false, error = err } end
				return { ok = true }
			end
		elseif accion == "poner" or accion == "quitar" or accion == "aceptar" then
			local tr = tratos[j]
			if not tr then return { ok = false, error = "No hay intercambio abierto" } end
			if accion == "poner" then
				if typeof(a) ~= "string" or not pcall(Sobres.info, a) then return { ok = false, error = "Carta inválida" } end
				if tr.venta and tr.vendedor ~= j then return { ok = false, error = "En una venta solo el que vende pone cartas" } end
				if #tr.oferta[j] >= MAX_OFERTA then return { ok = false, error = "Máximo " .. MAX_OFERTA .. " cartas por lado" } end
				if (p.coleccion[a] or 0) <= ofrecidas(tr, j, a) then return { ok = false, error = "No tienes más copias de esa carta" } end
				table.insert(tr.oferta[j], a)
				tr.acepto = {} -- cualquier cambio obliga a que los dos vuelvan a aceptar
			elseif accion == "quitar" then
				if not tr.oferta[j][tonumber(a) or 0] then return { ok = false } end
				table.remove(tr.oferta[j], tonumber(a))
				tr.acepto = {}
			else
				if #tr.oferta[tr.a] + #tr.oferta[tr.b] == 0 then return { ok = false, error = "Pongan al menos una carta" } end
				if tr.venta and tr.vendedor ~= j and p.dinero < (tr.precio or 0) then return { ok = false, error = "No te alcanza: cuesta $" .. Coleccion.fmt(tr.precio or 0) } end
				tr.acepto[j] = true
				if tr.acepto[tr.a] and tr.acepto[tr.b] then ejecutarTrato(tr); return { ok = true } end
			end
			pintarTrato(tr)
			return { ok = true }
		elseif accion == "precio" then
			local tr = tratos[j]
			if not tr or not tr.venta or tr.vendedor ~= j then return { ok = false, error = "Solo el que vende pone el precio" } end
			local v = tonumber(a)
			if not v or v ~= v or v < 0 or v > 100000 then return { ok = false, error = "Precio inválido" } end
			tr.precio = Coleccion.r2(math.floor(v * 2 + 0.5) / 2) -- de 50 en 50 centavos
			tr.acepto = {}
			pintarTrato(tr)
			return { ok = true }
		elseif accion == "quitarAyudante" then
			local tMia = Tienda.de(j)
			if tMia and tMia.ayudante then tMia:quitarAyudante(nombre(j) .. " te quitó de ayudante") end
			return { ok = true, msg = "Listo: ya nadie te ayuda" }
		elseif accion == "dejarAyudar" then
			local tOtra = Tienda.ayudando[j]
			if tOtra then tOtra:quitarAyudante(nombre(j) .. " dejó de ayudarte") end
			return { ok = true, msg = "Ya no ayudas en esa tienda" }
		elseif accion == "cancelarTrato" then
			local tr = tratos[j]
			if tr then cerrarTrato(tr, "❌ " .. nombre(j) .. " canceló el intercambio") end
			return { ok = true }
		elseif accion == "practica" then
			if ocupado(j) then return { ok = false, error = "Termina primero lo que estás haciendo" } end
			local ok, err = nuevoDuelo(j, nil)
			return { ok = ok, error = err }
		elseif accion == "jugar" then
			local d = duelos[j]
			if not d or d.fin or d.terminando then return { ok = false } end
			if d.elegida[j] then return { ok = false, error = "Espera la carta de tu rival" } end
			if typeof(a) ~= "string" or not table.find(d.mazo[j], a) or d.usadas[j][a] then return { ok = false, error = "Esa carta no está en tu mano" } end
			local lid = lider(d)
			if lid ~= j and not d.elegida[lid] then return { ok = false, error = "Espera: en esta ronda tu rival juega primero" } end
			d.elegida[j] = a
			if d.practica then
				if not d.elegida.bot then -- tú empezaste: la compu responde
					local l = libresBot(d)
					d.elegida.bot = rng:NextNumber() < (d.listo or 0.4) and Duelo.responder(l, a) or l[rng:NextInteger(1, #l)]
				end
				resolverRonda(d)
			else
				local otro = d.a == j and d.b or d.a
				if d.elegida[otro] then resolverRonda(d) else pintarDuelo(d) end
			end
			return { ok = true }
		elseif accion == "rendirse" then
			local d = duelos[j]
			if d and not d.fin and not d.terminando then
				local otro = d.practica and "bot" or (d.a == j and d.b or d.a)
				terminarDuelo(d, otro, nombre(j) .. " se rindió")
			end
			return { ok = true }
		elseif accion == "comprar" then
			-- Comprar una carta de la mesa de otro jugador: el dinero va a su tienda
			local o = porId(a)
			local t = o and Tienda.de(o)
			if not t or o == j then return { ok = false, error = "Esa tienda ya no está" } end
			local po = t.perfil
			local i = tonumber(b and b.i)
			local m = i and po.mesa[i]
			if not m or m.clave ~= b.clave then return { ok = false, error = "Esa carta ya se vendió", visita = vistaTienda(t) } end
			if p.dinero < m.precio then return { ok = false, error = "No te alcanza: cuesta $" .. Coleccion.fmt(m.precio) } end
			table.remove(po.mesa, i)
			p.dinero = Coleccion.r2(p.dinero - m.precio)
			p.coleccion[m.clave] = (p.coleccion[m.clave] or 0) + 1
			po.dinero = Coleccion.r2(po.dinero + m.precio)
			t.hoy.ventas = (t.hoy.ventas or 0) + 1
			t.hoy.ingresos = (t.hoy.ingresos or 0) + m.precio
			Progreso.sumar(po, "income", m.precio)
			xpAmigo(po, j, 8, t.alSubir)
			t:pintarExhibicion()
			t:emitir()
			avisar(o, string.format("🛒 %s te compró %s por $%s", nombre(j), Sobres.info(m.clave).nombre, Coleccion.fmt(m.precio)))
			guardar(j); guardar(o)
			return { ok = true, msg = "🃏 Compraste " .. Sobres.info(m.clave).nombre, visita = vistaTienda(t), perfil = resumen(p, j) }
		end
		return { ok = false, error = "Acción inválida" }
	end)

	-- Duelo contra la compu con fuerza y premio propios (lo usa el torneo del Card Show)
	Calle.dueloBot = function(j, opciones)
		if ocupado(j) then return false, "Termina primero lo que estás haciendo" end
		return nuevoDuelo(j, nil, opciones)
	end

	-- La mesa de duelos de la banqueta arranca un duelo de práctica
	Tienda.alPractica = function(j)
		if Calle.enShow and Calle.enShow(j) then return end
		if ocupado(j) then avisar(j, "Termina primero lo que estás haciendo"); return end
		local ok, err = nuevoDuelo(j, nil)
		if not ok and err then avisar(j, "⚠️ " .. err) end
	end

	-- Invitaciones que vencen y limpieza cuando alguien se va
	task.spawn(function()
		while true do
			task.wait(2)
			local ahora = os.clock()
			for para, inv in pairs(invitaciones) do
				if ahora - inv.t > INVITACION_SEG then
					invitaciones[para] = nil
					if inv.de.Parent then avisar(inv.de, "⌛ " .. nombre(para) .. " no respondió la invitación") end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(j)
		invitaciones[j] = nil
		for para, inv in pairs(invitaciones) do if inv.de == j then invitaciones[para] = nil end end
		local tr = tratos[j]
		if tr then cerrarTrato(tr, "❌ " .. nombre(j) .. " salió del juego: se canceló el intercambio") end
		local tOtra = Tienda.ayudando[j]
		if tOtra then tOtra:quitarAyudante(nombre(j) .. " salió del juego") end
		local tMia = Tienda.de(j)
		if tMia and tMia.ayudante then tMia:quitarAyudante("Tu amigo se fue: ya no ayudas en su tienda") end
		local d = duelos[j]
		if d and not d.fin then
			if d.practica then duelos[j] = nil
			else terminarDuelo(d, d.a == j and d.b or d.a, nombre(j) .. " salió del juego") end
		end
		ultima[j] = nil
	end)
end

return Calle
