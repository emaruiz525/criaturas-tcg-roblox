--!nocheck
-- Entrega 7.13 «Jugar con amigos»: un amigo puede ser AYUDANTE en tu tienda.
-- Puede cargar cajas de la plataforma, acomodar sobres en los estantes, dejar o tirar cajas y cobrar en la caja.
-- Nunca puede tomar sobres de tus estantes ni tocar tu vitrina o tu mesa de sueltas (esos botones siguen siendo solo tuyos).
-- El dinero de lo que cobra es tuyo; el ayudante gana experiencia por ayudar.
local Progreso = require(script.Parent:WaitForChild("Progreso"))

return function(Tienda)
	Tienda.ayudando = Tienda.ayudando or {} -- [ayudante] = tienda donde ayuda

	local function etiqueta(quien, poner)
		local char = quien.Character
		local cab = char and char:FindFirstChild("Head")
		if not cab then return end
		local vieja = cab:FindFirstChild("Ayudante"); if vieja then vieja:Destroy() end
		if not poner then return end
		local b = Instance.new("BillboardGui"); b.Name = "Ayudante"; b.Size = UDim2.new(0, 150, 0, 26); b.StudsOffset = Vector3.new(0, 2.6, 0); b.MaxDistance = 60; b.Parent = cab
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = Color3.fromRGB(61, 220, 151); t.TextColor3 = Color3.fromRGB(27, 21, 56)
		t.Font = Enum.Font.FredokaOne; t.TextScaled = true; t.Text = "🤝 Ayudante"; t.Parent = b
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = t
	end

	function Tienda:ponerAyudante(quien)
		if quien == self.jugador then return false, "No puedes ser tu propio ayudante" end
		if self.ayudante then return false, "Esta tienda ya tiene ayudante" end
		if Tienda.ayudando[quien] then return false, "Ya ayudas en otra tienda" end
		self.ayudante = quien
		Tienda.ayudando[quien] = self
		etiqueta(quien, true)
		self.conAyudante = quien.CharacterAdded:Connect(function() task.wait(1); if self.ayudante == quien then etiqueta(quien, true); self:pintarMano() end end)
		self.avisar("🤝 " .. quien.DisplayName .. " es tu ayudante: puede cargar cajas, acomodar y cobrar. No puede tocar tu vitrina, tu mesa ni tomar sobres. Lo quitas en 🏘️ La calle")
		if self.explicar then self:explicar("ayudante", "🤝", "¡Tienes un ayudante!", quien.DisplayName .. " te ayuda en tu tienda: puede traer cajas de la plataforma, acomodar sobres en los estantes y cobrar en la caja. El dinero es tuyo. Lo que NO puede hacer: tomar sobres, ni tocar tu vitrina o tu mesa de sueltas. Si quieres, lo quitas en 🏘️ La calle.") end
		local tSuya = Tienda.de(quien)
		if tSuya and tSuya.explicar then tSuya:explicar("ayudando", "🤝", "¡Eres ayudante!", "Estás ayudando en la tienda de " .. self.jugador.DisplayName .. ". Trae cajas de la plataforma de entregas, acomódalas en los estantes y cobra en la caja. El dinero es para tu amigo; tú ganas experiencia por cada cliente que cobras y cada caja que reciclas.") end
		return true
	end

	function Tienda:quitarAyudante(motivo)
		local quien = self.ayudante
		if not quien then return end
		-- si llevaba una caja, regresa a la plataforma
		for _, c in ipairs(self.perfil.tienda.cajas) do c.manoA = nil end
		local char = quien.Character
		local caja = char and char:FindFirstChild("CajaEnMano"); if caja then caja:Destroy() end
		etiqueta(quien, false)
		if self.conAyudante then self.conAyudante:Disconnect(); self.conAyudante = nil end
		self.ayudante = nil
		Tienda.ayudando[quien] = nil
		if self.modelo and self.modelo.Parent then self:cambioCajas() end
		local tSuya = Tienda.de(quien)
		if tSuya and tSuya.avisar then tSuya.avisar("👋 Ya no ayudas en la tienda de " .. self.jugador.DisplayName .. (motivo and (" · " .. motivo) or "")) end
		if self.avisar then self.avisar("👋 " .. quien.DisplayName .. " ya no es tu ayudante") end
	end

	-- experiencia para el ayudante (en su propia partida)
	function Tienda:premioAyudante(quien, xp)
		local t = Tienda.de(quien)
		if not t or not t.perfil then return end
		Progreso.darXP(t.perfil, xp, t.alSubir)
		Progreso.sumar(t.perfil, "ayudas", 1)
		t:emitir()
	end

	-- ¿En qué caja cobra este jugador? En la de la tienda donde ayuda (si está cerca de esa caja) o en la suya.
	function Tienda.cajaDe(j)
		local otra = Tienda.ayudando[j]
		if otra and otra.modelo and otra.modelo.Parent then
			local raiz = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
			if raiz and otra.caja and (raiz.Position - otra.caja).Magnitude < 20 then return otra, true end
		end
		return Tienda.de(j), false
	end

	-- si se destruye la tienda (el dueño salió), se libera al ayudante
	local destruirViejo = Tienda.destruir
	if destruirViejo then
		function Tienda:destruir(...)
			if self.ayudante then self:quitarAyudante("tu amigo salió del juego") end
			return destruirViejo(self, ...)
		end
	end
end
