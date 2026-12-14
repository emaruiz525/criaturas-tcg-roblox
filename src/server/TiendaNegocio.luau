--!nocheck
-- Entrega 7.12: mercancía para la caja (botanas, refrescos, micas, fundas, carpetas y cajas ciegas),
-- habilidades por colección y clientes regulares. Se agrega a Tienda al final de Tienda.luau.
local Progreso = require(script.Parent:WaitForChild("Progreso"))
local Coleccion = require(script.Parent:WaitForChild("Coleccion"))
local Sobres = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Sobres"))

return function(Tienda)
	local H = Tienda._h
	local parte, cartel, globo, r2, defSobre = H.parte, H.cartel, H.globo, H.r2, H.defSobre
	local MORADO = Color3.fromRGB(46, 30, 96)

	-- ===================== Mercancía para la caja =====================
	-- Exhibidor sobre el mostrador, junto a la caja: se ve qué tienes y cuántas piezas quedan
	-- Cada producto con su forma y color, y arriba un letrero flotante con su ícono y cuántas quedan
	-- (rojo cuando quedan 3 o menos). Así se ve de lejos qué se está acabando.
	local FORMA = {
		botanas = { c = Color3.fromRGB(255, 200, 40), t = Vector3.new(0.8, 1.1, 0.5) },   -- bolsa amarilla
		refrescos = { c = Color3.fromRGB(220, 50, 60), t = Vector3.new(0.55, 1.1, 0.55), cil = true }, -- lata roja
		micas = { c = Color3.fromRGB(170, 220, 255), t = Vector3.new(0.9, 0.25, 0.7) },    -- paquetito transparente
		fundas = { c = Color3.fromRGB(150, 90, 220), t = Vector3.new(0.9, 0.6, 0.6) },     -- caja morada
		carpetas = { c = Color3.fromRGB(60, 170, 110), t = Vector3.new(0.3, 1.1, 0.9) },   -- carpeta verde parada
		ciegas = { c = Color3.fromRGB(255, 120, 160), t = Vector3.new(0.75, 0.75, 0.75) }, -- caja de regalo
	}
	function Tienda:pintarMercancia()
		local p = self.perfil
		p.mercancia = p.mercancia or {}
		local viejo = self.modelo:FindFirstChild("Exhibidor")
		if viejo then viejo:Destroy() end
		local hay = false
		for _, m in ipairs(Progreso.MERCANCIA) do if (p.mercancia[m.id] or 0) > 0 then hay = true end end
		if not hay then return end
		local f = Instance.new("Model"); f.Name = "Exhibidor"; f.Parent = self.modelo
		local base = self.o + Vector3.new(14, 4.9, 1.8) -- sobre el mostrador, del lado de adentro de la fila
		parte({ Name = "RepisaExhibidor", Size = Vector3.new(2.4, 0.2, 3.4), Position = base, Color = MORADO }, f)
		local k = 0
		for _, m in ipairs(Progreso.MERCANCIA) do
			local n = p.mercancia[m.id] or 0
			if n > 0 then
				local col, fil = k % 2, math.floor(k / 2)
				local fz = FORMA[m.id] or { c = Color3.new(1, 1, 1), t = Vector3.new(0.8, 0.8, 0.8) }
				local pos = base + Vector3.new(-0.55 + col * 1.1, 0.1 + fz.t.Y / 2, -1.1 + fil * 1.1)
				local pz = parte({ Name = "Merc_" .. m.id, Size = fz.t, Position = pos, Color = fz.c, CanCollide = false, Material = Enum.Material.SmoothPlastic }, f)
				if fz.cil then pz.Shape = Enum.PartType.Cylinder; pz.Size = Vector3.new(fz.t.Y, fz.t.X, fz.t.Z); pz.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)) end
				if m.id == "ciegas" then parte({ Name = "Mono", Size = Vector3.new(0.8, 0.12, 0.2), Position = pos + Vector3.new(0, 0.38, 0), Color = Color3.fromRGB(255, 210, 61), CanCollide = false }, f) end
				local b = Instance.new("BillboardGui"); b.Name = "Cantidad"; b.Size = UDim2.new(0, 64, 0, 30); b.StudsOffset = Vector3.new(0, fz.t.Y / 2 + 0.7, 0); b.MaxDistance = 45; b.LightInfluence = 0; b.Parent = pz
				local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.TextScaled = true; t.Font = Enum.Font.FredokaOne
				t.BackgroundColor3 = n <= 3 and Color3.fromRGB(230, 72, 77) or Color3.new(1, 1, 1); t.TextColor3 = n <= 3 and Color3.new(1, 1, 1) or Color3.fromRGB(27, 21, 56)
				t.Text = m.emoji .. " " .. n; t.Parent = b
				local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 8); cc.Parent = t
				k += 1
			end
		end
	end
	-- avisa una sola vez cuando un producto baja a 3 o menos (se rearma al volver a pedir)
	function Tienda:revisarAcabandose()
		local p = self.perfil
		self.avisoMerc = self.avisoMerc or {}
		for _, m in ipairs(Progreso.MERCANCIA) do
			local n = p.mercancia[m.id] or 0
			if n <= 3 and not self.avisoMerc[m.id] and (p.mercanciaPedida or {})[m.id] then
				self.avisoMerc[m.id] = true
				self.avisar(n == 0 and string.format("%s Se acabaron las %s: pide más en 🏪 Tienda → Pedido (abajo)", m.emoji, string.lower(m.nombre))
					or string.format("%s Se están acabando las %s: quedan %d. Pide más en 🏪 Tienda → Pedido", m.emoji, string.lower(m.nombre), n))
			elseif n > 3 then
				self.avisoMerc[m.id] = nil
			end
		end
	end
	function Tienda:pedirMercancia(id)
		local p = self.perfil
		local m = Progreso.MERC[id]
		if not m then return false, "No existe" end
		if (p.nivel or 1) < m.nivel then return false, "Se desbloquea en el nivel " .. m.nivel end
		p.mercancia = p.mercancia or {}
		local tiene = p.mercancia[id] or 0
		if tiene + m.lote > Progreso.MAX_MERCANCIA then return false, string.format("Ya tienes %d: caben máximo %d en el exhibidor", tiene, Progreso.MAX_MERCANCIA) end
		local costo = r2(m.costo * m.lote)
		if p.dinero < costo then return false, "No te alcanza: cuesta $" .. costo end
		p.dinero = r2(p.dinero - costo); self.hoy.gastos = r2((self.hoy.gastos or 0) + costo)
		p.mercancia[id] = tiene + m.lote
		p.mercanciaPedida = p.mercanciaPedida or {}; p.mercanciaPedida[id] = true
		self:pintarMercancia()
		self:revisarAcabandose()
		self.avisar(string.format("%s ¡Llegaron %d %s al exhibidor de la caja!", m.emoji, m.lote, string.lower(m.nombre)))
		self:emitir()
		return true
	end
	-- Lo que se le antoja al cliente al llegar a la caja (máximo 2 cosas, solo de lo que tengas)
	function Tienda:antojos(c, nino)
		local p = self.perfil
		p.mercancia = p.mercancia or {}
		c.extras = {}
		local compraCarta = c.compra ~= nil
		local compraSobres = #c.lineas > 0
		for _, m in ipairs(Progreso.MERCANCIA) do
			if #c.extras >= 2 then break end
			if (p.mercancia[m.id] or 0) > 0 then
				local prob = m.prob
				if compraCarta and m.probCarta then prob = m.probCarta end
				if compraSobres and m.probSobres then prob = m.probSobres end
				if nino and m.probNino then prob = m.probNino end
				if math.random() < prob then
					p.mercancia[m.id] -= 1
					table.insert(c.extras, { nombre = m.emoji .. " " .. m.nombre, precio = m.precio, merc = m.id })
				end
			end
		end
		if #c.extras > 0 then
			self:pintarMercancia(); self:revisarAcabandose()
			do
				self:explicar("mercancia", "🍿", "¡Tu primera venta de mercancía!", "Este cliente agregó algo del exhibidor del mostrador a su compra. Los letreros de arriba de cada producto dicen cuántos quedan (se ponen rojos con 3 o menos). Pide más en 🏪 Tienda → Pedido, hasta abajo.")
			end
		end
	end
	function Tienda:devolverExtras(c)
		if not c.extras or #c.extras == 0 then return end
		local p = self.perfil
		for _, x in ipairs(c.extras) do p.mercancia[x.merc] = (p.mercancia[x.merc] or 0) + 1 end
		c.extras = {}
		self:pintarMercancia()
	end
	function Tienda:pagoExtras(c, cabeza)
		if not c.extras or #c.extras == 0 then return end
		self.hoy.mercancia = (self.hoy.mercancia or 0) + #c.extras
		self.hoy.ingMercancia = r2((self.hoy.ingMercancia or 0) + (function() local s = 0; for _, x in ipairs(c.extras) do s += x.precio end; return s end)())
		for _, x in ipairs(c.extras) do
			if x.merc == "ciegas" and cabeza then
				task.delay(2.6, function() globo(cabeza, "🎁 ¡Me salió " .. Progreso.FIGURAS[math.random(1, #Progreso.FIGURAS)] .. "!", 3) end)
			end
		end
	end

	-- ===================== Habilidades =====================
	local function nombreGrupo(g)
		for _, x in ipairs(Progreso.GRUPOS) do if x.id == g then return defSobre(x.tipos[1]).nombre end end
		return g
	end
	Tienda.nombreGrupo = nombreGrupo
	function Tienda:sobresPorCaja(tipo) return H.CAJA_SOBRES + Progreso.nivelMejora(self.perfil, tipo, "extra") end
	function Tienda:factorMayoreo(tipo) return 1 - 0.08 * Progreso.nivelMejora(self.perfil, tipo, "mayoreo") end

	-- ===================== Clientes regulares =====================
	function Tienda:elegirRegular()
		local p = self.perfil
		self.regularesDentro = self.regularesDentro or {}
		if math.random() > 0.25 then return nil end
		p.regulares = p.regulares or {}
		local opciones = {}
		for _, r in ipairs(Progreso.REGULARES) do
			local g = r.fav
			local disponible = false
			for _, x in ipairs(Progreso.GRUPOS) do
				if x.id == g then for _, t in ipairs(x.tipos) do if H.disponible(p, t) then disponible = true end end end
			end
			if disponible and not self.regularesDentro[r.nombre] then
				local leal = (p.regulares[r.nombre] and p.regulares[r.nombre].lealtad) or 0
				for _ = 1, 1 + leal do table.insert(opciones, r) end -- los más leales vienen más seguido
			end
		end
		if #opciones == 0 then return nil end
		local r = opciones[math.random(1, #opciones)]
		self.regularesDentro[r.nombre] = true
		return r
	end
	function Tienda:etiquetaRegular(npc, r)
		local cabeza = npc:FindFirstChild("Head") or npc.PrimaryPart
		if not cabeza then return end
		local b = Instance.new("BillboardGui"); b.Name = "Regular"; b.Size = UDim2.new(0, 130, 0, 26); b.StudsOffset = Vector3.new(0, 2.4, 0); b.MaxDistance = 50; b.Parent = cabeza
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = Color3.fromRGB(255, 210, 61); t.TextColor3 = Color3.fromRGB(27, 21, 56); t.TextScaled = true; t.Font = Enum.Font.FredokaOne; t.Text = "⭐ " .. r.nombre; t.Parent = b
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = t
		local p = self.perfil
		p.regulares = p.regulares or {}
		if not p.regulares[r.nombre] then
			self.avisar(string.format("⭐ Llegó %s %s, cliente regular (fan de %s). Si la tratas bien, vuelve seguido", r.emoji, r.nombre, nombreGrupo(r.fav)))
		end
		self:explicar("regulares", "⭐", "¡Llegó un cliente regular!", string.format("Los que traen ⭐ arriba de la cabeza son clientes REGULARES, como %s. Cada vez que vuelven y les vendes, sube su lealtad: compran un sobre extra, aguantan precios un poco más altos y buscan primero su colección favorita (%s). Míralos en 📈 Progreso → Habilidades.", r.nombre, nombreGrupo(r.fav)))
	end
	-- ===== Renata: repone la mesa de sueltas con tus repetidas, según tus reglas =====
	function Tienda:reglasSueltas()
		local p = self.perfil
		local r = p.reglasSueltas or {}
		local d = Progreso.REGLAS_SUELTAS
		return { min = r.min or d.min, max = r.max or d.max, copias = r.copias or d.copias, mult = r.mult or d.mult }
	end
	function Tienda:cambiarReglasSueltas(a)
		if type(a) ~= "table" then return false, "Reglas inválidas" end
		local L = Progreso.LIMITES_SUELTAS
		local min, max, copias, mult = tonumber(a.min), tonumber(a.max), tonumber(a.copias), tonumber(a.mult)
		if not (min and table.find(L.valores, min)) or not (max and table.find(L.valores, max)) then return false, "Valor inválido" end
		if min > max then return false, "El valor mínimo no puede ser mayor que el máximo" end
		if not (copias and table.find(L.copias, copias)) then return false, "Copias inválidas" end
		if not (mult and table.find(L.mult, mult)) then return false, "Precio inválido" end
		self.perfil.reglasSueltas = { min = min, max = max, copias = copias, mult = mult }
		self.avisar(string.format("👩 Renata: pondré cartas de $%s a $%s y siempre te dejo %d %s", Coleccion.fmt(min), Coleccion.fmt(max), copias, copias == 1 and "copia" or "copias"))
		return true
	end
	-- La siguiente carta que Renata pondría (la de más copias sobrantes; si empatan, la más barata)
	function Tienda:siguienteSuelta()
		local p = self.perfil
		local r = self:reglasSueltas()
		local mejor, sobra = nil, 0
		for k, n in pairs(p.coleccion or {}) do
			if n > r.copias then
				local ok, info = pcall(Sobres.info, k)
				if ok and info.rareza ~= "trofeo" then
					local v = Coleccion.valorSuelta(k)
					if v >= r.min and v <= r.max then
						local s = n - r.copias
						if s > sobra or (s == sobra and mejor and v < Coleccion.valorSuelta(mejor)) then mejor, sobra = k, s end
					end
				end
			end
		end
		return mejor
	end
	function Tienda:reponerSuelta()
		local p = self.perfil
		if #p.mesa >= Coleccion.maxMesa(p) then return false end
		local k = self:siguienteSuelta()
		if not k then return false end
		local ok = Coleccion.ponerEnMesa(p, k, self:reglasSueltas().mult)
		if ok then self:pintarExhibicion(); self:emitir() end
		return ok
	end
	function Tienda:cicloSueltas(e)
		local avisado = false
		while self.modelo.Parent and self.emp and self.emp[e.def.id] == e and e.npc and e.npc.Parent do
			task.wait(3)
			local p = self.perfil
			if #p.mesa < Coleccion.maxMesa(p) then
				if self:siguienteSuelta() then
					avisado = false
					local destino = self.puntoMesa and self:puntoMesa() or (self.o + Vector3.new(10, 3, -30))
					self:caminar(e.hum, destino, 10)
					if not (e.npc and e.npc.Parent) then break end
					task.wait(1)
					if self:reponerSuelta() then globo(e.npc:FindFirstChild("Head") or e.npc.PrimaryPart, "¡Carta nueva en la mesa! 🃏", 2) end
				elseif not avisado then
					avisado = true
					self.avisar("👩 Renata: ya no tienes repetidas que cumplan tus reglas. Cámbialas en 👥 Personal o abre más sobres")
				end
			end
		end
	end

	-- Ventanita que explica algo nuevo, una sola vez por jugador
	function Tienda:explicar(id, emoji, titulo, texto)
		local p = self.perfil
		p.vistos = p.vistos or {}
		if p.vistos[id] then return end
		p.vistos[id] = true
		if self.alExplicar then self.alExplicar(emoji, titulo, texto) end
	end
	-- un estante con sobres de su colección favorita (si no hay, uno cualquiera)
	function Tienda:estanteFavorito(r)
		local est = self.perfil.tienda.estantes
		local favs = {}
		for i, e in ipairs(est) do if e.tipo and e.n > 0 and Progreso.grupoDe(e.tipo) == r.fav then table.insert(favs, i) end end
		if #favs > 0 then return favs[math.random(1, #favs)] end
		return self:elegirEstante()
	end
	function Tienda:visitaRegular(r, contento)
		local p = self.perfil
		p.regulares = p.regulares or {}
		local d = p.regulares[r.nombre] or { visitas = 0, lealtad = 0 }
		d.visitas += 1
		d.lealtad = math.clamp(d.lealtad + (contento and 1 or -1), 0, 5)
		p.regulares[r.nombre] = d
		if self.regularesDentro then self.regularesDentro[r.nombre] = nil end
	end

	-- Lo que necesita la ventana de Habilidades y la de Pedido (acción «ver»)
	function Tienda:vistaNegocio()
		local p = self.perfil
		p.mercancia = p.mercancia or {}
		local v = { mercancia = {}, grupos = {}, mejoras = {}, regulares = {}, xpPunto = Progreso.XP_PUNTO, costoMejora = Progreso.COSTO_MEJORA, max = Progreso.MAX_MERCANCIA }
		for _, m in ipairs(Progreso.MERCANCIA) do
			table.insert(v.mercancia, { id = m.id, nombre = m.nombre, emoji = m.emoji, costo = m.costo, precio = m.precio, lote = m.lote, nivel = m.nivel, desc = m.desc, tiene = p.mercancia[m.id] or 0 })
		end
		local h = Progreso.hab(p)
		for _, g in ipairs(Progreso.GRUPOS) do
			local xp = h.xp[g.id] or 0
			local niv = {}
			for _, mj in ipairs(Progreso.MEJORAS) do niv[mj.id] = (h.niv[g.id] and h.niv[g.id][mj.id]) or 0 end
			table.insert(v.grupos, { id = g.id, nombre = nombreGrupo(g.id), puntos = Progreso.puntos(p, g.id), xp = xp % Progreso.XP_PUNTO, niv = niv, tipo = g.tipos[1] })
		end
		for _, mj in ipairs(Progreso.MEJORAS) do table.insert(v.mejoras, { id = mj.id, nombre = mj.nombre, txt = mj.txt, por = mj.por }) end
		p.regulares = p.regulares or {}
		for _, r in ipairs(Progreso.REGULARES) do
			local d = p.regulares[r.nombre]
			if d then table.insert(v.regulares, { nombre = r.nombre, emoji = r.emoji, fav = nombreGrupo(r.fav), visitas = d.visitas, lealtad = d.lealtad }) end
		end
		return v
	end
end
