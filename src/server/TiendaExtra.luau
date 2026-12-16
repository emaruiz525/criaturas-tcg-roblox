--!nocheck
-- Entrega 7.11b: pintar la tienda, mover y vender muebles, Zona de coleccionistas (2ª ampliación) y
-- torneos en tu tienda. Se agrega a Tienda al final de Tienda.luau: require(TiendaExtra)(Tienda).
local Progreso = require(script.Parent:WaitForChild("Progreso"))
local Coleccion = require(script.Parent:WaitForChild("Coleccion"))
local Personas = require(script.Parent:WaitForChild("Personas"))
local Sobres = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Sobres"))

return function(Tienda)
	local H = Tienda._h
	local parte, cartel, globo, r2 = H.parte, H.cartel, H.globo, H.r2
	local cartaEnPieza = H.cartaEnPieza
	local MORADO = Color3.fromRGB(46, 30, 96)
	local MADERA = Color3.fromRGB(160, 110, 70)
	local SALA_Z1 = H.SALA_Z1                -- fondo de la Sala de juego (-48)
	local ZONA_Z1 = -68                      -- fondo de la Zona de coleccionistas (las torres de atrás empiezan en -72; antes -60, se agrandó 2 cuadros)
	local PX = H.PUERTA_SALA_X               -- las puertas van en x = 18

	local function prompt(padre, accion, objeto, visitas)
		local pr = Instance.new("ProximityPrompt"); pr.Style = Enum.ProximityPromptStyle.Custom; pr.ActionText = accion; pr.ObjectText = objeto
		pr.HoldDuration = 0; pr.MaxActivationDistance = 9; pr.RequiresLineOfSight = false
		if visitas then pr:SetAttribute("Visitas", true) end
		pr.Parent = padre
		return pr
	end

	-- ===================== Pintar la tienda =====================
	function Tienda:pintarColores()
		local p = self.perfil
		p.colores = p.colores or {}
		for _, d in ipairs(self.modelo:GetDescendants()) do
			if d:IsA("BasePart") then
				local s = d:GetAttribute("Superficie")
				local idx = s and p.colores[s]
				local c = idx and Progreso.COLORES[idx]
				if c then d.Color = Color3.fromRGB(c[2], c[3], c[4]) end
			end
		end
	end
	function Tienda:pintar(sup, idx)
		local p = self.perfil
		local ok = false
		for _, s in ipairs(Progreso.SUPERFICIES) do if s.id == sup then ok = true end end
		if not ok then return false, "Superficie inválida" end
		idx = tonumber(idx)
		if not idx or not Progreso.COLORES[idx] then return false, "Color inválido" end
		p.colores = p.colores or {}
		if p.colores[sup] == idx then return false, "Ya está de ese color" end
		if p.dinero < Progreso.COSTO_PINTAR then return false, "No te alcanza: cuesta $" .. Progreso.COSTO_PINTAR end
		p.dinero = r2(p.dinero - Progreso.COSTO_PINTAR); self.hoy.gastos = r2((self.hoy.gastos or 0) + Progreso.COSTO_PINTAR)
		p.colores[sup] = idx
		self:pintarColores()
		self:emitir()
		return true
	end

	-- ===================== Zona de coleccionistas (2ª ampliación) =====================
	function Tienda:pintarZona()
		local p, o, m = self.perfil, self.o, self.modelo
		if not (p.ampliado and p.ampliado2) then return end
		if not self.zonaHecha then
			self.zonaHecha = true
			local f = Instance.new("Folder"); f.Name = "ZonaColeccionistas"; f.Parent = m
			self.zonaCarpeta = f
			local function muro(nombre, tam, pos)
				local q = parte({ Name = nombre, Size = tam, Position = o + pos, Color = Color3.fromRGB(255, 240, 220), Material = Enum.Material.SmoothPlastic }, f)
				q:SetAttribute("Superficie", "paredes")
				return q
			end
			-- el fondo de la sala se cambia por uno con puerta (en x = 18, igual que la de la sala)
			if self.fondoSala then self.fondoSala:Destroy(); self.fondoSala = nil end
			local x0, x1 = PX - 4, PX + 4
			muro("FondoSalaConPuerta", Vector3.new(x0 + 24, 12, 1), Vector3.new((-24 + x0) / 2, 6.5, SALA_Z1))
			muro("FondoSalaConPuerta", Vector3.new(24 - x1, 12, 1), Vector3.new((x1 + 24) / 2, 6.5, SALA_Z1))
			muro("DintelZona", Vector3.new(8, 3, 1), Vector3.new(PX, 11, SALA_Z1))
			local pc = o + Vector3.new(PX, 10.7, SALA_Z1 + 0.7)
			cartel(parte({ Name = "CartelZona", Size = Vector3.new(7.6, 1.4, 0.2), CFrame = CFrame.lookAt(pc, pc + Vector3.new(0, 0, 1)), Color = MORADO }, f), "🏅 COLECCIONISTAS")
			local fondo = (SALA_Z1 + ZONA_Z1) / 2
			parte({ Name = "PisoZona", Size = Vector3.new(48, 1, SALA_Z1 - ZONA_Z1), Position = o + Vector3.new(0, 0.5, fondo), Color = Color3.fromRGB(225, 215, 250), Material = Enum.Material.WoodPlanks }, f):SetAttribute("Superficie", "piso")
			muro("FondoZona", Vector3.new(48, 12, 1), Vector3.new(0, 6.5, ZONA_Z1))
			muro("IzqZona", Vector3.new(1, 12, SALA_Z1 - ZONA_Z1), Vector3.new(-24, 6.5, fondo))
			muro("DerZona", Vector3.new(1, 12, SALA_Z1 - ZONA_Z1), Vector3.new(24, 6.5, fondo))
			parte({ Name = "PasilloZona", Size = Vector3.new(6, 0.05, 10), Position = o + Vector3.new(PX, 1.03, fondo), Color = Color3.fromRGB(176, 108, 255), CanCollide = false }, f)
			local l = parte({ Name = "LamparaZona", Size = Vector3.new(4, 0.4, 4), Position = o + Vector3.new(0, 11.6, fondo), Color = Color3.fromRGB(255, 240, 200), Material = Enum.Material.Neon }, f)
			local luz = Instance.new("PointLight"); luz.Range = 22; luz.Brightness = 1.2; luz.Parent = l
		end
		local f = self.zonaCarpeta
		-- Vitrina 2: pegada al fondo, mirando hacia la puerta
		if p.muebles.vitrina2 and not self.vitrina2 then
			local mv = Instance.new("Model"); mv.Name = "Mueble_vitrina2"; mv.Parent = f
			local c = o + Vector3.new(-6, 0, ZONA_Z1 + 2.5)
			parte({ Name = "VitrinaBase", Size = Vector3.new(10, 3, 3), Position = c + Vector3.new(0, 2.5, 0), Color = MORADO }, mv)
			parte({ Name = "VitrinaVidrio", Size = Vector3.new(10, 4, 3), Position = c + Vector3.new(0, 6, 0), Color = Color3.fromRGB(200, 230, 255), Transparency = 0.85, Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false }, mv)
			local pc = c + Vector3.new(0, 8.8, 1.6)
			local cv = parte({ Name = "CartelVitrina2", Size = Vector3.new(6, 1.2, 0.3), CFrame = CFrame.lookAt(pc, pc + Vector3.new(0, 0, 1)), Color = MORADO }, mv)
			cartel(cv, "Vitrina 2 ✦")
			local cartas = Instance.new("Folder"); cartas.Name = "CartasVitrina2"; cartas.Parent = mv
			self.vitrina2 = { pos = c, cartas = cartas, modelo = mv }
			local j = self.jugador
			prompt(cv, "Ver gradeadas", "Vitrina 2").Triggered:Connect(function(q) if q == j and self.abrirMenu then self.abrirMenu("gradeo") end end)
			prompt(cv, "Ver su vitrina", "Tienda de " .. j.DisplayName, true).Triggered:Connect(function(q) if q ~= j and Tienda.alVisitar then Tienda.alVisitar(q, self) end end)
		end
		-- Mesa de sueltas 2
		if p.muebles.mesaSueltas2 and not self.mesa2 then
			local mm = Instance.new("Model"); mm.Name = "Mueble_mesaSueltas2"; mm.Parent = f
			local c = o + Vector3.new(8, 0, (SALA_Z1 + ZONA_Z1) / 2 + 0.5)
			parte({ Name = "MesaSueltas2", Size = Vector3.new(9, 0.4, 5), Position = c + Vector3.new(0, 3.3, 0), Color = Color3.fromRGB(40, 110, 70), Material = Enum.Material.Fabric }, mm)
			for _, d in ipairs({ { -4, -2 }, { 4, -2 }, { -4, 2 }, { 4, 2 } }) do
				parte({ Name = "Pata", Size = Vector3.new(0.4, 2.8, 0.4), Position = c + Vector3.new(d[1], 1.9, d[2]), Color = MADERA }, mm)
			end
			local pc = c + Vector3.new(0, 5.6, -2.6)
			local cm = parte({ Name = "CartelMesa2", Size = Vector3.new(6, 1.2, 0.3), CFrame = CFrame.lookAt(pc, pc + Vector3.new(0, 0, 1)), Color = MORADO }, mm)
			cartel(cm, "Sueltas 2")
			local cartas = Instance.new("Folder"); cartas.Name = "CartasMesa2"; cartas.Parent = mm
			self.mesa2 = { pos = c, cartas = cartas, modelo = mm }
			local j = self.jugador
			prompt(cm, "Poner cartas", "Mesa de sueltas 2").Triggered:Connect(function(q) if q == j and self.abrirMenu then self.abrirMenu("album") end end)
			prompt(cm, "Ver cartas en venta", "Tienda de " .. j.DisplayName, true).Triggered:Connect(function(q) if q ~= j and Tienda.alVisitar then Tienda.alVisitar(q, self) end end)
		end
		self:pintarExhibicion()
	end

	-- A qué vitrina o mesa camina el cliente (con la zona hay dos de cada una)
	function Tienda:puntoVitrina()
		local p = self.perfil
		if self.vitrina2 and #p.vitrina > Coleccion.MAX_VITRINA and math.random() < 0.5 then return self.vitrina2.pos + Vector3.new(0, 3, 4.5) end
		return self.vitrinaPos + Vector3.new(-4, 3, 0)
	end
	function Tienda:puntoMesa()
		local p = self.perfil
		if self.mesa2 and #p.mesa > Coleccion.MAX_MESA and math.random() < 0.5 then return self.mesa2.pos + Vector3.new(0, 3, 4) end
		return self.mesaPos + Vector3.new(0, 3, -4)
	end

	-- Cartas en las mesas de sueltas y gradeadas en las vitrinas (las que no caben en la 1 van a la 2)
	function Tienda:pintarExhibicion()
		local p = self.perfil
		Coleccion.asegurar(p)
		self.cartasMesa:ClearAllChildren()
		if self.mesa2 then self.mesa2.cartas:ClearAllChildren() end
		for i, m in ipairs(p.mesa) do
			local base, carpeta, k = self.mesaPos, self.cartasMesa, i
			if i > Coleccion.MAX_MESA then
				if not self.mesa2 then break end
				base, carpeta, k = self.mesa2.pos, self.mesa2.cartas, i - Coleccion.MAX_MESA
			end
			local col, fil = (k - 1) % 4, math.floor((k - 1) / 4)
			local c = parte({ Name = "Suelta", Size = Vector3.new(1.3, 0.05, 1.8), Position = base + Vector3.new(-3.3 + col * 2.2, 3.53, -1.55 + fil * 2.5), CanCollide = false, Transparency = 1 }, carpeta)
			cartaEnPieza(c, m.clave, Enum.NormalId.Top)
			local tag = parte({ Name = "Precio", Size = Vector3.new(1.3, 0.05, 0.45), Position = c.Position + Vector3.new(0, 0.01, 1.15), CanCollide = false, Color = Color3.fromRGB(255, 210, 61) }, carpeta)
			cartel(tag, "$" .. Coleccion.fmt(m.precio), Enum.NormalId.Top).TextColor3 = Color3.fromRGB(27, 21, 56)
		end
		self.cartasVitrina:ClearAllChildren()
		if self.vitrina2 then self.vitrina2.cartas:ClearAllChildren() end
		for i, g in ipairs(p.vitrina) do
			if type(g) == "table" then
				local c
				if i <= Coleccion.MAX_VITRINA then
					c = parte({ Name = "Gradeada", Size = Vector3.new(0.12, 2.2, 1.45), Position = self.vitrinaPos + Vector3.new(-0.3, 5.3, -4 + (i - 1) * 1.6), CanCollide = false, Color = Color3.fromRGB(230, 240, 255) }, self.cartasVitrina)
					cartaEnPieza(c, g.clave, Enum.NormalId.Left)
				elseif self.vitrina2 then
					local k = i - Coleccion.MAX_VITRINA
					c = parte({ Name = "Gradeada", Size = Vector3.new(1.45, 2.2, 0.12), Position = self.vitrina2.pos + Vector3.new(-4 + (k - 1) * 1.6, 5.3, 0.3), CanCollide = false, Color = Color3.fromRGB(230, 240, 255) }, self.vitrina2.cartas)
					cartaEnPieza(c, g.clave, Enum.NormalId.Back) -- Back mira hacia +Z (hacia la puerta de la zona)
				end
				if c then
					local et = Instance.new("BillboardGui"); et.Size = UDim2.new(0, 46, 0, 22); et.StudsOffset = Vector3.new(0, 1.6, 0); et.MaxDistance = 25; et.Parent = c
					local tl = Instance.new("TextLabel"); tl.Size = UDim2.fromScale(1, 1); tl.BackgroundColor3 = Color3.fromRGB(176, 108, 255); tl.TextColor3 = Color3.new(1, 1, 1); tl.TextScaled = true; tl.Font = Enum.Font.FredokaOne; tl.Text = g.nota .. "/10"; tl.Parent = et
				end
			end
		end
	end

	-- ===================== Comprar (con la 2ª ampliación y sus muebles) =====================
	local comprarOriginal = Tienda.comprarLocal
	function Tienda:comprarLocal(id)
		local p = self.perfil
		local def = id == "zona" and Progreso.AMPLIACION2 or Progreso.MUEBLE[id]
		if not (id == "zona" or (def and def.zona)) then return comprarOriginal(self, id) end
		if not def then return false, "No existe" end
		if not p.ampliado then return false, "Primero compra la Sala de juego (ampliación)" end
		if id == "zona" then
			if p.ampliado2 then return false, "Ya tienes la Zona de coleccionistas" end
		else
			if not p.ampliado2 then return false, "Primero compra la Zona de coleccionistas (2ª ampliación)" end
			if p.muebles[id] then return false, "Ya lo tienes" end
		end
		if (p.nivel or 1) < def.nivel then return false, "Se desbloquea en el nivel " .. def.nivel end
		if p.dinero < def.costo then return false, "No te alcanza: cuesta $" .. def.costo end
		p.dinero = r2(p.dinero - def.costo); self.hoy.gastos = r2((self.hoy.gastos or 0) + def.costo)
		if id == "zona" then p.ampliado2 = true else p.muebles[id] = true end
		self:pintarLocal()
		self.avisar(id == "zona" and "🏅 ¡Abriste la Zona de coleccionistas! Está al fondo de la Sala de juego: pon una vitrina y una mesa de sueltas en 🛠️ Construir"
			or ("🪑 ¡Pusiste " .. def.nombre .. "! Ahí caben más cartas para vender"))
		self:emitir()
		return true
	end

	-- ===================== Vender muebles y adornos (te regresan la mitad) =====================
	function Tienda:venderMueble(id)
		local p = self.perfil
		local def = Progreso.MUEBLE[id]
		if not def or not p.muebles[id] then return false, "No tienes ese mueble" end
		if def.tipo == "mesa" then
			if self.torneo then return false, "Espera a que termine el torneo" end
			local me = self.mesas and self.mesas[id]
			if me and me.ocupada then return false, "Hay gente jugando en esa mesa: espera a que terminen" end
			if me then me.modelo:Destroy(); self.mesas[id] = nil end
		elseif def.tipo == "estante" then
			local k = id == "estante5" and 5 or 6
			if id == "estante5" and p.muebles.estante6 then return false, "Primero vende el Estante 6" end
			local st = p.tienda.estantes[k]
			if st and st.n > 0 then return false, "Vacía el estante antes de venderlo (todavía tiene sobres)" end
			local e = self.estantes[k]
			if e and e.modelo then e.modelo:Destroy() end
			table.remove(self.estantes, k); table.remove(p.tienda.estantes, k)
			self:pintarEstantes()
		elseif def.tipo == "vitrina" then
			if #p.vitrina > Coleccion.MAX_VITRINA then return false, "Quita las gradeadas de la Vitrina 2 antes de venderla" end
			if self.vitrina2 then self.vitrina2.modelo:Destroy(); self.vitrina2 = nil end
		elseif def.tipo == "sueltas" then
			if #p.mesa > Coleccion.MAX_MESA then return false, "Quita las cartas de la Mesa de sueltas 2 antes de venderla" end
			if self.mesa2 then self.mesa2.modelo:Destroy(); self.mesa2 = nil end
		end
		p.muebles[id] = nil
		if p.posMesas then p.posMesas[id] = nil end
		local dinero = Progreso.reembolso(def.costo)
		p.dinero = r2(p.dinero + dinero)
		self:pintarLocal()
		self.avisar(string.format("💸 Vendiste %s: +$%d", def.nombre, dinero))
		self:emitir()
		return true
	end
	function Tienda:venderDecor(id)
		local p = self.perfil
		local d = Progreso.DECOR_ID[id]
		local i = d and table.find(p.decor, id)
		if not i then return false, "No tienes ese adorno" end
		table.remove(p.decor, i)
		local dinero = Progreso.reembolso(d.costo)
		p.dinero = r2(p.dinero + dinero)
		self:pintarDecor()
		self.avisar(string.format("💸 Vendiste %s: +$%d", d.nombre, dinero))
		self:emitir()
		return true
	end

	-- ===================== Mover mesas de juego =====================
	-- Caja que ocupa una mesa (con sus bancos) en coordenadas del lote
	local function cajaMesa(x, z, girada)
		local hx, hz = 4.6, 1.9
		if girada then hx, hz = hz, hx end
		return x - hx, x + hx, z - hz, z + hz
	end
	local function choca(a, b, margen)
		return a[1] < b[2] + margen and b[1] < a[2] + margen and a[3] < b[4] + margen and b[3] < a[4] + margen
	end
	function Tienda:moverMesa(id, dx, dz, girar)
		local p = self.perfil
		local me = self.mesas and self.mesas[id]
		if not me then return false, "No tienes esa mesa" end
		if me.ocupada or self.torneo then return false, "Hay gente jugando en esa mesa: espera a que terminen" end
		dx, dz = tonumber(dx) or 0, tonumber(dz) or 0
		if math.abs(dx) > 2 or math.abs(dz) > 2 then return false, "Movimiento inválido" end
		p.posMesas = p.posMesas or {}
		local actual = p.posMesas[id] or { x = H.POS_MESAS[id].X, z = H.POS_MESAS[id].Z, r = 0 }
		local nueva = { x = actual.x + dx, z = actual.z + dz, r = girar and (1 - (actual.r or 0)) or (actual.r or 0) }
		local x0, x1, z0, z1 = cajaMesa(nueva.x, nueva.z, nueva.r == 1)
		-- dentro de la sala y sin tapar el pasillo de la derecha (por ahí entran todos)
		if x0 < -23 or x1 > PX - 4 or z1 > H.SALA_Z0 - 1.5 or z0 < SALA_Z1 + 1 then return false, "Hasta ahí llega la sala (el pasillo de la derecha se queda libre)" end
		-- sin encimarse con los estantes de la sala (ni con el espacio donde los clientes se paran a escoger)
		for sid, pos in pairs(H.POS_ESTANTES_SALA) do
			if p.muebles[sid] and choca({ x0, x1, z0, z1 }, { pos.X - 5.2, pos.X + 5.2, pos.Z - 1.8, pos.Z + 6 }, 0.5) then return false, "Ahí estorba a un estante" end
		end
		for otro, om in pairs(self.mesas) do
			if otro ~= id then
				local op = p.posMesas[otro] or { x = H.POS_MESAS[otro].X, z = H.POS_MESAS[otro].Z, r = 0 }
				local a0, a1, b0, b1 = cajaMesa(op.x, op.z, op.r == 1)
				if choca({ x0, x1, z0, z1 }, { a0, a1, b0, b1 }, 1) then return false, "Se encima con otra mesa" end
			end
		end
		p.posMesas[id] = nueva
		me.modelo:Destroy(); self.mesas[id] = nil
		self:pintarLocal()
		return true
	end

	-- ===================== Torneo en tu tienda =====================
	-- Llegan 8 jugadores y te pagan la inscripción; juegan cuartos, semifinal y final en tus mesas; tú le
	-- pagas el premio al campeón y te quedas con la diferencia. Uno por día de tienda.
	local RONDAS = { "Cuartos", "Semifinal", "Final" }
	function Tienda:puedeTorneo(def)
		local p = self.perfil
		local nMesas = 0
		for _ in pairs(self.mesas or {}) do nMesas += 1 end
		if (p.nivel or 1) < def.nivel then return false, "Se desbloquea en el nivel " .. def.nivel end
		if not p.ampliado then return false, "Necesitas la Sala de juego" end
		if nMesas < def.mesas then return false, string.format("Necesitas %d mesa%s de juego", def.mesas, def.mesas > 1 and "s" or "") end
		if def.cal then
			local cal = Progreso.calificacion(p)
			if cal and cal < def.cal then return false, string.format("Necesitas %.0f ★ de calificación", def.cal) end
		end
		if self.torneo then return false, "Ya hay un torneo en curso" end
		if (p.tienda.torneoDia or 0) == p.tienda.dia then return false, "Ya hiciste un torneo hoy: mañana puedes otro" end
		if not self.abierta or self.puertasCerradas then return false, "Abre tu tienda para organizar el torneo" end
		if self.restante < 100 then return false, "Ya casi se acaba el día: organízalo mañana temprano" end
		if p.dinero < def.premio then return false, string.format("Necesitas tener el premio ($%d) para garantizarlo", def.premio) end
		return true
	end
	function Tienda:vistaTorneo()
		local tr = self.torneo or self.ultimoTorneo
		if not tr then return nil end
		return { nombre = tr.def.nombre, insc = tr.def.insc, premio = tr.def.premio, jug = tr.nombres, rondas = tr.rondas, estado = tr.estado, msg = tr.msg, cobrado = tr.cobrado, ganancia = tr.ganancia, campeon = tr.campeon,
			carta = tr.def.carta and { nombre = Sobres.info(tr.def.carta.clave).nombre, nota = tr.def.carta.nota, valor = tr.def.carta.valor } or nil }
	end
	function Tienda:avisarTorneo()
		if Tienda.alTorneo then Tienda.alTorneo(self, self:vistaTorneo()) end
	end
	function Tienda:organizarTorneo(id, defPropio, nombresPropios)
		local def = defPropio or Progreso.TORNEO[id]
		if not def then return false, "Ese torneo no existe" end
		local ok, err = self:puedeTorneo(def)
		if not ok then return false, err end
		local p = self.perfil
		p.tienda.torneoDia = p.tienda.dia
		-- 8 nombres sin repetir (en el personalizado son los que se inscribieron)
		local bolsa = table.clone(Progreso.NOMBRES_TORNEO)
		local nombres = {}
		for k = 1, 8 do nombres[k] = (nombresPropios and nombresPropios[k]) or table.remove(bolsa, math.random(1, #bolsa)) end
		local tr = { def = def, nombres = nombres, rondas = { { 1, 2, 3, 4, 5, 6, 7, 8 } }, estado = "llegando", msg = "Llegan los jugadores…", cobrado = 0, npcs = {} }
		-- 7.15: el premio se aparta AL ORGANIZAR. Antes se pagaba hasta el final y si salías a la mitad del
		-- torneo te quedabas con las inscripciones sin pagar el premio.
		p.dinero = r2(p.dinero - def.premio)
		self.hoy.gastos = r2((self.hoy.gastos or 0) + def.premio)
		tr.premioApartado = true
		self.torneo = tr
		self.avisar(string.format("🏆 ¡Organizaste el %s! Llegan 8 jugadores a tu Sala de juego", def.nombre))
		self:avisarTorneo()
		task.spawn(function()
			local okT, e = pcall(function() self:correrTorneo(tr) end)
			if not okT then warn("[Torneo] " .. tostring(e)) end
			for _, n in pairs(tr.npcs) do if n.npc and n.npc.Parent then n.npc:Destroy() end end
			for _, me in pairs(self.mesas or {}) do me.ocupada = false; me.cartas:ClearAllChildren() end
			self.ultimoTorneo = tr
			self.torneo = nil
			self:avisarTorneo()
		end)
		return true
	end
	local function etiquetaNombre(npc, texto)
		local cabeza = npc:FindFirstChild("Head") or npc.PrimaryPart
		if not cabeza then return end
		local b = Instance.new("BillboardGui"); b.Name = "NombreTorneo"; b.Size = UDim2.new(0, 120, 0, 26); b.StudsOffset = Vector3.new(0, 2.4, 0); b.MaxDistance = 60; b.Parent = cabeza
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = MORADO; t.TextColor3 = Color3.fromRGB(255, 210, 61); t.TextScaled = true; t.Font = Enum.Font.FredokaOne; t.Text = texto; t.Parent = b
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = t
	end
	function Tienda:correrTorneo(tr)
		local p, o, def = self.perfil, self.o, tr.def
		-- 1) llegan los 8 jugadores y pagan su inscripción
		local espera = o + Vector3.new(-4, 3, -42) -- donde esperan su turno, al fondo de la sala
		for k = 1, 8 do
			local npc, hum = Personas.cliente(self.puerta + Vector3.new(math.random(-4, 4), 0, 5 + k * 0.6), math.random() < 0.2)
			if npc then
				npc.Parent = self.modelo
				etiquetaNombre(npc, "🎴 " .. tr.nombres[k])
				local n = { npc = npc, hum = hum, sitio = espera + Vector3.new(((k - 1) % 4) * 3 - 4.5, 0, math.floor((k - 1) / 4) * 3) }
				tr.npcs[k] = n
				task.spawn(function()
					self:caminar(hum, self.entrada, 10)
					self:caminar(hum, n.sitio, 22)
					p.dinero = r2(p.dinero + def.insc)
					self.hoy.ingresos = r2(self.hoy.ingresos + def.insc)
					tr.cobrado += def.insc
					self:sumar("income", def.insc)
					globo(npc:FindFirstChild("Head") or npc.PrimaryPart, "+$" .. def.insc .. " inscripción", 2.5)
					self:emitir(); self:avisarTorneo()
				end)
				task.wait(0.8)
			end
		end
		local t0 = os.clock()
		while tr.cobrado < def.insc * 8 and os.clock() - t0 < 40 do task.wait(0.5) end
		-- quien no llegó a tiempo, también pagó (ya venía en camino)
		if tr.cobrado < def.insc * 8 then
			local falta = def.insc * 8 - tr.cobrado
			p.dinero = r2(p.dinero + falta); self.hoy.ingresos = r2(self.hoy.ingresos + falta); tr.cobrado += falta
			self:sumar("income", falta)
		end
		-- 2) rondas: los partidos se juegan en tus mesas (si hay pocas mesas, por turnos)
		local mesas = {}
		for _, mid in ipairs({ "mesa1", "mesa2", "mesa3", "mesa4" }) do if self.mesas and self.mesas[mid] then table.insert(mesas, self.mesas[mid]) end end
		tr.estado = "jugando"
		for r = 1, 3 do
			local lista = tr.rondas[r]
			local siguiente = {}
			local partidos = {}
			for k = 1, #lista, 2 do table.insert(partidos, { lista[k], lista[k + 1], idx = (k + 1) / 2 }) end
			tr.msg = RONDAS[r]
			self:avisarTorneo()
			local cola = table.clone(partidos)
			local corriendo = 0
			while #cola > 0 or corriendo > 0 do
				local libre
				for _, me in ipairs(mesas) do if not me.ocupada then libre = me; break end end
				if libre and #cola > 0 then
					local pt = table.remove(cola, 1)
					libre.ocupada = true
					corriendo += 1
					task.spawn(function()
						local gana = self:partidoTorneo(tr, pt, libre)
						siguiente[pt.idx] = gana
						libre.ocupada = false
						corriendo -= 1
						self:avisarTorneo()
					end)
				end
				task.wait(0.3)
			end
			tr.rondas[r + 1] = siguiente
			self:avisarTorneo()
		end
		-- 3) campeón: se le paga el premio
		local campeon = tr.rondas[4][1]
		tr.campeon = tr.nombres[campeon]
		if not tr.premioApartado then
			p.dinero = r2(p.dinero - def.premio)
			self.hoy.gastos = r2((self.hoy.gastos or 0) + def.premio)
		end
		tr.ganancia = tr.cobrado - def.premio - (def.carta and def.carta.valor or 0)
		self.hoy.torneo = tr.ganancia
		tr.estado = "terminado"
		tr.msg = "🏆 Campeón: " .. tr.campeon
		local n = tr.npcs[campeon]
		if n and n.npc.Parent then
			local cabeza = n.npc:FindFirstChild("Head") or n.npc.PrimaryPart
			globo(cabeza, "🏆 ¡SOY EL CAMPEÓN! +$" .. def.premio, 4)
			local brillo = Instance.new("Sparkles"); brillo.SparkleColor = Color3.fromRGB(255, 210, 61); brillo.Parent = n.npc:FindFirstChild("HumanoidRootPart")
		end
		self:xp(def.xp)
		self:resena("bien"); self:resena("bien")
		Progreso.sumar(p, "torneosTienda", 1, self.avisar)
		local extraCarta = def.carta and string.format(" y la carta %s %d/10 ($%s)", Sobres.info(def.carta.clave).nombre, def.carta.nota, Coleccion.fmt(def.carta.valor)) or ""
		self.avisar(string.format("🏆 Terminó el %s · campeón: %s · cobraste $%s de inscripciones, pagaste $%s%s de premio: ganancia $%s · +%d XP", def.nombre, tr.campeon, Coleccion.fmt(tr.cobrado), Coleccion.fmt(def.premio), extraCarta, Coleccion.fmt(tr.ganancia), def.xp))
		self:emitir(); self:avisarTorneo()
		task.wait(5)
		-- se van todos
		for _, x in pairs(tr.npcs) do
			if x.npc.Parent then task.spawn(function() self:caminar(x.hum, self.puerta + Vector3.new(math.random(-3, 3), 0, 8), 25); if x.npc.Parent then x.npc:Destroy() end end) end
		end
		task.wait(6)
	end
	local FRASES_TORNEO = { "¡Ataque con ventaja! 🔥", "No puede ser… 😱", "¡Esa carta es mía!", "Mmm… déjame pensar", "¡Vamos, vamos!", "¡Qué jugadón! ✨" }
	function Tienda:partidoTorneo(tr, pt, me)
		local a, b = tr.npcs[pt[1]], tr.npcs[pt[2]]
		local sentados = 0
		for k, n in ipairs({ a, b }) do
			if n and n.npc.Parent then
				task.spawn(function()
					local asiento = me.asientos[k]
					self:caminar(n.hum, asiento.Position + (me.c - asiento.Position).Unit * -1.6 + Vector3.new(0, 1, 0), 20)
					if n.hum.Parent then asiento:Sit(n.hum) end
					sentados += 1
				end)
			else
				sentados += 1
			end
		end
		local t0 = os.clock()
		while sentados < 2 and os.clock() - t0 < 25 do task.wait(0.3) end
		for k, dx in ipairs({ -1.2, 1.2 }) do
			local off = me.girada and Vector3.new(0, 0, dx) or Vector3.new(dx, 0, 0)
			local c = parte({ Name = "CartaJuego", Size = Vector3.new(1, 0.04, 1.4), Position = me.c + off + Vector3.new(0, 3.47, 0), CanCollide = false, Transparency = 1 }, me.cartas)
			pcall(function() cartaEnPieza(c, tostring(math.random(1, 206)), Enum.NormalId.Top) end)
		end
		local dur = 9 + math.random() * 5
		local tj = os.clock()
		while os.clock() - tj < dur do
			task.wait(2.5 + math.random() * 2)
			local n = math.random() < 0.5 and a or b
			if n and n.npc.Parent then globo(n.npc:FindFirstChild("Head") or n.npc.PrimaryPart, FRASES_TORNEO[math.random(1, #FRASES_TORNEO)], 2) end
		end
		me.cartas:ClearAllChildren()
		local ganaA = math.random() < 0.5
		local g, pdr = ganaA and a or b, ganaA and b or a
		local idG = ganaA and pt[1] or pt[2]
		for _, n in ipairs({ a, b }) do
			if n and n.hum.Parent then
				for _, s in ipairs(me.asientos) do local w = s:FindFirstChild("SeatWeld"); if w and w.Part1 and w.Part1:IsDescendantOf(n.npc) then w:Destroy() end end
				n.hum.Sit = false; n.hum.Jump = true
			end
		end
		if g and g.npc.Parent then globo(g.npc:FindFirstChild("Head") or g.npc.PrimaryPart, "¡Gané! 🎉", 2.5) end
		if pdr and pdr.npc.Parent then
			globo(pdr.npc:FindFirstChild("Head") or pdr.npc.PrimaryPart, "Buen torneo 🤝", 2.5)
			task.spawn(function() task.wait(0.6); self:caminar(pdr.hum, self.puerta + Vector3.new(math.random(-3, 3), 0, 8), 25); if pdr.npc.Parent then pdr.npc:Destroy() end end)
		end
		if g and g.npc.Parent then task.spawn(function() task.wait(0.6); self:caminar(g.hum, g.sitio, 15) end) end
		task.wait(1.2)
		return idG
	end

	-- ===================== Torneo personalizado =====================
	-- Abres inscripciones con tu inscripción y tu premio; mientras la tienda está abierta se van inscribiendo
	-- jugadores (más rápido si el premio es bueno para ellos). Con 8 inscritos empieza solo. La inscripción
	-- se guarda en tu partida (también la carta del premio, que sale de tu vitrina mientras tanto).
	local TP = Progreso.TORNEO_PERSONAL
	local function valorCarta(c) return c and (c.valor or 0) or 0 end
	function Tienda:atractivoTorneo(insc, premio, carta)
		return (premio + valorCarta(carta)) / math.max(1, insc * 8)
	end
	function Tienda:puedePersonalizado()
		local p = self.perfil
		local nMesas = 0
		for _ in pairs(self.mesas or {}) do nMesas += 1 end
		if (p.nivel or 1) < TP.nivel then return false, "Se desbloquea en el nivel " .. TP.nivel end
		if not p.ampliado then return false, "Necesitas la Sala de juego" end
		if nMesas < TP.mesas then return false, "Necesitas una mesa de juego" end
		return true
	end
	function Tienda:abrirInscripciones(a)
		local p = self.perfil
		if type(a) ~= "table" then return false, "Datos inválidos" end
		local ok, err = self:puedePersonalizado(); if not ok then return false, err end
		if p.tienda.inscripcion then return false, "Ya tienes un torneo con inscripciones abiertas" end
		if self.torneo then return false, "Espera a que termine el torneo en curso" end
		local insc, premio = tonumber(a.insc), tonumber(a.premio)
		if not (insc and table.find(TP.inscripciones, insc)) then return false, "Inscripción inválida" end
		if not (premio and table.find(TP.premios, premio)) then return false, "Premio inválido" end
		local carta
		if a.carta ~= nil then
			for i, g in ipairs(p.vitrina or {}) do if g.id == tonumber(a.carta) then carta = table.remove(p.vitrina, i); break end end
			if not carta then -- 7.16: también de la vitrina de colección personal
				for i, g in ipairs(p.coleccionPersonal or {}) do if g.id == tonumber(a.carta) then carta = table.remove(p.coleccionPersonal, i); if self.pintarColeccion then self:pintarColeccion() end break end end
			end
			if not carta then return false, "Esa carta ya no está en tu vitrina" end
		end
		if premio == 0 and not carta then if carta then table.insert(p.vitrina, carta) end return false, "Pon un premio: dinero, una carta o los dos" end
		if p.dinero < premio then if carta then table.insert(p.vitrina, carta) end return false, string.format("Necesitas tener los $%d del premio", premio) end
		p.tienda.inscripcion = { insc = insc, premio = premio, carta = carta, nombres = {}, acum = 0 }
		if carta then self:pintarExhibicion() end
		self.avisar(string.format("📋 ¡Inscripciones abiertas! Inscripción $%d · premio $%d%s. Se van inscribiendo mientras tu tienda está abierta", insc, premio, carta and " + carta" or ""))
		self:avisarTorneo()
		return true
	end
	function Tienda:cancelarInscripciones(motivo)
		local p = self.perfil
		local ins = p.tienda.inscripcion
		if not ins then return false, "No hay inscripciones abiertas" end
		if ins.carta then table.insert(p.vitrina, ins.carta); self:pintarExhibicion() end
		p.tienda.inscripcion = nil
		self.avisar(motivo or "📋 Cancelaste el torneo: la carta del premio regresó a tu vitrina y nadie pagó nada")
		self:avisarTorneo()
		return true
	end
	-- se llama cada segundo de tienda abierta
	function Tienda:tickInscripciones()
		local p = self.perfil
		local ins = p.tienda.inscripcion
		if not ins or self.torneo or self.puertasCerradas then return end
		if #ins.nombres < 8 then
			local at = self:atractivoTorneo(ins.insc, ins.premio, ins.carta)
			ins.acum = (ins.acum or 0) + Progreso.ritmoInscripcion(at, Progreso.calificacion(p))
			if ins.acum >= 1 then
				ins.acum -= 1
				local usados = {}
				for _, n in ipairs(ins.nombres) do usados[n] = true end
				local libres = {}
				for _, n in ipairs(Progreso.NOMBRES_TORNEO) do if not usados[n] then table.insert(libres, n) end end
				local nombre = libres[math.random(1, #libres)]
				table.insert(ins.nombres, nombre)
				self.avisar(string.format("📋 %s se inscribió a tu torneo (%d / 8)", nombre, #ins.nombres))
				self:avisarTorneo()
			end
		end
		if #ins.nombres >= 8 then
			local def = { id = "personal", nombre = "Tu torneo", insc = ins.insc, premio = ins.premio, nivel = TP.nivel, mesas = TP.mesas, carta = ins.carta,
				xp = 20 + math.floor(math.min(ins.insc * 8, 400) / 10) }
			-- se usa la regla de siempre (uno por día, con tiempo suficiente y el premio en la bolsa)
			local ok = self:puedeTorneo(def)
			if ok then
				p.tienda.inscripcion = nil
				local okT, err = self:organizarTorneo(nil, def, ins.nombres)
				if not okT then p.tienda.inscripcion = ins; warn("[Torneo personal] " .. tostring(err)) end
			elseif not self.avisoLleno or self.avisoLleno ~= p.tienda.dia then
				self.avisoLleno = p.tienda.dia
				local _, motivo = self:puedeTorneo(def)
				self.avisar("📋 ¡Tu torneo ya está lleno! Empieza en cuanto se pueda: " .. tostring(motivo))
			end
		end
	end
	function Tienda:vistaPersonalizado()
		local p = self.perfil
		local ok, motivo = self:puedePersonalizado()
		local v = { ok = ok, motivo = motivo, inscripciones = TP.inscripciones, premios = TP.premios, cal = Progreso.calificacion(p) or 3, vitrina = {}, dinero = p.dinero }
		for _, g in ipairs(p.vitrina or {}) do table.insert(v.vitrina, { id = g.id, nombre = Sobres.info(g.clave).nombre, nota = g.nota, valor = g.valor }) end
		for _, g in ipairs(p.coleccionPersonal or {}) do table.insert(v.vitrina, { id = g.id, nombre = "⭐ " .. Sobres.info(g.clave).nombre, nota = g.nota, valor = g.valor }) end
		local ins = p.tienda.inscripcion
		if ins then
			local at = self:atractivoTorneo(ins.insc, ins.premio, ins.carta)
			v.abierta = { insc = ins.insc, premio = ins.premio, nombres = ins.nombres, texto = Progreso.textoAtractivo(at),
				carta = ins.carta and { nombre = Sobres.info(ins.carta.clave).nombre, nota = ins.carta.nota, valor = ins.carta.valor } or nil,
				ganancia = ins.insc * 8 - ins.premio - valorCarta(ins.carta) }
		end
		return v
	end

	-- Lo que necesita 🛠️ Construir y 🏆 Torneo (para la acción «ver»)
	function Tienda:vistaConstruir()
		local p = self.perfil
		local v = { colores = {}, superficies = Progreso.SUPERFICIES, costoPintar = Progreso.COSTO_PINTAR, actuales = p.colores or {} }
		for i, c in ipairs(Progreso.COLORES) do v.colores[i] = { nombre = c[1], r = c[2], g = c[3], b = c[4] } end
		local A2 = Progreso.AMPLIACION2
		v.ampliacion2 = { id = A2.id, nombre = A2.nombre, desc = A2.desc, costo = A2.costo, nivel = A2.nivel, tiene = p.ampliado2 == true, bloqueo = (not p.ampliado) and "Necesita la Sala de juego" or nil }
		v.torneos = {}
		for _, d in ipairs(Progreso.TORNEOS) do
			local ok, motivo = self:puedeTorneo(d)
			table.insert(v.torneos, { id = d.id, nombre = d.nombre, desc = d.desc, insc = d.insc, premio = d.premio, nivel = d.nivel, mesas = d.mesas, ganancia = d.insc * 8 - d.premio, xp = d.xp, ok = ok, motivo = motivo })
		end
		v.torneo = self:vistaTorneo()
		v.torneoActivo = self.torneo ~= nil
		v.personal = self:vistaPersonalizado()
		return v
	end
end
