--!nocheck
-- Servidor de Criaturas TCG: aquí se decide el dinero, las cartas y los sobres.
local Players = game:GetService("Players")
Players.CharacterAutoLoads = false -- el personaje aparece hasta que el jugador toca JUGAR en la portada (como My Trading Card Shop)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Sobres = require(Compartido.Sobres)
local Reloj = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Reloj")) -- el día cambia a las 00:00 UTC (6 PM en CDMX)
local Perfiles = require(script.Perfiles)
local Tienda = require(script.Tienda)
local Ciudad = require(script.Ciudad)
local Progreso = require(script.Progreso)
local Seguro = require(script.Seguro)
local Coleccion = require(script.Coleccion)
local CardShow = require(script.CardShow)
local PhysicsService = game:GetService("PhysicsService")
pcall(function()
	PhysicsService:RegisterCollisionGroup("Clientes")
	PhysicsService:CollisionGroupSetCollidable("Clientes", "Clientes", false)
end)

-- Remotos
local remotos = Instance.new("Folder"); remotos.Name = "Remotos"
local fObtener = Instance.new("RemoteFunction"); fObtener.Name = "ObtenerPerfil"; fObtener.Parent = remotos
local fAbrir = Instance.new("RemoteFunction"); fAbrir.Name = "ComprarYAbrir"; fAbrir.Parent = remotos
local fPrueba = Instance.new("RemoteFunction"); fPrueba.Name = "DineroPrueba"; fPrueba.Parent = remotos
local fPedirCaja = Instance.new("RemoteFunction"); fPedirCaja.Name = "PedirCaja"; fPedirCaja.Parent = remotos
local fPrecio = Instance.new("RemoteFunction"); fPrecio.Name = "Precio"; fPrecio.Parent = remotos
local fAbrirTienda = Instance.new("RemoteFunction"); fAbrirTienda.Name = "AbrirTienda"; fAbrirTienda.Parent = remotos
local eEstado = Instance.new("RemoteEvent"); eEstado.Name = "Estado"; eEstado.Parent = remotos
local eAviso = Instance.new("RemoteEvent"); eAviso.Name = "Aviso"; eAviso.Parent = remotos
local fEntrar = Instance.new("RemoteFunction"); fEntrar.Name = "Entrar"; fEntrar.Parent = remotos -- JUGAR en la portada: aparece el personaje en su tienda
local fDeCero = Instance.new("RemoteFunction"); fDeCero.Name = "EmpezarDeCero"; fDeCero.Parent = remotos -- portada: borrar la partida (con respaldo)
local fDiag = Instance.new("RemoteFunction"); fDiag.Name = "Diagnostico"; fDiag.Parent = remotos -- solo probadores: cómo va la ciudad en el servidor
local eTorneo = Instance.new("RemoteEvent"); eTorneo.Name = "TorneoTienda"; eTorneo.Parent = remotos -- cuadro del torneo en tu tienda, en vivo
local eResumenDia = Instance.new("RemoteEvent"); eResumenDia.Name = "ResumenDia"; eResumenDia.Parent = remotos
local fIniciarCobro = Instance.new("RemoteFunction"); fIniciarCobro.Name = "IniciarCobro"; fIniciarCobro.Parent = remotos
local fTerminarCobro = Instance.new("RemoteFunction"); fTerminarCobro.Name = "TerminarCobro"; fTerminarCobro.Parent = remotos
local eCancelarCobro = Instance.new("RemoteEvent"); eCancelarCobro.Name = "CancelarCobro"; eCancelarCobro.Parent = remotos
local eAbrirCobro = Instance.new("RemoteEvent"); eAbrirCobro.Name = "AbrirCobro"; eAbrirCobro.Parent = remotos
local eExplicar = Instance.new("RemoteEvent"); eExplicar.Name = "Explicar"; eExplicar.Parent = remotos
local eEscenario = Instance.new("RemoteEvent"); eEscenario.Name = "Escenario"; eEscenario.Parent = remotos
local eShow = Instance.new("RemoteEvent"); eShow.Name = "Show"; eShow.Parent = remotos
local eTomado = Instance.new("RemoteEvent"); eTomado.Name = "SobreTomado"; eTomado.Parent = remotos
local ePaquete = Instance.new("RemoteEvent"); ePaquete.Name = "PaqueteGradeo"; ePaquete.Parent = remotos
local eMenu = Instance.new("RemoteEvent"); eMenu.Name = "AbrirMenu"; eMenu.Parent = remotos
local eNivel = Instance.new("RemoteEvent"); eNivel.Name = "SubioNivel"; eNivel.Parent = remotos
local fProgreso = Instance.new("RemoteFunction"); fProgreso.Name = "Progreso"; fProgreso.Parent = remotos
local fColeccion = Instance.new("RemoteFunction"); fColeccion.Name = "Coleccion"; fColeccion.Parent = remotos
remotos.Parent = ReplicatedStorage

-- Solo mientras probamos: quienes pueden darse dinero con el botón de prueba (dueño del juego)
local PROBADORES = { [12143870341] = true }
-- 7.15: al lanzar (entrega 9) se pone LANZADO = true y se apagan las herramientas de prueba para todos
-- (dinero de prueba, diagnóstico, gradeo ya…), aunque sigan en la lista de probadores.
local LANZADO = false
local function esProbador(j) return not LANZADO and (PROBADORES[j.UserId] == true or j.UserId == game.CreatorId) end

local rng = Random.new()
local function aleatorio() return rng:NextNumber() end
local ultimaAccion: { [Player]: number } = {}

local function resumen(p, j)
	local vistas, unicas, total = {}, 0, 0
	for clave, cant in pairs(p.coleccion) do
		total += cant
		local n = tonumber((string.gsub(clave, "%*", "")))
		if n and n <= 206 and not vistas[n] then vistas[n] = true; unicas += 1 end
	end
	local hoy = Reloj.hoy()
	local temp = Sobres.temporadaActiva(hoy.month, hoy.day)
	local t = Tienda.de(j)
	Progreso.asegurar(p)
	local misPend = 0
	if p.misiones then for _, m in ipairs(p.misiones.lista) do if m.hecha and not m.cobrada then misPend += 1 end end end
	local cal, nRes = Progreso.calificacion(p)
	return { tienda = t and t:estado() or nil, probador = esProbador(j), dinero = p.dinero, nivel = p.nivel, xp = p.xp, xpNec = Progreso.xpNecesaria(p.nivel), unicas = unicas, total = total,
		sobresAbiertos = p.sobresAbiertos, tutorial = p.tutorial == true, temporada = temp and temp.sobre or nil,
		misionesPend = misPend, logrosPend = Progreso.logrosPorCobrar(p, unicas), regalos = p.sobresRegalo, coleccion0 = p.coleccion0,
		rachaPend = p.racha and not p.racha.cobrado, paquete = #(p.paquete or {}), calificacion = cal, resenas = nRes, empleado = next(p.empleados or {}) ~= nil,
		cardshow = p.cs ~= nil and (not p.cs.inscrito or p.tienda.dia >= p.cs.dia), csInfo = CardShow.info and CardShow.info(p) or nil, temporadaDias = temp and Sobres.diasRestantes and Sobres.diasRestantes(temp, hoy) or nil, temporadaNombre = temp and temp.nombre or nil, ajustes = p.ajustes,
		gemas = p.gemas or 0, vip = p.pases ~= nil and p.pases.vip == true }
end

local abrirSobreDe -- se define más abajo
local function prepararTienda(j, p)
	local t = Tienda.construir(j, p, function(msg) eAviso:FireClient(j, msg) end)
	t.emitir = function(self) eEstado:FireClient(j, resumen(p, j)) end
	t.emitirResumen = function(r)
		-- primero se revisan invitaciones del día nuevo, para que el resumen diga si mañana (ya «hoy») hay Card Show
		if CardShow.revisar then CardShow.revisar(j, p, false, true) end
		r.cardshow = CardShow.info and CardShow.info(p) or nil
		eResumenDia:FireClient(j, r)
	end
	t.abrirEscenario = function() eEscenario:FireClient(j) end
	-- Paquete de gradeo en la plataforma: al abrirlo se muestran las calificaciones
	t.alAbrirPaquete = function()
		local ok, items = Coleccion.abrirPaquete(p)
		if ok then ePaquete:FireClient(j, items); t:pintarPaquete(); t:emitir() end
	end
	-- El día del Card Show (si estás inscrito), abrir la tienda hace que te lo pierdas: hay que confirmarlo
	-- (volver a tocar Abrir en menos de 20 segundos, o el botón del resumen del día)
	local avisoShow = 0
	t.antesDeAbrir = function()
		if not (p.cs and p.cs.inscrito and p.tienda.dia == p.cs.dia) then return true end
		if os.clock() - avisoShow < 20 then return true end
		avisoShow = os.clock()
		local inf = CardShow.info(p)
		t.avisar(string.format("🎪 ¡Hoy es %s %s! Ve desde 🎪 Card Show. Si de todos modos quieres abrir la tienda (y perderte el show), toca Abrir otra vez.", inf.articulo, inf.nombre))
		if t.abrirMenu then t.abrirMenu("cardshow") end
		return false
	end
	t.abrirMenu = function(cual) eMenu:FireClient(j, cual) end
	t.alSubir = function(nivel, premio, desbloqueo) eNivel:FireClient(j, nivel, premio, desbloqueo) end
	Progreso.asegurar(p)
	Progreso.revisarMisiones(p) -- misiones del día real
	-- si sigue conectado al cambio de día (6 PM de México), le llegan las misiones nuevas
	task.spawn(function()
		while j.Parent and not t.destruido do
			task.wait(math.min(600, Progreso.faltaMedianoche() + 2))
			if j.Parent and Perfiles.cargados[j] == p and Progreso.revisarMisiones(p) then
				if t.avisar then t.avisar("🎯 ¡Nuevo día! Ya tienes misiones nuevas en 🎯 Misiones") end
				t:emitir()
			end
		end
	end)
	t.rachaPendiente = Progreso.revisarRacha(p) -- se abre al tocar JUGAR (fEntrar)
	-- «Tomar uno» del estante: se abre gratis (el sobre ya se pagó con la caja)
	t.abrirTomado = function(tipo)
		local cartas, nuevas, god = abrirSobreDe(j, p, tipo)
		eTomado:FireClient(j, tipo, cartas, nuevas, resumen(p, j), god)
	end
	t.abrirCobro = function(tk, n) eAbrirCobro:FireClient(j, tk, n) end
	t.alExplicar = function(emoji, titulo, texto) eExplicar:FireClient(j, emoji, titulo, texto) end
	-- El personaje aparece hasta que el jugador toca JUGAR (la tienda y la calle ya están armadas y su celular
	-- ya las ve). Aparece en el SpawnLocation de su propia tienda (Roblox calcula la altura correcta), sin poder
	-- caerse ni voltearse. Lección de las versiones 38-40 (personajes hundidos o volteados al entrar).
	j.RespawnLocation = t.puntoAparicion
	local function llevar(char)
		local hum = char:WaitForChild("Humanoid", 10)
		local raiz = char:WaitForChild("HumanoidRootPart", 10)
		if hum then
			hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
			hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
			-- Sin saltos: en una tienda no hace falta y así nadie se sube a los muebles (también quita el botón de saltar del celular)
			hum.UseJumpPower = false; hum.JumpHeight = 0
			-- sin regeneración automática (CharacterAutoLoads apagado): si se regenera, reaparece en su tienda
			hum.Died:Connect(function() task.delay(3, function() if j.Parent and not t.destruido then j:LoadCharacter() end end) end)
		end
		if raiz then
			-- respaldo: si por algo no apareció en su tienda, se lleva a la altura correcta según su estatura
			if hum and (raiz.Position - t.spawn).Magnitude > 8 then
				local y = 1 + hum.HipHeight + raiz.Size.Y / 2 + 0.1
				char:PivotTo(CFrame.new(Vector3.new(t.spawn.X, y, t.spawn.Z)))
				raiz.AssemblyLinearVelocity = Vector3.zero; raiz.AssemblyAngularVelocity = Vector3.zero
			end
			-- vigilante: si el personaje queda debajo del piso (todos los pisos están a la altura 0-1), regresa a la tienda
			task.spawn(function()
				while raiz.Parent and j.Parent do
					task.wait(2)
					if raiz.Parent and raiz.Position.Y < 1.2 and not raiz.Anchored and hum then
						char:PivotTo(CFrame.new(Vector3.new(t.spawn.X, 1 + hum.HipHeight + raiz.Size.Y / 2 + 0.1, t.spawn.Z)))
						raiz.AssemblyLinearVelocity = Vector3.zero; raiz.AssemblyAngularVelocity = Vector3.zero
					end
				end
			end)
		end
	end
	local conChar = j.CharacterAdded:Connect(llevar)
	t.alDestruir = function() t.destruido = true; conChar:Disconnect() end
	-- coloca al personaje de pie en su tienda, a la altura de su estatura, sin velocidad (PivotTo no lo «sube»
	-- encima de lo que tenga arriba, como hace el SpawnLocation)
	local function colocar(char)
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local raiz = char and char:FindFirstChild("HumanoidRootPart")
		if not (hum and raiz) then return end
		local y = 1 + hum.HipHeight + raiz.Size.Y / 2 + 0.1
		char:PivotTo(CFrame.new(Vector3.new(t.spawn.X, y, t.spawn.Z)))
		raiz.AssemblyLinearVelocity = Vector3.zero; raiz.AssemblyAngularVelocity = Vector3.zero
	end
	t.entrar = function()
		if j.Character then return end
		j:LoadCharacter()
		colocar(j.Character)
		task.delay(0.3, function() if j.Character then colocar(j.Character) end end)
		task.delay(1.5, function()
			if not j.Parent then return end
			if t.rachaPendiente then t.rachaPendiente = false; eMenu:FireClient(j, "racha") end
			if CardShow.revisar then CardShow.revisar(j, p, true) end
		end)
	end
	task.delay(2, function() t:emitir() end)
end

-- La ciudad (calle de 6 lotes, plaza, torres) se arma UNA vez al iniciar el servidor, en su propio hilo
-- y protegida: si falla, el juego sigue y las tiendas se construyen igual. (Versión 38: armarla dentro de la
-- tienda del primer jugador hizo que, al fallar o tardar, nadie tuviera tienda.)
task.spawn(function()
	if not Ciudad.MUNDO_ACTIVO then return end
	local ok, err = pcall(Ciudad.mundo)
	if not ok then warn("[Ciudad] no se pudo armar la ciudad: " .. tostring(err)) end
end)

-- Entrega 8 · pagos con Robux y gemas
local Pagos = require(script.Pagos).iniciar({ Perfiles = Perfiles, Tienda = Tienda, Progreso = Progreso, Coleccion = Coleccion, resumen = resumen, remotos = remotos })

local function recibir(j)
	local p = Perfiles.cargar(j)
	if not p then return end
	Pagos.asegurar(p)
	Pagos.alEntrar(j)
	local ok, err = pcall(prepararTienda, j, p)
	if not ok then
		warn("[Tienda] no se pudo armar la tienda de " .. j.Name .. ": " .. tostring(err))
		-- se muestra en pantalla para poder tomarle captura y saber exactamente qué falló
		task.delay(5, function() -- espera a que la pantalla del jugador ya esté escuchando
			if j.Parent then eAviso:FireClient(j, "⚠️ No se pudo armar tu tienda. Mándanos captura: " .. tostring(err)) end
		end)
	end
end
Players.PlayerAdded:Connect(recibir)
for _, j in ipairs(Players:GetPlayers()) do task.spawn(recibir, j) end

Tienda.alTorneo = function(t, vista) if t.jugador.Parent then eTorneo:FireClient(t.jugador, vista, t.vistaPersonalizado and t:vistaPersonalizado() or nil) end end

Seguro.invocar(fDiag, function(j)
	if not esProbador(j) then return nil end
	local d = Ciudad.diagnostico()
	local t = Tienda.de(j)
	d.lote = t and t.lote or nil
	d.jugadores = #Players:GetPlayers()
	return d
end)

Seguro.invocar(fEntrar, function(j)
	local t = Tienda.de(j)
	if not t then return false end
	local ok, err = pcall(t.entrar)
	if not ok then warn("[Entrar] " .. tostring(err)); return false end
	return true
end)

-- Empezar de cero: guarda un respaldo de la partida y arma una tienda nueva (solo desde la portada, sin personaje)
Seguro.invocar(fDeCero, function(j)
	local p, t = Perfiles.cargados[j], Tienda.de(j)
	if not p or not t or j.Character then return nil end
	local okR = Perfiles.respaldar(j)
	if not okR then return { ok = false, error = "No se pudo guardar el respaldo; no se borró nada. Intenta otra vez." } end
	t:destruir()
	Perfiles.reiniciar(j)
	local ok, err = pcall(prepararTienda, j, p)
	if not ok then warn("[EmpezarDeCero] " .. tostring(err)); return { ok = false, error = tostring(err) } end
	return { ok = true, perfil = resumen(p, j) }
end) -- por si alguien entró antes de que el script arrancara
Perfiles.alSalir = function(j)
	local t = Tienda.de(j)
	if t then t:destruir() end
end
Players.PlayerRemoving:Connect(function(j)
	local t = Tienda.de(j)
	if t then t:destruir() end
	Seguro.olvidar(j)
end)

Seguro.invocar(fPedirCaja, function(j, tipo, cantidad)
	local t = Tienda.de(j)
	if not t then return { ok = false, error = "Tu tienda aún no carga" } end
	if typeof(tipo) ~= "string" then tipo = "origen" end
	local ok, err = t:pedirCaja(tipo, cantidad)
	t:emitir()
	return { ok = ok, error = err }
end, 4)
Seguro.invocar(fPrecio, function(j, tipo, delta)
	local t = Tienda.de(j)
	if not t or typeof(tipo) ~= "string" or typeof(delta) ~= "number" then return false end
	return t:cambiarPrecio(tipo, delta)
end, 6)
-- Álbum, gradeo, mesa y vitrina: una sola función con la acción
Seguro.invocar(fColeccion, function(j, accion, a, b)
	local p = Perfiles.cargados[j]
	if not p then return nil end
	local now = os.clock()
	if accion ~= "ver" then
		if ultimaAccion[j] and now - ultimaAccion[j] < 0.25 then return { ok = false, error = "Más despacio" } end
		ultimaAccion[j] = now
	end
	local ok, extra = true, nil
	local tt = Tienda.de(j)
	if accion == "gradear" then ok, extra = Coleccion.gradear(p, a, b); if ok then Progreso.sumar(p, "gradeados", 1, tt and tt.avisar) end
	elseif accion == "alSobre" then ok, extra = Coleccion.agregarAlSobre(p, a)
	elseif accion == "quitarSobre" then ok, extra = Coleccion.quitarDelSobre(p, tonumber(a))
	elseif accion == "enviarSobre" then ok, extra = Coleccion.enviarSobre(p, b or a); if ok then Progreso.sumar(p, "gradeados", extra.n, tt and tt.avisar) end
	elseif accion == "resolver" then ok, extra = Coleccion.resolver(p, tonumber(a), b); if ok and b == "vender" then Progreso.darXP(p, 2, tt and tt.alSubir) end
	elseif accion == "mesa" then ok, extra = Coleccion.ponerEnMesa(p, a, tonumber(b))
	elseif accion == "quitarMesa" then ok, extra = Coleccion.quitarDeMesa(p, tonumber(a))
	elseif accion == "aColeccion" then if tt then ok, extra = tt:aColeccion(a) else ok, extra = false, "Tu tienda aún no carga" end
	elseif accion == "deColeccion" then if tt then ok, extra = tt:deColeccion(a) else ok, extra = false, "Tu tienda aún no carga" end
	elseif accion == "abrirPaquete" then
		ok, extra = Coleccion.abrirPaquete(p)
		if ok and tt then tt:pintarPaquete() end
		if ok and tt and tt.revisarCartasCaras then pcall(tt.revisarCartasCaras, tt) end
		if ok and tt and tt.explicar then
			tt:explicar("gradeo", "🏅", "¡Tus primeras cartas calificadas!", "Cada carta trae una calificación del 1 al 10: mientras más alta, más vale (un 10/10 vale 5 veces más). Ponlas en tu 🖼️ vitrina: los coleccionistas pagan el valor completo. O véndelas ya al 55 % si necesitas dinero rápido.")
		end
		if ok then return { ok = true, paquete = extra, estado = Coleccion.estado(p), perfil = resumen(p, j) } end
	end
	local t = Tienda.de(j)
	if t and accion ~= "ver" then t:pintarExhibicion() end
	if t and t.revisarCartasCaras and (accion == "resolver" or accion == "abrirPaquete") then pcall(t.revisarCartasCaras, t) end
	return { ok = ok, error = (not ok) and extra or nil, nueva = ok and type(extra) == "table" and extra or nil, estado = Coleccion.estado(p), perfil = resumen(p, j) }
end)

local function cercaDeCaja(j, t)
	local raiz = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
	return raiz and (raiz.Position - t.caja).Magnitude < 20
end
-- El ayudante (7.13) cobra en la caja de la tienda donde ayuda; el dinero es del dueño y él gana experiencia
Seguro.invocar(fIniciarCobro, function(j)
	local t = Tienda.cajaDe(j)
	if not t or not cercaDeCaja(j, t) then return nil end
	return t:iniciarCobro()
end)
Seguro.invocar(fTerminarCobro, function(j, id, valor)
	local t, ayudando = Tienda.cajaDe(j)
	if not t then return { ok = false, error = "Tu tienda aún no carga" } end
	local ok, err = t:terminarCobro(id, valor)
	if ok and ayudando then t:premioAyudante(j, 3) end
	local siguiente, n = nil, 0
	if ok and t.fila[1] then siguiente, n = t:iniciarCobro() end
	return { ok = ok, error = err, siguiente = siguiente, quedan = n }
end, 6)
Seguro.evento(eCancelarCobro, function(j)
	local t = Tienda.cajaDe(j)
	if t then t:cancelarCobro() end
end)

Seguro.invocar(fAbrirTienda, function(j, accion)
	local t = Tienda.de(j)
	if not t then return false end
	if CardShow.enShow and CardShow.enShow(j) and accion ~= "tutorial" then t.avisar("Estás en el Card Show: tu tienda no abre hoy"); return false end
	if accion == "cerrar" then t:cerrarPuertas()
	elseif accion == "tutorial" then t.perfil.tutorial = true
	elseif accion == "confirmar" then t:abrir(true)
	else t:abrir() end
	return true
end)

Seguro.invocar(fPrueba, function(j, que)
	local p = Perfiles.cargados[j]
	if not p or not esProbador(j) then return nil end
	local t0 = Tienda.de(j)
	if que == "god" then -- solo para probar: el siguiente sobre que abras es God Pack
		p.forzarGod = true
		if t0 then t0.avisar("🧪 El siguiente sobre que abras será God Pack") end
		return resumen(p, j)
	elseif que == "gemas" then -- solo para probar: +500 gemas (para probar la tienda de gemas sin gastar Robux)
		p.gemas = (p.gemas or 0) + 500
		if t0 then t0.avisar("🧪 +500 💠 de prueba") end
	elseif que == "mitica" then -- solo para probar: una Mítica Arte suelta y otra ya gradeada 10/10
		Coleccion.asegurar(p)
		local lista = {}
		for n, c in pairs(Sobres.cartas) do if c.rareza == "mitica_arte_especial" then table.insert(lista, tostring(n)) end end
		table.sort(lista)
		local a, b = lista[math.random(#lista)], lista[math.random(#lista)]
		p.coleccion[a] = (p.coleccion[a] or 0) + 1
		table.insert(p.gradeListas, { id = p.sigId, clave = b, nota = 10, valor = Coleccion.valorGradeada(b, 10) })
		p.sigId += 1
		if t0 then
			t0.avisar("🧪 Mítica Arte: una suelta en tu álbum y una 10/10 en 🏅 Gradeo → Gradeadas")
			if t0.revisarCartasCaras then t0:revisarCartasCaras() end
		end
		return resumen(p, j)
	elseif que == "gradeo10" then -- solo para probar: todo lo que regrese del gradeo sale 10/10 (para ver el festejo)
		p.forzar10 = not p.forzar10
		local t0 = Tienda.de(j)
		if t0 then t0.avisar(p.forzar10 and "🧪 Gradeo 10/10 PRENDIDO: lo que regrese sale 10/10. Usa «Gradeo ya»" or "🧪 Gradeo 10/10 apagado") end
	elseif que == "gradeo" then -- solo para probar: lo que está en gradeo regresa ya, en su paquete
		Coleccion.asegurar(p)
		for _, g in ipairs(p.gradeando) do g.listoDia = 0 end
		local n = Coleccion.revisar(p)
		if t0 then
			if n > 0 then t0.avisar("🧪 Llegó el paquete de gradeo junto a tu plataforma"); t0:pintarPaquete() else t0.avisar("🧪 No tienes cartas en gradeo: manda una primero") end
		end
		return resumen(p, j)
	end
	p.dinero += 100
	-- solo para probar: también da experiencia para poder probar niveles, desbloqueos y a Toño
	local t = Tienda.de(j)
	Progreso.asegurar(p)
	Progreso.darXP(p, 100, t and t.alSubir)
	return resumen(p, j)
end)

Seguro.invocar(fObtener, function(j)
	local p = Perfiles.cargados[j]
	local espera = 0
	while not p and espera < 75 and j.Parent do task.wait(0.25); espera += 0.25; p = Perfiles.cargados[j] end -- hasta 75 s: el servidor anterior puede tardar en soltar la partida
	return p and resumen(p, j) or nil
end)

-- Abre un sobre: cuenta para misiones y logros. Lo usan la compra, los regalos y «Tomar uno».
abrirSobreDe = function(j, p, sobreId)
	local cartas, god = Sobres.abrir(sobreId, aleatorio, nil, p.forzarGod == true)
	p.forzarGod = nil
	local nuevas = {}
	for i, k in ipairs(cartas) do
		nuevas[i] = (p.coleccion[k] or 0) == 0
		p.coleccion[k] = (p.coleccion[k] or 0) + 1
	end
	p.sobresAbiertos += 1
	local t = Tienda.de(j)
	Progreso.sumar(p, "abiertos", 1, t and t.avisar)
	Progreso.xpColeccion(p, sobreId, 3, t and t.avisar, Tienda.nombreGrupo and Tienda.nombreGrupo(Progreso.grupoDe(sobreId))) -- habilidades (7.12)
	-- 7.16: abrir sobres (lo más divertido) también da experiencia de nivel
	Progreso.darXP(p, Progreso.XP_SOBRE, t and t.alSubir)
	if t then -- la mejor carta del día va en el resumen
		for _, k in ipairs(cartas) do
			local inf = Sobres.info(k)
			if not t.hoy.mejor or inf.valor > t.hoy.mejor.valor then t.hoy.mejor = { clave = k, valor = inf.valor, nombre = inf.nombre } end
		end
		t.hoy.abiertos = (t.hoy.abiertos or 0) + 1
	end
	if god then p.godPacks = (p.godPacks or 0) + 1 end
	return cartas, nuevas, god
end

Seguro.invocar(fAbrir, function(j, sobreId, enEscenario)
	local p = Perfiles.cargados[j]
	if not p or typeof(sobreId) ~= "string" then return { ok = false, error = "Partida no cargada" } end
	local ahora = os.clock()
	if ultimaAccion[j] and ahora - ultimaAccion[j] < 0.5 then return { ok = false, error = "Más despacio" } end
	ultimaAccion[j] = ahora
	local def = Sobres.datos.sobres[sobreId]
	if not def then return { ok = false, error = "Sobre inválido" } end
	if def.temporada then
		local hoy = Reloj.hoy()
		local t = Sobres.temporadaActiva(hoy.month, hoy.day)
		if not t or t.sobre ~= sobreId then return { ok = false, error = "Este sobre no está disponible hoy" } end
	end
	local nivelMin = Sobres.desbloqueo(p, sobreId)
	if not nivelMin then return { ok = false, error = "Primero elige tu colección" } end
	if p.nivel < nivelMin then return { ok = false, error = "Se desbloquea en el nivel " .. nivelMin } end
	if p.dinero < def.costo then return { ok = false, error = "No te alcanza: cuesta $" .. def.costo } end
	p.dinero -= def.costo
	local cartas, nuevas, god = abrirSobreDe(j, p, sobreId)
	if enEscenario == true then
		local t = Tienda.de(j)
		if t then t:iniciarShow(cartas) end
	end
	return { ok = true, cartas = cartas, nuevas = nuevas, god = god, perfil = resumen(p, j) }
end, 6)

-- ===== Progreso: misiones, recompensas diarias, logros, regalos, decoración, empleado y exclusivo =====
local function unicasDe(p)
	local vistas, u = {}, 0
	for clave in pairs(p.coleccion) do
		local n = tonumber((string.gsub(clave, "%*", "")))
		if n and n <= 206 and not vistas[n] then vistas[n] = true; u += 1 end
	end
	return u
end
local manejarProgreso
-- Envuelto: si algo falla, el jugador recibe un aviso con el error y la ventana no se traba
Seguro.invocar(fProgreso, function(j, accion, a)
	local ok, r = pcall(manejarProgreso, j, accion, a)
	if ok then return r end
	warn("[Progreso] " .. tostring(accion) .. ": " .. tostring(r))
	return { ok = false, error = "Algo falló en el servidor (" .. tostring(accion) .. "): " .. tostring(r) }
end)
manejarProgreso = function(j, accion, a)
	local p = Perfiles.cargados[j]
	local t = Tienda.de(j)
	if not p or not t then return nil end
	Progreso.asegurar(p)
	Progreso.revisarMisiones(p)
	local ahora = os.clock()
	if accion ~= "ver" then
		if ultimaAccion[j] and ahora - ultimaAccion[j] < 0.3 then return { ok = false, error = "Más despacio" } end
		ultimaAccion[j] = ahora
	end
	local res = { ok = true }
	if accion == "cobrarMision" then
		local ok, pr = Progreso.cobrarMision(p, tonumber(a) or 0, t.alSubir, t.avisar)
		res.ok = ok; if ok then res.msg = string.format("🎯 +$%s · +%d XP", Coleccion.fmt(pr.dinero), pr.xp) end
		if ok and Progreso.revisarMisiones(p) then t.avisar("🎯 ¡Terminaste las misiones de bienvenida! Ya tienes las misiones del día") end
	elseif accion == "cobrarRacha" then
		local ok, pr = Progreso.cobrarRacha(p)
		res.ok = ok; if ok then res.msg = "🎁 Recompensa del día: " .. pr.txt end
	elseif accion == "cobrarLogro" then
		local ok, premio, nombre = Progreso.cobrarLogro(p, a, unicasDe(p), t.alSubir)
		res.ok = ok; if ok then res.msg = string.format("🏆 %s: +$%s", nombre, Coleccion.fmt(premio)) end
	elseif accion == "regalo" then
		if typeof(a) ~= "string" or not Sobres.datos.sobres[a] or (p.sobresRegalo[a] or 0) <= 0 then return { ok = false, error = "No tienes ese sobre de regalo" } end
		p.sobresRegalo[a] -= 1
		res.cartas, res.nuevas, res.god = abrirSobreDe(j, p, a)
	elseif accion == "elegirColeccion" then
		-- Colecciones nuevas: la que elijas sale desde ya (con 2 sobres de regalo); las otras dos en los niveles 4 y 6
		if p.coleccion0 then return { ok = false, error = "Ya elegiste tu colección" } end
		if not table.find(Sobres.COLECCIONES, a) then return { ok = false, error = "Colección inválida" } end
		p.coleccion0 = a
		p.sobresRegalo[a] = (p.sobresRegalo[a] or 0) + 2
		local t = Tienda.de(j); if t then t:emitir() end
	elseif accion == "resenas" then
		return { ok = true, resenas = Progreso.vistaResenas(p) }
	elseif accion == "comprarLocal" then
		local ok, err = t:comprarLocal(tostring(a))
		if not ok then res.ok = false; res.error = err end
	elseif accion == "comprarDecor" then
		res.ok, res.error = t:comprarDecor(a)
	elseif accion == "empleado" then
		if type(a) == "table" then res.ok, res.error = t:contratar(tostring(a.id), a.si == true)
		else res.ok, res.error = t:contratar("tono", a == true) end
	elseif accion == "reglasSueltas" then
		res.ok, res.error = t:cambiarReglasSueltas(a)
	elseif accion == "exclusivo" then
		res.ok, res.error = t:comprarExclusivo()
	elseif accion == "venderMueble" then
		res.ok, res.error = t:venderMueble(tostring(a))
	elseif accion == "venderDecor" then
		res.ok, res.error = t:venderDecor(tostring(a))
	elseif accion == "moverMesa" then
		if type(a) ~= "table" then return { ok = false, error = "Movimiento inválido" } end
		res.ok, res.error = t:moverMesa(tostring(a.id), a.dx, a.dz, a.girar == true)
		if res.ok then return { ok = true } end -- respuesta corta: se mueve muchas veces seguidas
	elseif accion == "pintar" then
		if type(a) ~= "table" then return { ok = false, error = "Color inválido" } end
		res.ok, res.error = t:pintar(tostring(a.s), a.c)
	elseif accion == "mercancia" then
		res.ok, res.error = t:pedirMercancia(tostring(a))
	elseif accion == "mejorar" then
		if type(a) ~= "table" then return { ok = false, error = "Mejora inválida" } end
		res.ok, res.error = Progreso.mejorar(p, tostring(a.g), tostring(a.m))
		if res.ok then res.msg = "⭐ ¡Mejora aprendida!"; t:emitir() end
	elseif accion == "ajustes" then
		if type(a) ~= "table" then return { ok = false } end
		p.ajustes = { musica = math.clamp(math.floor(tonumber(a.musica) or 10), 0, 10), efectos = math.clamp(math.floor(tonumber(a.efectos) or 10), 0, 10) }
		return { ok = true, ajustes = p.ajustes }
	elseif accion == "torneo" then
		res.ok, res.error = t:organizarTorneo(tostring(a))
		if res.ok then res.msg = "🏆 ¡Torneo organizado! Ve a tu Sala de juego" end
	elseif accion == "torneoPersonal" then
		res.ok, res.error = t:abrirInscripciones(a)
	elseif accion == "cancelarTorneoPersonal" then
		res.ok, res.error = t:cancelarInscripciones()
	end
	local u = unicasDe(p)
	local lista = {}
	if p.misiones then
		for i, m in ipairs(p.misiones.lista) do
			local key; for _, x in ipairs(Progreso.MISIONES) do if x.id == m.id then key = x.key end end
			lista[i] = { txt = Progreso.textoMision(m), meta = m.meta, valor = math.min(m.meta, p.misiones.cont[key] or 0), hecha = m.hecha, cobrada = m.cobrada }
		end
	end
	res.misiones = lista
	res.premioMision = Progreso.premioMision(p.nivel)
	res.bono = p.misiones and p.misiones.bono
	res.faltaMisiones = Progreso.faltaMedianoche()
	res.racha = { dias = p.racha.dias, cobrado = p.racha.cobrado, premios = Progreso.RACHA }
	res.logros = Progreso.listaLogros(p, u)
	res.decor = {}
	for _, d in ipairs(Progreso.DECOR) do table.insert(res.decor, { id = d.id, nombre = d.nombre, desc = d.desc, costo = d.costo, nivel = d.nivel, amb = d.amb, tiene = table.find(p.decor, d.id) ~= nil, reembolso = Progreso.reembolso(d.costo) }) end
	res.ambiente = Progreso.ambiente(p)
	local A = Progreso.AMPLIACION
	res.ampliacion = { id = A.id, nombre = A.nombre, desc = A.desc, costo = A.costo, nivel = A.nivel, tiene = p.ampliado == true }
	res.muebles = {}
	for _, mb in ipairs(Progreso.MUEBLES) do
		table.insert(res.muebles, { id = mb.id, tipo = mb.tipo, nombre = mb.nombre, desc = mb.desc, costo = mb.costo, nivel = mb.nivel, tiene = p.muebles[mb.id] == true,
			requiere = mb.requiere and not p.muebles[mb.requiere] and Progreso.MUEBLE[mb.requiere].nombre or nil, zona = mb.zona == true, sinSala = mb.sinSala == true, reembolso = Progreso.reembolso(mb.costo) })
	end
	res.tarifaMesa = Progreso.tarifaMesa(p)
	res.construir = t:vistaConstruir() -- pintar, 2ª ampliación y torneos (7.11b)
	res.negocio = t:vistaNegocio() -- mercancía, habilidades y clientes regulares (7.12)
	res.empleados = {}
	for _, e in ipairs(Progreso.EMPLEADOS) do table.insert(res.empleados, { id = e.id, nombre = e.nombre, genero = e.genero, nivel = e.nivel, sueldo = e.sueldo, txt = e.txt, rol = e.rol, tiene = p.empleados[e.id] == true }) end
	res.reglasSueltas = t:reglasSueltas()
	res.limitesSueltas = Progreso.LIMITES_SUELTAS
	res.exclusivo = Progreso.exclusivoHoy(p)
	res.perfil = resumen(p, j)
	if res.ok == false and not res.error then res.error = "No se pudo" end
	t:emitir()
	return res
end

-- Reacciones del público mientras volteas cartas, y el final del show
Seguro.evento(eShow, function(j, que, e)
	local t = Tienda.de(j)
	if not t then return end
	if que == "reaccion" then t:reaccionShow(e) elseif que == "fin" then t:terminarShow(false) end
end, 3)

Players.PlayerRemoving:Connect(function(j) ultimaAccion[j] = nil end)

-- Multijugador: visitas, compra en la mesa de otro, intercambios y duelos
local Calle = require(script.Calle)
Calle.iniciar({ Perfiles = Perfiles, Tienda = Tienda, Progreso = Progreso, Coleccion = Coleccion, resumen = resumen, remotos = remotos })
-- Card Shows: invitaciones, maleta, el salón del show, regateo y torneo
CardShow.iniciar({ Perfiles = Perfiles, Tienda = Tienda, Progreso = Progreso, Coleccion = Coleccion, Personas = require(script.Personas), Calle = Calle, resumen = resumen, remotos = remotos })
Calle.enShow = CardShow.enShow
print("[Criaturas TCG] Servidor listo")
