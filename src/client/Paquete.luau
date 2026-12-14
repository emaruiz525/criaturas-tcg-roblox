--!nocheck
-- Paquete de gradeo (como en My Trading Card Shop): llega una caja, la abres y ves en qué calificación
-- regresó cada carta. Las cartas siguen en 🏅 Gradeo para decidir si van a la vitrina o se venden.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Sobres = require(Compartido:WaitForChild("Sobres"))
local Arte = require(Compartido:WaitForChild("Datos"):WaitForChild("ArteCartas"))

local Paquete = {}

local function fmt(v) v = math.floor(v * 100 + 0.5) / 100; if math.abs(v - math.floor(v)) < 0.001 then return tostring(math.floor(v)) end return string.format("%.2f", v) end
local function colorNota(n)
	if n >= 10 then return Color3.fromRGB(255, 196, 46) end
	if n >= 9 then return Color3.fromRGB(176, 108, 255) end
	if n >= 7 then return Color3.fromRGB(46, 196, 110) end
	if n >= 5 then return Color3.fromRGB(59, 155, 255) end
	return Color3.fromRGB(150, 150, 170)
end

function Paquete.iniciar(gui, E, Musica, irAGradeo)
	local C = E.C
	local capa = Instance.new("Frame"); capa.Size = UDim2.fromScale(1, 1); capa.BackgroundColor3 = Color3.fromRGB(8, 5, 20); capa.BackgroundTransparency = 0.12; capa.Visible = false; capa.ZIndex = 60; capa.Parent = gui
	local esc = Instance.new("Frame"); esc.Size = UDim2.new(0, 900, 0, 600); esc.Position = UDim2.new(0.5, -450, 0.5, -300); esc.BackgroundTransparency = 1; esc.ZIndex = 60; esc.Parent = capa
	local titulo = E.texto(esc, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0, 10), Text = "📦 Paquete de gradeo", TextColor3 = Color3.new(1, 1, 1), ZIndex = 61 }, "hud")
	local pista = E.texto(esc, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -100), Text = "", TextColor3 = Color3.fromRGB(200, 190, 240), ZIndex = 61 }, "titulo")
	local temporales = {}
	local function limpiar() for _, o in ipairs(temporales) do o:Destroy() end; temporales = {} end
	local function temp(o) table.insert(temporales, o); return o end

	local function carta(padre, clave, w, h, z)
		local info = Sobres.info(clave)
		local a = Arte.cartas[info.n]
		local img = Instance.new("ImageLabel"); img.Size = UDim2.new(0, w, 0, h); img.BackgroundColor3 = Color3.fromRGB(40, 30, 80); img.ZIndex = z; img.Parent = padre
		if a then img.Image = Arte.hojas[a[1]]; img.ImageRectOffset = Vector2.new(a[2], a[3]); img.ImageRectSize = Vector2.new(Arte.ancho, Arte.alto); img.BackgroundTransparency = 1 end
		return img, info
	end
	-- la carta dentro de su mica, con la calificación arriba
	local function mica(padre, it, w, z)
		local h = math.floor(w * 1.4)
		local m = Instance.new("Frame"); m.Size = UDim2.new(0, w + 16, 0, h + 54); m.BackgroundColor3 = Color3.fromRGB(225, 236, 255); m.BackgroundTransparency = 0.1; m.ZIndex = z; m.Parent = padre; E.redondo(m, 12)
		local et = Instance.new("Frame"); et.Size = UDim2.new(1, -12, 0, 36); et.Position = UDim2.new(0, 6, 0, 6); et.BackgroundColor3 = colorNota(it.nota); et.ZIndex = z + 1; et.Parent = m; E.redondo(et, 8)
		E.texto(et, { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.new(0, 4, 0, 2), Text = string.format("🏅 %d / 10", it.nota), TextColor3 = Color3.new(1, 1, 1), ZIndex = z + 2 }, "hud")
		local img = carta(m, it.clave, w, h, z + 1); img.Position = UDim2.new(0, 8, 0, 46)
		return m, et
	end

	-- 10/10: festejo especial (destello dorado, rayos que giran, confeti y letrero)
	local function festejo10()
		local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = Color3.fromRGB(255, 220, 90); f.BackgroundTransparency = 0.2; f.ZIndex = 61; f.Parent = capa
		temp(f)
		TweenService:Create(f, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
		local rayos = Instance.new("Frame"); rayos.AnchorPoint = Vector2.new(0.5, 0.5); rayos.Size = UDim2.new(0, 900, 0, 900); rayos.Position = UDim2.new(0.5, 0, 0.5, -20); rayos.BackgroundTransparency = 1; rayos.ZIndex = 61; rayos.Parent = capa
		temp(rayos)
		for i = 1, 12 do
			local r = Instance.new("Frame"); r.AnchorPoint = Vector2.new(0.5, 0.5); r.Size = UDim2.new(0, 46, 1, 0); r.Position = UDim2.fromScale(0.5, 0.5); r.Rotation = i * 15
			r.BackgroundColor3 = Color3.fromRGB(255, 210, 61); r.BackgroundTransparency = 0.72; r.BorderSizePixel = 0; r.ZIndex = 61; r.Parent = rayos
			local g = Instance.new("UIGradient"); g.Rotation = 90; g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }); g.Parent = r
		end
		task.spawn(function() while rayos.Parent do rayos.Rotation += 1.2; task.wait(0.03) end end)
		local colores = { Color3.fromRGB(255, 210, 61), Color3.fromRGB(176, 108, 255), Color3.fromRGB(61, 220, 151), Color3.fromRGB(255, 107, 61), Color3.fromRGB(59, 155, 255) }
		for i = 1, 70 do
			local c = Instance.new("Frame"); c.Size = UDim2.new(0, math.random(8, 14), 0, math.random(12, 20)); c.Position = UDim2.new(math.random(), 0, 0, -30); c.Rotation = math.random(0, 360)
			c.BackgroundColor3 = colores[math.random(1, #colores)]; c.BorderSizePixel = 0; c.ZIndex = 66; c.Parent = capa
			temp(c)
			TweenService:Create(c, TweenInfo.new(1.6 + math.random() * 1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(c.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1.1, 0), Rotation = c.Rotation + math.random(-360, 360) }):Play()
		end
		local l = E.texto(capa, { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(0, 640, 0, 70), Position = UDim2.new(0.5, 0, 0, 60), Text = "🏆 ¡10/10 PERFECTA! 🏆", TextColor3 = Color3.fromRGB(255, 210, 61), ZIndex = 67 }, "hud")
		temp(l)
		local sc = Instance.new("UIScale"); sc.Scale = 0.2; sc.Parent = l
		TweenService:Create(sc, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1.1 }):Play()
		if Musica then Musica.efecto("god") end
		task.delay(3.2, function() for _, o in ipairs({ f, rayos, l }) do if o.Parent then o:Destroy() end end end)
	end

	local function mostrar(items)
		if not items or #items == 0 then return end
		limpiar(); capa.Visible = true
		titulo.Text = string.format("📦 Paquete de gradeo · %d carta%s", #items, #items == 1 and "" or "s")
		pista.Text = "Toca la caja para abrirla"
		-- la caja
		local caja = temp(Instance.new("TextButton")); caja.Text = ""; caja.AutoButtonColor = false; caja.AnchorPoint = Vector2.new(0.5, 0.5); caja.Size = UDim2.new(0, 260, 0, 220); caja.Position = UDim2.new(0.5, 0, 0.5, -10)
		caja.BackgroundColor3 = C.marca; caja.ZIndex = 62; caja.Parent = esc; E.redondo(caja, 18)
		local l1 = Instance.new("Frame"); l1.Size = UDim2.new(0, 34, 1, 0); l1.Position = UDim2.new(0.5, -17, 0, 0); l1.BackgroundColor3 = C.oro; l1.BorderSizePixel = 0; l1.ZIndex = 63; l1.Parent = caja
		local l2 = Instance.new("Frame"); l2.Size = UDim2.new(1, 0, 0, 34); l2.Position = UDim2.new(0, 0, 0.5, -17); l2.BackgroundColor3 = C.oro; l2.BorderSizePixel = 0; l2.ZIndex = 63; l2.Parent = caja
		E.texto(caja, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 1, 10), Text = "CRIATURAS · GRADEO", TextColor3 = C.oro, ZIndex = 63 }, "titulo")
		local sc = Instance.new("UIScale"); sc.Scale = 0.5; sc.Parent = caja
		TweenService:Create(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local abierto = false
		caja.Activated:Connect(function()
			if abierto then return end
			abierto = true
			for _ = 1, 4 do
				TweenService:Create(caja, TweenInfo.new(0.05), { Rotation = 5 }):Play(); task.wait(0.05)
				TweenService:Create(caja, TweenInfo.new(0.05), { Rotation = -5 }):Play(); task.wait(0.05)
			end
			TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
			task.wait(0.28); caja.Visible = false
			-- una por una, de la peor a la mejor calificación (suspenso)
			local orden = table.clone(items)
			table.sort(orden, function(a, b) if a.nota ~= b.nota then return a.nota < b.nota end return a.valor < b.valor end)
			for i, it in ipairs(orden) do
				local m, et = mica(esc, it, 200, 62)
				temp(m)
				m.AnchorPoint = Vector2.new(0.5, 0.5); m.Position = UDim2.new(0.5, 0, 0.5, -20)
				local s2 = Instance.new("UIScale"); s2.Scale = 0.3; s2.Parent = m
				TweenService:Create(s2, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				et.Visible = false
				local info = Sobres.info(it.clave)
				pista.Text = string.format("%s · ¿qué calificación sacó?", info.nombre)
				task.wait(0.9)
				et.Visible = true
				local s3 = Instance.new("UIScale"); s3.Scale = 2; s3.Parent = et
				TweenService:Create(s3, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				if it.nota >= 10 then festejo10() elseif Musica then Musica.efecto("nota") end
				pista.Text = string.format("%s · %d/10 · ahora vale $%s%s", info.nombre, it.nota, fmt(it.valor), it.nota >= 10 and "  🎉 ¡PERFECTA!" or "")
				task.wait(it.nota >= 10 and 3.4 or it.nota >= 9 and 1.8 or 1.2)
				if i < #orden then m.Visible = false end
			end
			-- resumen
			for _, o in ipairs(temporales) do if o:IsA("GuiObject") then o.Visible = false end end
			local fila = temp(Instance.new("Frame")); fila.Size = UDim2.new(1, -20, 0, 300); fila.Position = UDim2.new(0, 10, 0, 90); fila.BackgroundTransparency = 1; fila.ZIndex = 62; fila.Parent = esc
			local ll = Instance.new("UIListLayout"); ll.FillDirection = Enum.FillDirection.Horizontal; ll.HorizontalAlignment = Enum.HorizontalAlignment.Center; ll.Padding = UDim.new(0, 10); ll.Parent = fila
			local total = 0
			local w = #orden <= 4 and 140 or math.max(80, math.floor(820 / #orden) - 30)
			for _, it in ipairs(orden) do
				total += it.valor
				local m = mica(fila, it, w, 62)
				E.texto(m, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, 4), Text = "$" .. fmt(it.valor), TextColor3 = C.oro, ZIndex = 63 }, "titulo")
			end
			-- el total, grande y dorado al centro (14 dic: antes era una línea chiquita y no se notaba)
			local lTotal = temp(E.texto(esc, { Name = "Total", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 560, 0, 78), Position = UDim2.new(0.5, 0, 1, -150), Text = "", TextColor3 = Color3.new(1, 1, 1), ZIndex = 64 }, "titulo"))
			lTotal.Font = Enum.Font.FredokaOne
			local gT = Instance.new("UIGradient"); gT.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 140)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 196, 40)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 140, 30)) }); gT.Rotation = 90; gT.Parent = lTotal
			local sT = Instance.new("UIStroke"); sT.Color = Color3.fromRGB(46, 30, 96); sT.Thickness = 4; sT.Parent = lTotal
			local pop = Instance.new("UIScale"); pop.Scale = 0.4; pop.Parent = lTotal
			TweenService:Create(pop, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			task.spawn(function()
				-- cuenta del 0 al total
				for k = 1, 20 do
					if not lTotal.Parent then return end
					lTotal.Text = "💰 Valen $" .. fmt(total * k / 20)
					task.wait(0.03)
				end
				lTotal.Text = "💰 Valen $" .. fmt(total)
			end)
			pista.Text = "Decide en 🏅 Gradeo si van a la vitrina o se venden"
			local bVer = temp(E.boton(esc, "🏅 Ir a Gradeo", C.morado, UDim2.new(0, 220, 0, 56), UDim2.new(0.5, -230, 1, -66), 62))
			local bOk = temp(E.boton(esc, "¡Listo!", C.verde, UDim2.new(0, 220, 0, 56), UDim2.new(0.5, 10, 1, -66), 62))
			bVer.Activated:Connect(function() capa.Visible = false; limpiar(); if irAGradeo then irAGradeo() end end)
			bOk.Activated:Connect(function() capa.Visible = false; limpiar() end)
		end)
	end
	return { mostrar = mostrar }
end

return Paquete
