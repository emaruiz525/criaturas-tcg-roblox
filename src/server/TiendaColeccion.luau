--!nocheck
-- 7.16 · Cartas carísimas (idea de Emmanuel, 15 dic):
--   · Las cartas que valen más de lo que trae cualquier cliente normal (~$500) NO se venden en la vitrina:
--     la forma normal de sacarles ganancia es ponerlas de premio en un torneo personalizado.
--     La primera vez que tienes una, una ventanita lo explica.
--   · Vitrina de colección personal: un mueble para presumir hasta 6 gradeadas que NO están a la venta.
--   · Clientes VIP rarísimos: no van a la caja; se paran frente a tu colección con un 💎 y te ofrecen comprar
--     una carta (más de lo que vale). Tú decides: «Vender» o «No, gracias». Si no contestas, se van.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sobres = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Sobres"))
local Progreso = require(script.Parent:WaitForChild("Progreso"))
local Coleccion = require(script.Parent:WaitForChild("Coleccion"))
local Personas = require(script.Parent:WaitForChild("Personas"))

local MAX_COLECCION = 6
local PROB_VIP = 0.012 -- por cliente que llega, si tienes cartas en tu colección (≈1 VIP cada 2–3 días de tienda)
local ESPERA_VIP = 60 -- segundos que espera tu respuesta

return function(Tienda)
	local H = Tienda._h
	local parte, cartel, globo, r2 = H.parte, H.cartel, H.globo, H.r2
	local cartaEnPieza = H.cartaEnPieza
	local MORADO = Color3.fromRGB(124, 77, 255)
	local ORO = Color3.fromRGB(255, 196, 40)
	Tienda.MAX_COLECCION = MAX_COLECCION

	local function prompt(padre, accion, objeto, espera)
		local pr = Instance.new("ProximityPrompt"); pr.Style = Enum.ProximityPromptStyle.Custom; pr.ActionText = accion; pr.ObjectText = objeto
		pr.HoldDuration = espera or 0; pr.MaxActivationDistance = 10; pr.RequiresLineOfSight = false
		pr.Parent = padre
		return pr
	end

	-- ===================== Aviso: esta carta solo se mueve en torneo =====================
	function Tienda:revisarCartasCaras()
		local p = self.perfil
		local tope = Coleccion.presupuestoMax(p)
		p.cartasCarasVistas = p.cartasCarasVistas or {}
		for _, lista in ipairs({ p.gradeListas or {}, p.vitrina or {} }) do
			for _, g in ipairs(lista) do
				if type(g) == "table" and (g.valor or 0) > tope and not p.cartasCarasVistas[tostring(g.id)] then
					p.cartasCarasVistas[tostring(g.id)] = true
					local nombre = Sobres.info(g.clave).nombre
					self.avisar(string.format("💎 %s %d/10 vale $%s: ningún cliente normal la puede pagar. Ponla de premio en un 🏆 torneo personalizado o presúmela en tu vitrina de colección", nombre, g.nota, Coleccion.fmt(g.valor)))
					if self.explicar then
						self:explicar("cartaTorneo", "💎", "¡Tienes una carta carísima!",
							string.format("%s vale $%s, más de lo que trae cualquier cliente (máximo unos $%s). En la vitrina nunca se va a vender. Lo que hacen los dueños de tiendas: la ponen de PREMIO en un 🏆 torneo personalizado (cobras inscripciones y ganas) o la presumen en la vitrina de colección personal (🛠️ Construir), donde muy de vez en cuando llega un cliente VIP 💎 con muchísimo dinero.",
								nombre, Coleccion.fmt(g.valor), Coleccion.fmt(math.floor(tope))))
					end
				end
			end
		end
	end

	-- ===================== Mueble: vitrina de colección personal =====================
	-- En la pared izquierda, cerca de la entrada (entre el póster y la máquina de arcade)
	local POS = Vector3.new(-21.5, 0, 10.5)
	function Tienda:pintarColeccion()
		local p = self.perfil
		local viejo = self.modelo:FindFirstChild("ColeccionPersonal")
		if viejo then viejo:Destroy() end
		self.coleccionMueble = nil
		if not (p.muebles and p.muebles.coleccion) then return end
		p.coleccionPersonal = p.coleccionPersonal or {}
		local o = self.o
		local m = Instance.new("Model"); m.Name = "ColeccionPersonal"; m.Parent = self.modelo
		local c = o + POS
		parte({ Name = "Base", Size = Vector3.new(2.6, 3, 7), Position = c + Vector3.new(0, 2.5, 0), Color = Color3.fromRGB(40, 28, 80) }, m)
		parte({ Name = "Vidrio", Size = Vector3.new(2.6, 4.6, 7), Position = c + Vector3.new(0, 6.3, 0), Color = Color3.fromRGB(255, 240, 200), Transparency = 0.82, Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false }, m)
		parte({ Name = "Marco", Size = Vector3.new(2.8, 0.3, 7.2), Position = c + Vector3.new(0, 8.75, 0), Color = ORO, Material = Enum.Material.Metal }, m)
		local luz = parte({ Name = "Luz", Size = Vector3.new(2.2, 0.15, 6.6), Position = c + Vector3.new(0, 8.5, 0), Color = Color3.fromRGB(255, 240, 200), Material = Enum.Material.Neon, CanCollide = false }, m)
		local pl = Instance.new("PointLight"); pl.Color = Color3.fromRGB(255, 230, 170); pl.Brightness = 1.2; pl.Range = 10; pl.Parent = luz
		local cv = parte({ Name = "CartelColeccion", Size = Vector3.new(0.3, 1.2, 6), Position = c + Vector3.new(1.4, 9.6, 0), Color = MORADO }, m)
		cartel(cv, "⭐ Mi colección", Enum.NormalId.Right)
		for i, g in ipairs(p.coleccionPersonal) do
			local pc = parte({ Name = "CartaColeccion", Size = Vector3.new(0.12, 2.2, 1.45), Position = c + Vector3.new(0.4, 5.6, -2.6 + (i - 1) * 1.05), CanCollide = false, Color = Color3.fromRGB(255, 245, 220) }, m)
			cartaEnPieza(pc, g.clave, Enum.NormalId.Right)
			local et = Instance.new("BillboardGui"); et.Size = UDim2.new(0, 50, 0, 22); et.StudsOffset = Vector3.new(0, 1.6, 0); et.MaxDistance = 25; et.Parent = pc
			local tl = Instance.new("TextLabel"); tl.Size = UDim2.fromScale(1, 1); tl.BackgroundColor3 = ORO; tl.TextColor3 = Color3.fromRGB(27, 21, 56); tl.TextScaled = true; tl.Font = Enum.Font.FredokaOne; tl.Text = g.nota .. "/10"; tl.Parent = et
		end
		local j = self.jugador
		prompt(cv, "Mi colección", "Vitrina personal").Triggered:Connect(function(q) if q == j and self.abrirMenu then self.abrirMenu("gradeo") end end)
		self.coleccionMueble = { modelo = m, punto = c + Vector3.new(4.5, 3, 0) }
	end

	-- mover una gradeada entre la vitrina de venta y la colección personal
	function Tienda:aColeccion(id)
		local p = self.perfil
		if not (p.muebles and p.muebles.coleccion) then return false, "Primero compra la vitrina de colección en 🛠️ Construir" end
		p.coleccionPersonal = p.coleccionPersonal or {}
		if #p.coleccionPersonal >= MAX_COLECCION then return false, "Tu colección ya tiene 6 cartas" end
		id = tonumber(id)
		for _, lista in ipairs({ p.vitrina, p.gradeListas }) do
			for i, g in ipairs(lista or {}) do
				if type(g) == "table" and g.id == id then
					table.remove(lista, i)
					table.insert(p.coleccionPersonal, g)
					self:pintarExhibicion(); self:pintarColeccion()
					return true
				end
			end
		end
		return false, "Esa carta ya no está"
	end
	function Tienda:deColeccion(id)
		local p = self.perfil
		id = tonumber(id)
		for i, g in ipairs(p.coleccionPersonal or {}) do
			if g.id == id then
				if #p.vitrina >= Coleccion.maxVitrina(p) then return false, "Tu vitrina de venta está llena" end
				table.remove(p.coleccionPersonal, i)
				table.insert(p.vitrina, g)
				self:pintarExhibicion(); self:pintarColeccion()
				return true
			end
		end
		return false, "Esa carta ya no está"
	end

	-- comprar / vender el mueble (no necesita la Sala de juego: va en el local principal)
	local comprarAntes = Tienda.comprarLocal
	function Tienda:comprarLocal(id)
		if id ~= "coleccion" then
			local ok, err = comprarAntes(self, id)
			-- 7.16: explicar la Sala de juego la primera vez
			if ok and id == "sala" and self.explicar then
				self:explicar("sala", "🎲", "¡Tu Sala de juego!", "Al fondo de tu tienda ahora hay una Sala de juego. Pon mesas en 🛠️ Construir: los clientes vienen a jugar y te pagan una tarifa. Con una mesa ya puedes organizar 🏆 torneos (🏪 Tienda → Torneo): 8 jugadores pagan inscripción y tú pagas el premio al campeón.")
			end
			return ok, err
		end
		local p = self.perfil
		local def = Progreso.MUEBLE.coleccion
		if p.muebles.coleccion then return false, "Ya la tienes" end
		if (p.nivel or 1) < def.nivel then return false, "Se desbloquea en el nivel " .. def.nivel end
		if p.dinero < def.costo then return false, "No te alcanza: cuesta $" .. def.costo end
		p.dinero = r2(p.dinero - def.costo); self.hoy.gastos = r2((self.hoy.gastos or 0) + def.costo)
		p.muebles.coleccion = true
		p.coleccionPersonal = p.coleccionPersonal or {}
		self:pintarColeccion()
		self.avisar("⭐ ¡Pusiste tu vitrina de colección! Está en la pared izquierda, junto a la entrada. Pasa ahí tus mejores gradeadas desde 🏅 Gradeo")
		if self.explicar then
			self:explicar("coleccion", "⭐", "Tu vitrina de colección", "Aquí presumes hasta 6 gradeadas que NO están a la venta: los clientes normales no las compran. Muy de vez en cuando llega un cliente VIP 💎 con muchísimo dinero: se para frente a tu colección y te ofrece comprarte una carta. Tú decides si se la vendes.")
		end
		self:emitir()
		return true
	end
	local venderAntes = Tienda.venderMueble
	function Tienda:venderMueble(id)
		if id ~= "coleccion" then return venderAntes(self, id) end
		local p = self.perfil
		if not p.muebles.coleccion then return false, "No tienes ese mueble" end
		if #(p.coleccionPersonal or {}) > 0 then return false, "Regresa las cartas de tu colección a la vitrina antes de venderla" end
		if self.vip then return false, "Hay un cliente VIP esperando tu respuesta" end
		p.muebles.coleccion = nil
		local dinero = Progreso.reembolso(Progreso.MUEBLE.coleccion.costo)
		p.dinero = r2(p.dinero + dinero)
		self:pintarColeccion()
		self.avisar(string.format("💸 Vendiste la vitrina de colección: +$%d", dinero))
		self:emitir()
		return true
	end

	-- ===================== Cliente VIP =====================
	function Tienda:puedeVIP()
		local p = self.perfil
		return self.abierta and not self.vip and p.muebles and p.muebles.coleccion and #(p.coleccionPersonal or {}) > 0 and self.coleccionMueble ~= nil
	end
	function Tienda:llegaVIP(forzar)
		if not self:puedeVIP() then return false end
		if not forzar and math.random() >= PROB_VIP then return false end
		local p = self.perfil
		-- quiere la más valiosa (a veces otra) y ofrece entre 110 % y 150 % de lo que vale
		local lista = p.coleccionPersonal
		table.sort(lista, function(a, b) return (a.valor or 0) > (b.valor or 0) end)
		local g = (#lista > 1 and math.random() < 0.3) and lista[2] or lista[1]
		local oferta = math.floor((g.valor or 0) * (1.1 + math.random() * 0.4) / 5 + 0.5) * 5
		local vip = { g = g, oferta = math.max(oferta, 5), resuelto = false }
		self.vip = vip
		local npc, hum = Personas.cliente(self.puerta + Vector3.new(0, 0, 6), false)
		if not npc then self.vip = nil; return false end
		npc.Parent = self.modelo
		vip.npc = npc
		local cabeza = npc:FindFirstChild("Head") or npc.PrimaryPart
		-- etiqueta dorada «VIP» con lo que ofrece
		local b = Instance.new("BillboardGui"); b.Name = "VIP"; b.Size = UDim2.new(0, 170, 0, 54); b.StudsOffset = Vector3.new(0, 3.2, 0); b.MaxDistance = 80; b.LightInfluence = 0; b.AlwaysOnTop = true; b.Parent = cabeza
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = ORO; t.TextColor3 = Color3.fromRGB(27, 21, 56); t.Font = Enum.Font.FredokaOne; t.TextScaled = true
		t.Text = string.format("💎 VIP · ofrece $%s", Coleccion.fmt(vip.oferta)); t.Parent = b
		local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 10); cc.Parent = t
		local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(27, 21, 56); st.Thickness = 2; st.Parent = t
		local nombre = Sobres.info(g.clave).nombre
		self.avisar(string.format("💎 ¡Llegó un cliente VIP! Está frente a tu colección y ofrece $%s por tu %s %d/10 (vale $%s). Ve con él y decide", Coleccion.fmt(vip.oferta), nombre, g.nota, Coleccion.fmt(g.valor)))
		if self.explicar then
			self:explicar("vip", "💎", "¡Un cliente VIP!", "Los VIP casi nunca vienen y traen muchísimo dinero. No van a la caja: se paran frente a tu vitrina de colección y te ofrecen comprarte una carta, más de lo que vale. Acércate a él: «Vender» para aceptar o «No, gracias» para quedártela. Si no contestas en un minuto, se va.")
		end
		task.spawn(function()
			self:caminar(hum, self.coleccionMueble.punto, 20)
			if not npc.Parent then return end
			globo(cabeza, "¡Esa carta es perfecta para mi colección! 😍", 4)
			local raiz = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart
			local j = self.jugador
			local pVender = prompt(raiz, string.format("Vender por $%s", Coleccion.fmt(vip.oferta)), "Cliente VIP 💎", 1)
			local pNo = prompt(raiz, "No, gracias", "Cliente VIP 💎")
			pNo.KeyboardKeyCode = Enum.KeyCode.F; pNo.UIOffset = Vector2.new(0, 70)
			pVender.Triggered:Connect(function(q) if q == j then self:responderVIP(true) end end)
			pNo.Triggered:Connect(function(q) if q == j then self:responderVIP(false) end end)
			local t0 = os.clock()
			while not vip.resuelto and npc.Parent and os.clock() - t0 < ESPERA_VIP do task.wait(0.5) end
			if not vip.resuelto then
				vip.resuelto = true
				if self.vip == vip then self.vip = nil end
				globo(cabeza, "Bueno… otro día será 😔", 3)
				self.avisar("💎 El cliente VIP se cansó de esperar y se fue")
			end
			pVender:Destroy(); pNo:Destroy()
			task.wait(2)
			if npc.Parent then
				self:caminar(hum, self.puerta + Vector3.new(0, 0, 10), 12)
				npc:Destroy()
			end
		end)
		return true
	end
	function Tienda:responderVIP(acepta)
		local vip = self.vip
		if not vip or vip.resuelto then return false end
		vip.resuelto = true
		self.vip = nil
		local p = self.perfil
		local cabeza = vip.npc and (vip.npc:FindFirstChild("Head") or vip.npc.PrimaryPart)
		if not acepta then
			if cabeza then globo(cabeza, "Entiendo… es una gran carta 🙏", 3) end
			self.avisar("💎 Te quedaste con tu carta")
			return true
		end
		local i = table.find(p.coleccionPersonal or {}, vip.g)
		if not i then
			if cabeza then globo(cabeza, "¿Ya no está? 😕", 3) end
			return false
		end
		table.remove(p.coleccionPersonal, i)
		p.dinero = r2(p.dinero + vip.oferta)
		self.hoy.ingresos = r2((self.hoy.ingresos or 0) + vip.oferta)
		Progreso.sumar(p, "income", vip.oferta)
		Progreso.darXP(p, 30, self.alSubir)
		self:pintarColeccion()
		if cabeza then globo(cabeza, "¡Trato hecho! 🤝💎", 3) end
		self.avisar(string.format("💎 ¡Vendiste tu %s %d/10 al VIP por $%s! +30 XP", Sobres.info(vip.g.clave).nombre, vip.g.nota, Coleccion.fmt(vip.oferta)))
		self:emitir()
		return true
	end

	-- el VIP se cuela entre los clientes normales
	local nuevoAntes = Tienda.nuevoCliente
	function Tienda:nuevoCliente(...)
		if self:llegaVIP(false) then return end
		return nuevoAntes(self, ...)
	end

	-- lo que necesita la ventana de gradeo
	function Tienda:vistaColeccion()
		local p = self.perfil
		local l = {}
		for _, g in ipairs(p.coleccionPersonal or {}) do table.insert(l, { id = g.id, clave = g.clave, nota = g.nota, valor = g.valor }) end
		return { tiene = (p.muebles and p.muebles.coleccion) == true, cartas = l, max = MAX_COLECCION, tope = math.floor(Coleccion.presupuestoMax(p)) }
	end
end
