--!nocheck
-- Multijugador (entrega 6) con la guía de diseño: ventana «La calle», invitaciones, intercambio,
-- duelo (contra otro jugador o de práctica) y la mesa / vitrina de la tienda que visitas.
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Calle = {}

local EMO = { fuego = "🔥", agua = "💧", tierra = "🌿", aire = "🌪️", luz = "✨", sombra = "🌑" }
local LEYENDA = "Ventaja +25: 🔥 › 🌪️ › 🌿 › 💧 › 🔥   ·   ✨ › 🌑 › ✨"
local function fmt(v) v = math.floor(v * 100 + 0.5) / 100; if math.abs(v - math.floor(v)) < 0.001 then return tostring(math.floor(v)) end return string.format("%.2f", v) end

function Calle.iniciar(gui, Remotos, ui, pintarPerfil, imagenCarta, Sobres)
	local E = require(script.Parent:WaitForChild("Estilo"))
	local Grados = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Grados"))
	local C = E.C
	local api = {}
	local ocupado = false

	local function pedir(accion, a, b)
		if ocupado then return nil end
		ocupado = true
		local ok, r = pcall(function() return Remotos.Calle:InvokeServer(accion, a, b) end)
		ocupado = false
		if not ok then return nil end
		if r and r.perfil then pintarPerfil(r.perfil) end
		if r and r.ok == false and r.error then ui.aviso("⚠️ " .. r.error, "error") end
		if r and r.msg then ui.aviso(r.msg, "bien") end
		return r
	end
	local function vaciar(s) for _, h in ipairs(s:GetChildren()) do if h:IsA("GuiObject") then h:Destroy() end end end
	local function carta(padre, clave, w, h, z)
		local img = imagenCarta(padre, clave, w, h)
		img.ZIndex = z or 24
		for _, d in ipairs(img:GetDescendants()) do if d:IsA("GuiObject") then d.ZIndex = (z or 24) + 1 end end
		return img
	end
	local function apagar(img, t) if img:IsA("ImageLabel") then img.ImageTransparency = t else img.BackgroundTransparency = t end end
	local function scroll(padre, size, pos, grid, celda)
		local s = Instance.new("ScrollingFrame"); s.Size = size; s.Position = pos; s.BackgroundTransparency = 1; s.BorderSizePixel = 0
		s.ScrollBarThickness = 6; s.AutomaticCanvasSize = grid and Enum.AutomaticSize.Y or Enum.AutomaticSize.Y; s.CanvasSize = UDim2.new(); s.ZIndex = 22; s.Parent = padre
		if grid then
			local g = Instance.new("UIGridLayout"); g.CellSize = celda; g.CellPadding = UDim2.new(0, 8, 0, 8); g.SortOrder = Enum.SortOrder.LayoutOrder; g.Parent = s
		else
			local l = Instance.new("UIListLayout"); l.Padding = UDim.new(0, 8); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Parent = s
		end
		return s
	end

	-- ===================== La calle: jugadores del servidor =====================
	local vCalle = E.ventana(gui, "La calle", "calle", 760, 500, C.azul)
	local cab = Instance.new("Frame"); cab.Size = UDim2.new(1, -28, 0, 96); cab.Position = UDim2.new(0, 14, 0, 40); cab.BackgroundColor3 = C.fila; cab.ZIndex = 22; cab.Parent = vCalle.cuerpo; E.redondo(cab, E.R.fila)
	local lMazo = E.texto(cab, { Size = UDim2.new(0, 190, 0, 20), Position = UDim2.new(0, 12, 0, 8), Text = "Tu mazo de duelo", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
	local lRecord = E.texto(cab, { Size = UDim2.new(0, 190, 0, 16), Position = UDim2.new(0, 12, 0, 30), Text = "", TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
	local lOrigen = E.texto(cab, { Size = UDim2.new(0, 190, 0, 30), Position = UDim2.new(0, 12, 0, 50), Text = "", TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 23 }, "cuerpo")
	local filaMazo = Instance.new("Frame"); filaMazo.Size = UDim2.new(0, 250, 0, 84); filaMazo.Position = UDim2.new(0, 206, 0, 6); filaMazo.BackgroundTransparency = 1; filaMazo.ZIndex = 23; filaMazo.Parent = cab
	local lfm = Instance.new("UIListLayout"); lfm.FillDirection = Enum.FillDirection.Horizontal; lfm.Padding = UDim.new(0, 4); lfm.Parent = filaMazo
	local bPractica = E.boton(cab, "⚔️ Práctica", C.morado, UDim2.new(0, 130, 0, 40), UDim2.new(1, -140, 0, 6), 23)
	local bArmar = E.boton(cab, "🃏 Armar mazo", C.naranja, UDim2.new(0, 130, 0, 40), UDim2.new(1, -140, 0, 50), 23)
	local lista = scroll(vCalle.cuerpo, UDim2.new(1, -28, 1, -160), UDim2.new(0, 14, 0, 146))

	local pintarCalle
	pintarCalle = function(r)
		vaciar(filaMazo); vaciar(lista)
		for _, m in ipairs(r.mazo or {}) do
			local f = Instance.new("Frame"); f.Size = UDim2.new(0, 46, 0, 84); f.BackgroundTransparency = 1; f.ZIndex = 23; f.Parent = filaMazo
			carta(f, m.clave, 46, 64, 24)
			E.texto(f, { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0, 66), Text = "⚡" .. m.poder .. (EMO[m.el] or ""), TextColor3 = C.marca, ZIndex = 24 }, "titulo")
		end
		lRecord.Text = string.format("Récord: %d ganados · %d perdidos", r.record.g or 0, r.record.p or 0)
		lMazo.Text = #(r.mazo or {}) >= 5 and (r.elegido and "Tu mazo (armado por ti)" or "Tu mazo (automático)") or string.format("Tu mazo: %d/5 (abre más sobres)", #(r.mazo or {}))
		lOrigen.Text = r.elegido and "Lo usas en duelos, práctica y torneos." or "Son tus 5 criaturas más fuertes. Toca «Armar mazo» para elegirlas."
		local solo = #r.jugadores <= 1
		for i, j in ipairs(r.jugadores) do
			local f = E.fila(lista, 70, 22, j.yo and C.filaVerde or nil); f.LayoutOrder = i
			local etiquetaAyuda = j.meAyuda and " · 🤝 te ayuda" or (j.leAyudo and " · 🤝 le ayudas" or "")
			E.texto(f, { Size = UDim2.new(0, 240, 0, 26), Position = UDim2.new(0, 14, 0, 6), Text = (j.yo and "🏪 " or "👤 ") .. j.nombre .. (j.yo and " (tú)" or "") .. etiquetaAyuda, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(f, { Size = UDim2.new(0, 240, 0, 16), Position = UDim2.new(0, 14, 0, 32), Text = string.format("Nivel %d · duelos %d–%d%s", j.nivel, j.record.g or 0, j.record.p or 0, j.ocupado and " · ocupado" or ""), TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			if j.caraCara then
				local cc = j.caraCara
				E.texto(f, { Size = UDim2.new(0, 240, 0, 16), Position = UDim2.new(0, 14, 0, 50), Text = string.format("⚔️ Cara a cara: tú %d – %d %s%s", cc.yo, cc.el, j.nombre, (cc.empates or 0) > 0 and string.format(" (%d empates)", cc.empates) or ""), TextColor3 = cc.yo >= cc.el and C.verdeSombra or C.rojoSombra, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			end
			if j.yo then
				local b = E.boton(f, "Ir a mi tienda", C.verde, UDim2.new(0, 160, 0, 50), UDim2.new(1, -170, 0.5, -26), 23)
				b.Activated:Connect(function() if pedir("ir", j.id) then vCalle.cerrar() end end)
			else
				local function btn(texto, color, k) return E.boton(f, texto, color, UDim2.new(0, 84, 0, 50), UDim2.new(1, -8 - 88 * k, 0.5, -26), 23) end
				local bV = btn("Visitar", C.azul, 5)
				local bA
				if j.meAyuda then bA = btn("Quitar 🤝", C.rojo, 4)
				elseif j.leAyudo then bA = btn("Dejar 🤝", C.rojo, 4)
				else bA = btn("Ayudante", C.verde, 4) end
				local bI = btn("Cambiar", C.naranja, 3)
				local bS = btn("Vender", C.oro, 2)
				local bD = btn("Duelo", C.morado, 1)
				bV.Activated:Connect(function() if pedir("ir", j.id) then vCalle.cerrar() end end)
				bA.Activated:Connect(function()
					local r
					if j.meAyuda then r = pedir("quitarAyudante")
					elseif j.leAyudo then r = pedir("dejarAyudar")
					else r = pedir("invitar", j.id, "ayudante") end
					if r and r.ok then local nr = pedir("lista"); if nr then pintarCalle(nr) end end
				end)
				bI.Activated:Connect(function() pedir("invitar", j.id, "intercambio") end)
				bS.Activated:Connect(function() pedir("invitar", j.id, "venta") end)
				bD.Activated:Connect(function() pedir("invitar", j.id, "duelo") end)
			end
		end
		-- 7.16: botón para invitar amigos con la invitación de Roblox (antes solo decía «invita a un amigo»)
		local f = E.fila(lista, solo and 96 or 64, 22); f.LayoutOrder = 99
		E.texto(f, { Size = UDim2.new(1, -230, 1, -16), Position = UDim2.new(0, 14, 0, 8), TextWrapped = true, TextColor3 = C.tinta2, ZIndex = 23, TextXAlignment = Enum.TextXAlignment.Left,
			Text = solo and "Estás solo en este servidor. Invita a un amigo: su tienda aparece en tu misma calle y podrán visitarse, ayudarse, intercambiar o venderse cartas y retarse a duelo."
				or "¿Falta alguien? Invita a más amigos a tu servidor." }, "cuerpo")
		local bInv = E.boton(f, "📨 Invitar amigos", C.verde, UDim2.new(0, 200, 0, 50), UDim2.new(1, -210, 0.5, -25), 23)
		bInv.Activated:Connect(function()
			local SocialService = game:GetService("SocialService")
			local ok, puede = pcall(function() return SocialService:CanSendGameInviteAsync(Players.LocalPlayer) end)
			if ok and puede then
				pcall(function() SocialService:PromptGameInvite(Players.LocalPlayer) end)
			else
				ui.aviso("No se pudo abrir la invitación: comparte el juego desde el menú de Roblox", "error")
			end
		end)
	end
	function api.calle()
		if vCalle.visible() then vCalle.cerrar() return end
		local r = pedir("lista"); if not r then return end
		pintarCalle(r); vCalle.abrir()
	end
	bPractica.Activated:Connect(function() if pedir("practica") then vCalle.cerrar() end end)
	function api.practica() pedir("practica") end

	-- ===================== Invitación (tarjeta arriba, no bloquea el juego) =====================
	local contInv, inv = E.tarjeta(gui, UDim2.new(0, 440, 0, 120), UDim2.new(0.5, -220, 0, 84), 40)
	contInv.Visible = false
	local lInv = E.texto(inv, { Size = UDim2.new(1, -28, 0, 44), Position = UDim2.new(0, 14, 0, 10), Text = "", TextWrapped = true, ZIndex = 42 }, "titulo")
	local bSi = E.boton(inv, "Aceptar", C.verde, UDim2.new(0, 150, 0, 48), UDim2.new(0.5, -160, 0, 58), 42)
	local bNo = E.boton(inv, "No, gracias", C.rojo, UDim2.new(0, 150, 0, 48), UDim2.new(0.5, 10, 0, 58), 42)
	local invActual
	local function cerrarInv() contInv.Visible = false; invActual = nil end
	bSi.Activated:Connect(function() local i = invActual; cerrarInv(); if i then pedir("responder", i.de, true) end end)
	bNo.Activated:Connect(function() local i = invActual; cerrarInv(); if i then pedir("responder", i.de, false) end end)

	-- ===================== Intercambio =====================
	local vTrato = E.ventana(gui, "Intercambio", "intercambio", 860, 560, C.naranja)
	local function lado(x, titulo)
		local f = Instance.new("Frame"); f.Size = UDim2.new(0.5, -21, 0, 190); f.Position = UDim2.new(x, x == 0 and 14 or 7, 0, 40); f.BackgroundColor3 = C.fila; f.ZIndex = 22; f.Parent = vTrato.cuerpo; E.redondo(f, E.R.fila)
		local t = E.texto(f, { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 12, 0, 8), Text = titulo, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
		local est = E.texto(f, { Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 1, -26), Text = "", TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
		local fila = Instance.new("Frame"); fila.Size = UDim2.new(1, -24, 0, 120); fila.Position = UDim2.new(0, 12, 0, 36); fila.BackgroundTransparency = 1; fila.ZIndex = 23; fila.Parent = f
		local l = Instance.new("UIListLayout"); l.FillDirection = Enum.FillDirection.Horizontal; l.Padding = UDim.new(0, 6); l.Parent = fila
		return { t = t, est = est, fila = fila }
	end
	local ladoYo, ladoEl = lado(0, "Tú das"), lado(0.5, "Te da")
	E.texto(vTrato.cuerpo, { Size = UDim2.new(1, -28, 0, 18), Position = UDim2.new(0, 14, 0, 240), Text = "Toca tus cartas para ofrecerlas (máximo 6). Toca una de arriba para quitarla.", TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
	local picker = scroll(vTrato.cuerpo, UDim2.new(1, -200, 1, -280), UDim2.new(0, 14, 0, 264), true, UDim2.new(0, 64, 0, 108))
	local bAceptar = E.boton(vTrato.cuerpo, "Aceptar", C.verde, UDim2.new(0, 160, 0, 60), UDim2.new(1, -174, 1, -150), 23)
	local bCancelarT = E.boton(vTrato.cuerpo, "Cancelar", C.rojo, UDim2.new(0, 160, 0, 50), UDim2.new(1, -174, 1, -80), 23)
	E.texto(vTrato.cuerpo, { Size = UDim2.new(0, 160, 0, 60), Position = UDim2.new(1, -174, 0, 264), Text = "Cuando los dos acepten, se cambian las cartas. Si alguien cambia algo, hay que volver a aceptar.", TextColor3 = C.tinta2, TextWrapped = true, ZIndex = 23 }, "cuerpo")
	-- Venta directa (7.13): el que vende pone cartas y precio; el que compra solo acepta y paga
	local filaPrecio = Instance.new("Frame"); filaPrecio.Size = UDim2.new(0, 160, 0, 120); filaPrecio.Position = UDim2.new(1, -174, 0, 330); filaPrecio.BackgroundTransparency = 1; filaPrecio.ZIndex = 23; filaPrecio.Visible = false; filaPrecio.Parent = vTrato.cuerpo
	local lPrecio = E.texto(filaPrecio, { Size = UDim2.new(1, 0, 0, 22), Text = "Precio: $0", ZIndex = 24 }, "titulo")
	local cajaPrecio = Instance.new("TextBox"); cajaPrecio.Size = UDim2.new(1, 0, 0, 36); cajaPrecio.Position = UDim2.new(0, 0, 0, 26); cajaPrecio.PlaceholderText = "Precio en $"; cajaPrecio.Text = ""
	cajaPrecio.Font = Enum.Font.FredokaOne; cajaPrecio.TextSize = 20; cajaPrecio.BackgroundColor3 = Color3.new(1, 1, 1); cajaPrecio.TextColor3 = C.tinta; cajaPrecio.ZIndex = 24; cajaPrecio.ClearTextOnFocus = false; cajaPrecio.Parent = filaPrecio; E.redondo(cajaPrecio, 8)
	local bPrecio = E.boton(filaPrecio, "Poner precio", C.oro, UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 0, 68), 24)
	bPrecio.Activated:Connect(function() local v = tonumber((string.gsub(cajaPrecio.Text, "[^%d%.]", ""))); if v then pedir("precio", v) else ui.aviso("⚠️ Escribe un número", "error") end end)
	local tratoAbierto = false
	local function pintarTrato(st, coleccion)
		tratoAbierto = true
		vTrato.titulo.Text = (st.venta and (st.soyVendedor and "Le vendes a " or "Le compras a ") or "Intercambio con ") .. st.otro
		ladoEl.t.Text = st.otro .. (st.venta and (st.soyVendedor and " te paga" or " te vende") or " te da")
		ladoYo.t.Text = st.venta and (st.soyVendedor and "Tú vendes" or "Tú pagas") or "Tú das"
		filaPrecio.Visible = st.venta == true
		bPrecio.Visible = st.soyVendedor == true; cajaPrecio.Visible = st.soyVendedor == true
		lPrecio.Text = st.venta and ("Precio: $" .. fmt(st.precio or 0)) or ""
		picker.Visible = not (st.venta and not st.soyVendedor)
		for _, par in ipairs({ { ladoYo, st.yo, true }, { ladoEl, st.el, false } }) do
			local L, datos, mio = par[1], par[2], par[3]
			vaciar(L.fila)
			for i, c in ipairs(datos.cartas) do
				local b = Instance.new("TextButton"); b.Size = UDim2.new(0, 60, 0, 116); b.BackgroundTransparency = 1; b.Text = ""; b.ZIndex = 24; b.Parent = L.fila
				carta(b, c.clave, 60, 84, 24)
				E.texto(b, { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 86), Text = "$" .. fmt(c.valor), TextColor3 = C.verdeSombra, ZIndex = 25 }, "titulo")
				if mio then b.Activated:Connect(function() pedir("quitar", i) end) end
			end
			local pago = st.venta and ((mio ~= st.soyVendedor) and string.format("  ·  paga $%s", fmt(st.precio or 0)) or "") or ""
			L.est.Text = string.format("Valor: $%s%s%s", fmt(datos.valor), pago, datos.acepto and "  ·  ✓ ACEPTÓ" or "")
			L.est.TextColor3 = datos.acepto and C.verdeSombra or C.tinta2
		end
		E.pintarBoton(bAceptar, st.yo.acepto and C.gris or C.verde, st.yo.acepto and "Esperando…" or "Aceptar")
		if coleccion then
			vaciar(picker)
			local usadas = {}
			for _, c in ipairs(st.yo.cartas) do usadas[c.clave] = (usadas[c.clave] or 0) + 1 end
			local claves = {}
			for k, n in pairs(coleccion) do if n > 0 then table.insert(claves, k) end end
			table.sort(claves, function(x, y)
				local vx, vy = Sobres.info(x).valor, Sobres.info(y).valor
				if vx ~= vy then return vx > vy end
				return x < y
			end)
			for i, k in ipairs(claves) do
				local libres = coleccion[k] - (usadas[k] or 0)
				local b = Instance.new("TextButton"); b.Size = UDim2.new(0, 64, 0, 108); b.BackgroundTransparency = 1; b.Text = ""; b.LayoutOrder = i; b.ZIndex = 24; b.Parent = picker
				local img = carta(b, k, 64, 90, 24)
				if libres <= 0 then apagar(img, 0.6) end
				E.texto(b, { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0, 92), Text = "×" .. libres, TextColor3 = libres > 0 and C.tinta or C.gris, ZIndex = 25 }, "titulo")
				b.Activated:Connect(function() if libres > 0 then pedir("poner", k) end end)
			end
		end
		if not vTrato.visible() then vTrato.abrir() end
	end
	bAceptar.Activated:Connect(function() pedir("aceptar") end)
	bCancelarT.Activated:Connect(function() vTrato.cerrar() end)
	vTrato.alCerrar = function() if tratoAbierto then tratoAbierto = false; pedir("cancelarTrato") end end

	-- ===================== Duelo: tablero con la mano del rival, iniciativa y revelado =====================
	local Duelo = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Duelo"))
	local vDuelo = E.ventana(gui, "Duelo", "duelo", 860, 590, C.morado)
	local lScore = E.texto(vDuelo.cuerpo, { Size = UDim2.new(0, 420, 0, 30), Position = UDim2.new(0, 14, 0, 36), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
	E.texto(vDuelo.cuerpo, { Size = UDim2.new(0, 400, 0, 22), Position = UDim2.new(1, -414, 0, 40), Text = LEYENDA, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 23 }, "cuerpo")
	-- mano del rival boca abajo (se ve el elemento)
	local lRival = E.texto(vDuelo.cuerpo, { Size = UDim2.new(0, 170, 0, 40), Position = UDim2.new(0, 14, 0, 96), Text = "", TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
	local filaRival = Instance.new("Frame"); filaRival.Size = UDim2.new(0, 400, 0, 92); filaRival.Position = UDim2.new(0.5, -200, 0, 70); filaRival.BackgroundTransparency = 1; filaRival.ZIndex = 23; filaRival.Parent = vDuelo.cuerpo
	local lfr = Instance.new("UIListLayout"); lfr.FillDirection = Enum.FillDirection.Horizontal; lfr.Padding = UDim.new(0, 10); lfr.HorizontalAlignment = Enum.HorizontalAlignment.Center; lfr.Parent = filaRival
	local puntos = Instance.new("Frame"); puntos.Size = UDim2.new(0, 170, 0, 30); puntos.Position = UDim2.new(1, -184, 0, 100); puntos.BackgroundTransparency = 1; puntos.ZIndex = 23; puntos.Parent = vDuelo.cuerpo
	local lpt = Instance.new("UIListLayout"); lpt.FillDirection = Enum.FillDirection.Horizontal; lpt.Padding = UDim.new(0, 6); lpt.HorizontalAlignment = Enum.HorizontalAlignment.Right; lpt.Parent = puntos
	-- arena
	local mesa = Instance.new("Frame"); mesa.Size = UDim2.new(1, -28, 0, 198); mesa.Position = UDim2.new(0, 14, 0, 168); mesa.BackgroundColor3 = Color3.fromRGB(40, 110, 70); mesa.ZIndex = 22; mesa.Parent = vDuelo.cuerpo; E.redondo(mesa, E.R.fila)
	local slotYo = Instance.new("Frame"); slotYo.Size = UDim2.new(0, 110, 0, 154); slotYo.Position = UDim2.new(0.5, -190, 0, 8); slotYo.BackgroundTransparency = 1; slotYo.ZIndex = 23; slotYo.Parent = mesa
	local slotEl = Instance.new("Frame"); slotEl.Size = UDim2.new(0, 110, 0, 154); slotEl.Position = UDim2.new(0.5, 80, 0, 8); slotEl.BackgroundTransparency = 1; slotEl.ZIndex = 23; slotEl.Parent = mesa
	local pYo = E.texto(mesa, { Size = UDim2.new(0, 240, 0, 22), Position = UDim2.new(0.5, -255, 0, 168), Text = "", TextColor3 = Color3.new(1, 1, 1), ZIndex = 23 }, "titulo")
	local pEl = E.texto(mesa, { Size = UDim2.new(0, 240, 0, 22), Position = UDim2.new(0.5, 15, 0, 168), Text = "", TextColor3 = Color3.new(1, 1, 1), ZIndex = 23 }, "titulo")
	E.texto(mesa, { Size = UDim2.new(0, 60, 0, 40), Position = UDim2.new(0.5, -30, 0, 64), Text = "VS", TextColor3 = C.oro, ZIndex = 23 }, "titulo")
	local lMsg = E.texto(vDuelo.cuerpo, { Size = UDim2.new(1, -200, 0, 28), Position = UDim2.new(0, 14, 0, 372), Text = "", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
	local mano = Instance.new("Frame"); mano.Size = UDim2.new(1, -200, 0, 172); mano.Position = UDim2.new(0, 14, 0, 404); mano.BackgroundTransparency = 1; mano.ZIndex = 23; mano.Parent = vDuelo.cuerpo
	local lm = Instance.new("UIListLayout"); lm.FillDirection = Enum.FillDirection.Horizontal; lm.Padding = UDim.new(0, 10); lm.HorizontalAlignment = Enum.HorizontalAlignment.Center; lm.Parent = mano
	local bRendirse = E.boton(vDuelo.cuerpo, "Rendirse", C.rojo, UDim2.new(0, 160, 0, 50), UDim2.new(1, -174, 1, -66), 23)
	local bSeguir = E.boton(vDuelo.cuerpo, "Continuar", C.verde, UDim2.new(0, 160, 0, 60), UDim2.new(1, -174, 1, -136), 23)
	bSeguir.Visible = false
	local dueloActivo = false
	local ultimaRonda = 0
	local animando = 0 -- turno de animación (para no encimar)
	local function reverso(padre, el, w, h, z)
		local f = Instance.new("Frame"); f.Size = UDim2.new(0, w, 0, h); f.BackgroundColor3 = C.marca; f.ZIndex = z; f.Parent = padre; E.redondo(f, 10); E.borde(f, C.oro, 2)
		E.texto(f, { Size = UDim2.new(1, 0, 0.5, 0), Position = UDim2.new(0, 0, 0.25, 0), Text = EMO[el] or "?", ZIndex = z + 1 }, "hud")
		return f
	end
	local function pop(obj, de, a, t, estilo)
		local sc = Instance.new("UIScale"); sc.Scale = de; sc.Parent = obj
		TweenService:Create(sc, TweenInfo.new(t or 0.25, estilo or Enum.EasingStyle.Back), { Scale = a }):Play()
		return sc
	end
	local function contar(lbl, prefijo, p)
		task.spawn(function()
			for i = 1, 10 do lbl.Text = string.format("%s⚡%d", prefijo, math.floor(p.total * i / 10)); task.wait(0.04) end
			lbl.Text = string.format("%s⚡%d%s", prefijo, p.total, p.vent > 0 and (" (+" .. p.vent .. " ventaja)") or "")
		end)
	end
	local estadoActual
	local function pintarMano(st)
		vaciar(mano)
		local lider = st.cartaLider
		for _, c in ipairs(st.mano) do
			local b = Instance.new("TextButton"); b.Size = UDim2.new(0, 98, 0, 172); b.BackgroundTransparency = 1; b.Text = ""; b.ZIndex = 24; b.Parent = mano
			local img = carta(b, c.clave, 98, 136, 24)
			local txt = "⚡" .. c.poder .. " " .. (EMO[c.el] or "")
			local color = c.usada and C.gris or C.marca
			local sub = c.fuerte and ("fuerte vs " .. (EMO[c.fuerte] or "")) or ""
			if lider and not c.usada then
				local r = Duelo.ronda(c.clave, lider.clave)
				if r.gana == "a" then sub = "✅ Le gana (" .. r.pa.total .. ")"; color = C.verdeSombra else sub = "❌ Pierde (" .. r.pa.total .. ")"; color = C.rojoSombra end
				if r.gana == "a" then E.borde(img, C.verde, 3) end
			end
			E.texto(b, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 0, 138), Text = txt, TextColor3 = color, ZIndex = 25 }, "titulo")
			E.texto(b, { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 156), Text = c.usada and "usada" or sub, TextColor3 = c.usada and C.gris or color, ZIndex = 25 }, "cuerpo")
			local bloqueada = c.usada or st.elegi or st.fin or (not st.soyLider and not lider)
			if bloqueada then apagar(img, c.usada and 0.75 or 0.3) end
			b.Activated:Connect(function() if not bloqueada then pedir("jugar", c.clave) end end)
		end
	end
	local function pintarRival(st)
		vaciar(filaRival)
		for _, c in ipairs(st.cartasRival or {}) do
			local cont = Instance.new("Frame"); cont.Size = UDim2.new(0, 64, 0, 90); cont.BackgroundTransparency = 1; cont.ZIndex = 23; cont.Parent = filaRival
			if c.enMesa then carta(cont, c.clave, 64, 90, 24)
			elseif c.usada and c.clave then local im = carta(cont, c.clave, 64, 90, 24); apagar(im, 0.6)
			else reverso(cont, c.el, 64, 90, 24) end
		end
		lRival.Text = "Mano de " .. st.rival .. ": boca abajo, pero ves su elemento"
		vaciar(puntos)
		for i = 1, 5 do
			local r = st.historial and st.historial[i]
			local d = Instance.new("TextLabel"); d.Size = UDim2.new(0, 26, 0, 26); d.ZIndex = 24; d.Font = Enum.Font.FredokaOne; d.TextScaled = true; d.TextColor3 = Color3.new(1, 1, 1); d.Parent = puntos; E.redondo(d, 13)
			d.BackgroundColor3 = r == "gane" and C.verde or r == "perdi" and C.rojo or r == "empate" and C.gris or C.fila
			d.Text = r == "gane" and "✓" or r == "perdi" and "✗" or r == "empate" and "=" or tostring(i)
		end
	end
	local function mostrarLider(st)
		vaciar(slotYo); vaciar(slotEl); pYo.Text = ""; pEl.Text = ""
		if st.cartaLider then
			local im = carta(slotEl, st.cartaLider.clave, 110, 154, 24); pop(im, 0.3, 1)
			pEl.Text = string.format("⚡%d %s", st.cartaLider.poder, EMO[st.cartaLider.el] or "")
			lMsg.Text = st.rival .. " juega primero. Responde: las cartas con ✅ le ganan"; lMsg.TextColor3 = C.tinta
		elseif st.soyLider then
			lMsg.Text = "Tú juegas primero esta ronda: tu rival verá tu carta y responderá"; lMsg.TextColor3 = C.tinta
			reverso(slotEl, nil, 110, 154, 24).BackgroundTransparency = 0.5
		else
			lMsg.Text = "Esperando a que " .. st.rival .. " ponga su carta…"; lMsg.TextColor3 = C.tinta2
		end
	end
	local function pintarDuelo(st)
		estadoActual = st
		vDuelo.titulo.Text = (st.titulo or (st.practica and "Práctica" or "Duelo")) .. " vs " .. st.rival
		lScore.Text = string.format("Tú %d  –  %d %s · ronda %d de 5", st.yo or 0, st.el or 0, st.rival, math.min(5, (st.ronda or 0) + (st.fin and 0 or 1)))
		pintarRival(st)
		if st.ultima and st.ronda ~= ultimaRonda then
			-- revelado de la ronda: tu carta, luego la del rival boca abajo que se voltea, y los poderes
			ultimaRonda = st.ronda
			animando += 1
			local turno = animando
			local u = st.ultima
			vaciar(slotYo); vaciar(slotEl); pYo.Text = ""; pEl.Text = ""
			local im = carta(slotYo, u.mia.clave, 110, 154, 24); pop(im, 0.4, 1)
			local atras = reverso(slotEl, u.suya.el, 110, 154, 24)
			lMsg.Text = "¡Cartas en la mesa!"; lMsg.TextColor3 = C.tinta
			vaciar(mano)
			task.delay(0.55, function()
				if turno ~= animando then return end
				pop(atras, 1, 0, 0.15, Enum.EasingStyle.Quad)
				task.wait(0.16); atras:Destroy()
				local im2 = carta(slotEl, u.suya.clave, 110, 154, 24); pop(im2, 0, 1, 0.3)
				contar(pYo, "", u.pm); contar(pEl, "", u.ps)
				task.wait(0.6)
				if turno ~= animando then return end
				local res = u.resultado
				lMsg.Text = (res == "gane" and "🎉 ¡Ganaste la ronda!" or res == "perdi" and "Perdiste la ronda" or "Empate exacto") .. (u.desempate and (" (desempate por " .. u.desempate .. ")") or "")
					.. ((u.pm.vent > 0 and " · tu elemento tuvo ventaja") or (u.ps.vent > 0 and " · su elemento tuvo ventaja") or "")
				lMsg.TextColor3 = res == "gane" and C.verdeSombra or res == "perdi" and C.rojoSombra or C.tinta
				local est = estadoActual
				if est and not est.fin then
					task.wait(1.4)
					if turno ~= animando then return end
					mostrarLider(estadoActual); pintarMano(estadoActual)
				elseif est and est.fin then
					pintarMano(est)
				end
			end)
		elseif animando == 0 or not st.ultima then
			if not st.ultima then ultimaRonda = 0 end
			mostrarLider(st); pintarMano(st)
		else
			-- llegó un estado nuevo sin ronda nueva (por ejemplo el rival ya puso su carta): se refresca al terminar la animación
			if not st.fin then mostrarLider(st); pintarMano(st) end
		end
		if st.elegi and not st.fin and not st.ultima then lMsg.Text = "Esperando la carta de " .. st.rival .. "…"; lMsg.TextColor3 = C.tinta2 end
		if st.fin then
			dueloActivo = false
			local f = st.fin
			task.delay(st.ultima and 1.3 or 0, function()
				lMsg.Text = (f.gano and "🏆 ¡Ganaste el duelo!" or f.empate and "🤝 Empate" or "Perdiste el duelo") .. (f.motivo and (" · " .. f.motivo) or "") .. (f.xp > 0 and (" · +" .. f.xp .. " XP") or "")
					.. (f.caraCara and string.format("  ·  Cara a cara: tú %d – %d %s", f.caraCara.yo, f.caraCara.el, f.caraCara.nombre or "") or "")
				lMsg.TextColor3 = f.gano and C.verdeSombra or C.rojoSombra
			end)
			bRendirse.Visible = false; bSeguir.Visible = true
			if f.perfil then pintarPerfil(f.perfil) end
		else
			dueloActivo = true
			bRendirse.Visible = true; bSeguir.Visible = false
		end
		if not vDuelo.visible() then vDuelo.abrir() end
	end
	bRendirse.Activated:Connect(function() pedir("rendirse") end)
	bSeguir.Activated:Connect(function() vDuelo.cerrar() end)
	vDuelo.alCerrar = function() if dueloActivo then dueloActivo = false; pedir("rendirse") end; ultimaRonda = 0; animando = 0 end

	-- ===================== Armar mazo =====================
	local vMazo = E.ventana(gui, "Armar mazo", "duelo", 820, 560, C.naranja)
	E.texto(vMazo.cuerpo, { Size = UDim2.new(1, -28, 0, 40), Position = UDim2.new(0, 14, 0, 38), TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23,
		Text = "Elige 5 criaturas distintas. Gana la carta con más poder (ataque + mitad de la defensa) y la que tiene ventaja de elemento suma +25. Conviene mezclar elementos para poder responderle a todo. " .. LEYENDA }, "cuerpo")
	local selFila = Instance.new("Frame"); selFila.Size = UDim2.new(1, -330, 0, 104); selFila.Position = UDim2.new(0, 14, 0, 84); selFila.BackgroundColor3 = C.fila; selFila.ZIndex = 22; selFila.Parent = vMazo.cuerpo; E.redondo(selFila, 12)
	local lsf = Instance.new("UIListLayout"); lsf.FillDirection = Enum.FillDirection.Horizontal; lsf.Padding = UDim.new(0, 8); lsf.VerticalAlignment = Enum.VerticalAlignment.Center; lsf.Parent = selFila
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 8); pad.Parent = selFila
	local lCubre = E.texto(vMazo.cuerpo, { Size = UDim2.new(0, 300, 0, 40), Position = UDim2.new(1, -314, 0, 84), Text = "", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
	local bGuardarM = E.boton(vMazo.cuerpo, "Guardar mazo", C.verde, UDim2.new(0, 145, 0, 50), UDim2.new(1, -314, 0, 136), 23)
	local bAuto = E.boton(vMazo.cuerpo, "Automático", C.gris, UDim2.new(0, 145, 0, 50), UDim2.new(1, -160, 0, 136), 23)
	local rejillaM = scroll(vMazo.cuerpo, UDim2.new(1, -28, 1, -210), UDim2.new(0, 14, 0, 198), true, UDim2.new(0, 84, 0, 140))
	local elegidas, todas = {}, {}
	local function pintarMazo()
		vaciar(selFila); vaciar(rejillaM)
		local cubre = {}
		for _, k in ipairs(elegidas) do
			local f = Instance.new("Frame"); f.Size = UDim2.new(0, 64, 0, 90); f.BackgroundTransparency = 1; f.ZIndex = 23; f.Parent = selFila
			carta(f, k, 64, 90, 24)
			for _, c in ipairs(todas) do if c.clave == k then cubre[c.el] = true end end
		end
		for _ = #elegidas + 1, 5 do local f = Instance.new("Frame"); f.Size = UDim2.new(0, 64, 0, 90); f.BackgroundColor3 = C.gris; f.BackgroundTransparency = 0.5; f.ZIndex = 23; f.Parent = selFila; E.redondo(f, 8) end
		local els = {}
		for el in pairs(cubre) do table.insert(els, EMO[el]) end
		lCubre.Text = string.format("%d/5 elegidas · elementos: %s", #elegidas, #els > 0 and table.concat(els, " ") or "—")
		for i, c in ipairs(todas) do
			local idx = table.find(elegidas, c.clave)
			local b = Instance.new("TextButton"); b.Text = ""; b.BackgroundColor3 = idx and C.verde or C.fila; b.LayoutOrder = i; b.ZIndex = 23; b.Parent = rejillaM; E.redondo(b, 10)
			local im = carta(b, c.clave, 76, 106, 24); im.Position = UDim2.new(0, 4, 0, 4)
			E.texto(b, { Size = UDim2.new(1, -4, 0, 24), Position = UDim2.new(0, 2, 0, 112), Text = "⚡" .. c.poder .. " " .. (EMO[c.el] or ""), TextColor3 = idx and Color3.new(1, 1, 1) or C.tinta, ZIndex = 25 }, "titulo")
			b.Activated:Connect(function()
				if idx then table.remove(elegidas, idx) elseif #elegidas < 5 then table.insert(elegidas, c.clave) else ui.aviso("Ya tienes 5: quita una para cambiarla", "error") end
				pintarMazo()
			end)
		end
	end
	local function abrirMazo()
		local r = pedir("misCartas"); if not r then return end
		todas = r.cartas or {}
		elegidas = r.elegido and table.clone(r.mazo) or {}
		pintarMazo(); vMazo.abrir()
	end
	bArmar.Activated:Connect(function() vCalle.cerrar(); abrirMazo() end)
	bGuardarM.Activated:Connect(function()
		if #elegidas ~= 5 then ui.aviso("Elige 5 criaturas", "error") return end
		local r = pedir("guardarMazo", elegidas); if r and r.ok then vMazo.cerrar() end
	end)
	bAuto.Activated:Connect(function() local r = pedir("guardarMazo", {}); if r and r.ok then vMazo.cerrar() end end)
	api.armarMazo = abrirMazo

	-- ===================== Tienda que visitas: mesa y vitrina =====================
	local vVisita = E.ventana(gui, "Tienda", "tienda", 600, 470, C.verde)
	local lVis = scroll(vVisita.cuerpo, UDim2.new(1, -28, 1, -58), UDim2.new(0, 14, 0, 44))
	local function pintarVisita(v)
		vVisita.titulo.Text = "Tienda de " .. v.nombre
		vaciar(lVis)
		local n = 0
		local function titulo(t) n += 1; E.texto(lVis, { Size = UDim2.new(1, 0, 0, 24), Text = t, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = n, ZIndex = 23 }, "titulo") end
		titulo("🃏 En venta en su mesa")
		if #v.mesa == 0 then n += 1; E.texto(lVis, { Size = UDim2.new(1, 0, 0, 18), Text = "Su mesa está vacía", TextColor3 = C.tinta2, LayoutOrder = n, ZIndex = 23 }, "cuerpo") end
		for _, c in ipairs(v.mesa) do
			n += 1
			local f = E.fila(lVis, 92, 22); f.LayoutOrder = n
			local img = carta(f, c.clave, 56, 78, 23); img.Position = UDim2.new(0, 10, 0.5, -39)
			E.texto(f, { Size = UDim2.new(1, -260, 0, 24), Position = UDim2.new(0, 78, 0, 18), Text = c.nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(f, { Size = UDim2.new(1, -260, 0, 18), Position = UDim2.new(0, 78, 0, 48), Text = string.format("%s · vale $%s", c.rareza, fmt(c.valor)), TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			local b = E.boton(f, "Comprar $" .. fmt(c.precio), C.verde, UDim2.new(0, 160, 0, 52), UDim2.new(1, -170, 0.5, -28), 23)
			b.Activated:Connect(function()
				local r = pedir("comprar", v.dueno, { i = c.i, clave = c.clave })
				if r and r.visita then pintarVisita(r.visita) end
			end)
		end
		titulo("🏅 Su vitrina")
		if #v.vitrina == 0 then n += 1; E.texto(lVis, { Size = UDim2.new(1, 0, 0, 18), Text = "Todavía no tiene cartas gradeadas", TextColor3 = C.tinta2, LayoutOrder = n, ZIndex = 23 }, "cuerpo") end
		for _, c in ipairs(v.vitrina) do
			n += 1
			local f = E.fila(lVis, 92, 22); f.LayoutOrder = n
			local img = carta(f, c.clave, 56, 78, 23); img.Position = UDim2.new(0, 10, 0.5, -39); E.borde(img, Grados.color(c.nota), 4)
			E.texto(f, { Size = UDim2.new(1, -100, 0, 24), Position = UDim2.new(0, 78, 0, 18), Text = c.nombre .. "  " .. c.nota .. "/10", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(f, { Size = UDim2.new(1, -100, 0, 18), Position = UDim2.new(0, 78, 0, 48), Text = "Vale $" .. fmt(c.valor), TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
		end
		if not vVisita.visible() then vVisita.abrir() end
	end

	-- ===================== Eventos del servidor =====================
	Remotos.CalleEv.OnClientEvent:Connect(function(que, a, b)
		if que == "invitacion" then
			invActual = a
			local QUE = { duelo = "un ⚔️ duelo", intercambio = "🔁 intercambiar cartas", venta = "💰 comprarle cartas (él pone el precio)", ayudante = "🤝 ser su ayudante en su tienda (cargar cajas, acomodar y cobrar)" }
			lInv.Text = string.format("%s te invita a %s", a.nombre, QUE[a.tipo] or "jugar")
			contInv.Visible = true
			local esta = a
			task.delay(a.seg or 30, function() if invActual == esta then cerrarInv() end end)
		elseif que == "trato" then
			pintarTrato(a, b)
		elseif que == "tratoFin" then
			tratoAbierto = false
			vTrato.cerrar()
			if a then ui.aviso(a, (string.find(a, "hecho") or string.find(a, "Vendiste") or string.find(a, "Compraste")) and "bien" or "error") end
			if b then pintarPerfil(b) end
		elseif que == "duelo" then
			pintarDuelo(a)
		elseif que == "visita" then
			pintarVisita(a)
		end
	end)

	return api
end

return Calle
