--!nocheck
-- Entrega 7.12: mercancía para la caja (botanas, refrescos, micas, fundas, carpetas y cajas ciegas),
-- habilidades por colección y clientes regulares. Se agrega a Tienda al final de Tienda.luau.
local Progreso = require(script.Parent:WaitForChild("Progreso"))

return function(Tienda)
	local H = Tienda._h
	local parte, cartel, globo, r2, defSobre = H.parte, H.cartel, H.globo, H.r2, H.defSobre
	local MORADO = Color3.fromRGB(46, 30, 96)

	-- ===================== Mercancía para la caja =====================
	-- Exhibidor sobre el mostrador, junto a la caja: se ve qué tienes y cuántas piezas quedan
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
				local pos = base + Vector3.new(-0.55 + col * 1.1, 0.55, -1.1 + fil * 1.1)
				local caja = parte({ Name = "Merc_" .. m.id, Size = Vector3.new(1, 0.9, 1), Position = pos, Color = Color3.fromRGB(255, 244, 214), CanCollide = false }, f)
				cartel(caja, m.emoji .. "\n" .. n, Enum.NormalId.Left).TextColor3 = Color3.fromRGB(27, 21, 56) -- mira hacia la fila (-X)
				k += 1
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
		self:pintarMercancia()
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
		if #c.extras > 0 then self:pintarMercancia() end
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
