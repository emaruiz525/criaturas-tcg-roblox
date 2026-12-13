--!nocheck
-- Ventanas de la entrega 5 con la guía de diseño: Misiones, Logros, Construir (decoración y empleado),
-- Recompensas diarias y la celebración al subir de nivel.
local TweenService = game:GetService("TweenService")
local Paneles = {}

local function fmt(v) v = math.floor(v * 100 + 0.5) / 100; if math.abs(v - math.floor(v)) < 0.001 then return tostring(math.floor(v)) end return string.format("%.2f", v) end

function Paneles.iniciar(gui, Remotos, ui, pintarPerfil, abrirAlbum)
	local E = require(script.Parent:WaitForChild("Estilo"))
	local C = E.C
	local api = {}
	local ocupado = false

	local function pedir(accion, a)
		if ocupado then return nil end
		ocupado = true
		-- si el servidor falla, no se queda «ocupado» para siempre (antes las ventanas dejaban de abrir)
		local bien, r = pcall(function() return Remotos.Progreso:InvokeServer(accion, a) end)
		ocupado = false
		if not bien then ui.aviso("⚠️ Algo falló, intenta otra vez", "error"); warn("[Progreso] " .. tostring(r)); return nil end
		if r and r.perfil then pintarPerfil(r.perfil) end
		if r and r.ok == false and r.error then ui.aviso("⚠️ " .. r.error, "error") end
		if r and r.msg then ui.aviso(r.msg, "bien") end
		return r
	end
	local function lista(v)
		local s = Instance.new("ScrollingFrame"); s.Size = UDim2.new(1, -28, 1, -58); s.Position = UDim2.new(0, 14, 0, 44); s.BackgroundTransparency = 1; s.BorderSizePixel = 0
		s.ScrollBarThickness = 6; s.AutomaticCanvasSize = Enum.AutomaticSize.Y; s.CanvasSize = UDim2.new(); s.ZIndex = 22; s.Parent = v.cuerpo
		local l = Instance.new("UIListLayout"); l.Padding = UDim.new(0, 8); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Parent = s
		return s
	end
	local function vaciar(s) for _, h in ipairs(s:GetChildren()) do if h:IsA("GuiObject") then h:Destroy() end end end

	-- ===== Misiones del día =====
	local vMis = E.ventana(gui, "Misiones del día", "misiones", 500, 400, C.azul)
	local lMis = lista(vMis)
	local function pintarMisiones(r)
		vaciar(lMis)
		local sub = E.texto(lMis, { Size = UDim2.new(1, 0, 0, 20), Text = string.format("Cada misión: +$%s y +%d XP · las 3: ¡un sobre de regalo!", fmt(r.premioMision.dinero), r.premioMision.xp), TextColor3 = C.tinta2, LayoutOrder = 0, ZIndex = 23 }, "cuerpo")
		for i, m in ipairs(r.misiones or {}) do
			local f = E.fila(lMis, 78, 22, m.cobrada and C.filaVerde or nil); f.LayoutOrder = i
			E.texto(f, { Size = UDim2.new(1, -170, 0, 24), Position = UDim2.new(0, 14, 0, 10), Text = m.txt, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			local poner = E.barra(f, UDim2.new(1, -190, 0, 14), UDim2.new(0, 14, 0, 46), m.hecha and C.verde or C.azul, 23)
			poner(m.valor / math.max(1, m.meta))
			E.texto(f, { Size = UDim2.new(0, 70, 0, 16), Position = UDim2.new(1, -172, 0, 45), Text = string.format("%s/%s", fmt(m.valor), fmt(m.meta)), TextColor3 = C.tinta2, ZIndex = 23 }, "cuerpo")
			if m.cobrada then
				E.texto(f, { Size = UDim2.new(0, 130, 0, 30), Position = UDim2.new(1, -140, 0.5, -15), Text = "✓ Cobrada", TextColor3 = C.verdeSombra, ZIndex = 23 }, "titulo")
			else
				local b = E.boton(f, m.hecha and "Cobrar" or "En curso", m.hecha and C.verde or C.gris, UDim2.new(0, 120, 0, 50), UDim2.new(1, -130, 0.5, -26), 23)
				b.Activated:Connect(function() if not m.hecha then return end local nr = pedir("cobrarMision", i); if nr then pintarMisiones(nr) end end)
			end
		end
		if r.bono then E.texto(lMis, { Size = UDim2.new(1, 0, 0, 24), Text = "🎁 ¡Ya ganaste el sobre de regalo de hoy! Ábrelo en Sobres", TextColor3 = C.verdeSombra, LayoutOrder = 9, ZIndex = 23 }, "titulo") end
		if r.faltaMisiones then
			local h, m = math.floor(r.faltaMisiones / 3600), math.floor((r.faltaMisiones % 3600) / 60)
			E.texto(lMis, { Size = UDim2.new(1, 0, 0, 20), Text = string.format("🕕 Misiones nuevas en %dh %02dm (cambian todos los días a las 6 PM hora de México)", h, m), TextColor3 = C.tinta2, LayoutOrder = 10, ZIndex = 23 }, "cuerpo")
		end
	end
	function api.misiones()
		if vMis.visible() then vMis.cerrar() return end
		local r = pedir("ver"); if not r then return end
		pintarMisiones(r); vMis.abrir()
	end

	-- ===== Logros (bronce, plata y oro) =====
	local vLog = E.ventana(gui, "Logros", "logros", 520, 420, C.oro)
	local lLog = lista(vLog)
	local MED = { Bronce = Color3.fromRGB(205, 127, 50), Plata = Color3.fromRGB(170, 175, 190), Oro = Color3.fromRGB(255, 196, 46) }
	local function pintarLogros(r)
		vaciar(lLog)
		for i, L in ipairs(r.logros or {}) do
			local listo = L.alcanzados > L.cobrados
			local completo = L.cobrados >= 3
			local f = E.fila(lLog, 74, 22, listo and C.filaVerde or nil); f.LayoutOrder = i
			local med = Instance.new("Frame"); med.Size = UDim2.new(0, 46, 0, 46); med.Position = UDim2.new(0, 12, 0.5, -23); med.BackgroundColor3 = MED[L.medalla] or C.gris; med.ZIndex = 23; med.Parent = f
			E.redondo(med, 23); E.borde(med, Color3.new(1, 1, 1), 3)
			E.texto(med, { Size = UDim2.new(1, -10, 1, -10), Position = UDim2.new(0, 5, 0, 5), Text = completo and "★" or tostring(L.cobrados + 1), ZIndex = 24 }, "hud")
			E.texto(f, { Size = UDim2.new(1, -210, 0, 24), Position = UDim2.new(0, 68, 0, 8), Text = L.tit .. (completo and "" or (" · " .. L.medalla)), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(f, { Size = UDim2.new(1, -210, 0, 18), Position = UDim2.new(0, 68, 0, 34), Text = completo and "¡Completaste el oro!" or string.format("%s · %s/%s", L.txt, fmt(math.min(L.valor, L.meta)), fmt(L.meta)), TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			if not completo then
				local poner = E.barra(f, UDim2.new(1, -210, 0, 8), UDim2.new(0, 68, 0, 56), listo and C.verde or C.oro, 23)
				poner(L.valor / math.max(1, L.meta))
				local b = E.boton(f, listo and ("Cobrar $" .. fmt(L.premio)) or ("$" .. fmt(L.premio)), listo and C.verde or C.gris, UDim2.new(0, 124, 0, 50), UDim2.new(1, -134, 0.5, -26), 23)
				b.Activated:Connect(function() if not listo then return end local nr = pedir("cobrarLogro", L.id); if nr then pintarLogros(nr) end end)
			end
		end
	end
	function api.logros()
		if vLog.visible() then vLog.cerrar() return end
		local r = pedir("ver"); if not r then return end
		pintarLogros(r); vLog.abrir()
	end

	-- ===== Personal: empleados (se abre desde 🏪 Tienda) =====
	local vPer = E.ventana(gui, "Personal", "empleado", 540, 430, C.azul)
	local lPer = lista(vPer)
	local function pintarPersonal(r)
		vaciar(lPer)
		local nivel = (r.perfil and r.perfil.nivel) or 1
		E.texto(lPer, { Size = UDim2.new(1, 0, 0, 22), Text = "👥 Cada empleado es mejor para algo · se pueden tener varios", TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, ZIndex = 23 }, "titulo")
		for k, e in ipairs(r.empleados or {}) do
			local f = E.fila(lPer, 84, 22, e.tiene and C.filaVerde or nil); f.LayoutOrder = 1 + k
			local ic = E.icono(f, "empleado", UDim2.new(0, 56, 0, 56), 23); ic.Position = UDim2.new(0, 8, 0.5, -28)
			E.texto(f, { Size = UDim2.new(1, -220, 0, 24), Position = UDim2.new(0, 72, 0, 8), Text = (e.genero == "mujer" and "👩 " or "👨 ") .. e.nombre .. string.format("  ·  $%d al día", e.sueldo), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(f, { Size = UDim2.new(1, -220, 0, 40), Position = UDim2.new(0, 72, 0, 34), Text = e.txt, TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 23 }, "cuerpo")
			if nivel < e.nivel then
				E.texto(f, { Size = UDim2.new(0, 130, 0, 26), Position = UDim2.new(1, -138, 0.5, -13), Text = "🔒 Nivel " .. e.nivel, TextColor3 = C.tinta2, ZIndex = 23 }, "titulo")
			else
				local b = E.boton(f, e.tiene and "Despedir" or "Contratar", e.tiene and C.rojo or C.verde, UDim2.new(0, 130, 0, 50), UDim2.new(1, -140, 0.5, -26), 23)
				b.Activated:Connect(function() local nr = pedir("empleado", { id = e.id, si = not e.tiene }); if nr then pintarPersonal(nr) end end)
			end
		end
	end
	function api.personal()
		if vPer.visible() then vPer.cerrar() return end
		local r = pedir("ver"); if not r then return end
		pintarPersonal(r); vPer.abrir()
	end

	-- ===== Construir: ampliación, muebles y decoración =====
	local vCon = E.ventana(gui, "Construir", "construir", 560, 460, C.morado)
	local lCon = lista(vCon)
	local function pintarConstruir(r)
		vaciar(lCon)
		local nivel = (r.perfil and r.perfil.nivel) or 1
		local orden = 0
		local function o() orden += 1; return orden end
		local function titulo(t) E.texto(lCon, { Size = UDim2.new(1, 0, 0, 24), Text = t, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = o(), ZIndex = 23 }, "titulo") end
		local function filaCompra(nombre, desc, costo, tiene, nivelReq, bloqueo, accion, id)
			local g = E.fila(lCon, 70, 22, tiene and C.filaVerde or nil); g.LayoutOrder = o()
			E.texto(g, { Size = UDim2.new(1, -170, 0, 24), Position = UDim2.new(0, 14, 0, 8), Text = nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(g, { Size = UDim2.new(1, -170, 0, 30), Position = UDim2.new(0, 14, 0, 34), Text = desc, TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 23 }, "cuerpo")
			if tiene then
				E.texto(g, { Size = UDim2.new(0, 130, 0, 26), Position = UDim2.new(1, -140, 0.5, -13), Text = "✓ Ya lo tienes", TextColor3 = C.verdeSombra, ZIndex = 23 }, "titulo")
			elseif nivel < nivelReq then
				E.texto(g, { Size = UDim2.new(0, 130, 0, 26), Position = UDim2.new(1, -140, 0.5, -13), Text = "🔒 Nivel " .. nivelReq, TextColor3 = C.tinta2, ZIndex = 23 }, "titulo")
			elseif bloqueo then
				E.texto(g, { Size = UDim2.new(0, 140, 0, 40), Position = UDim2.new(1, -148, 0.5, -20), Text = bloqueo, TextWrapped = true, TextColor3 = C.tinta2, ZIndex = 23 }, "cuerpo")
			else
				local b = E.boton(g, "$" .. fmt(costo), C.verde, UDim2.new(0, 120, 0, 48), UDim2.new(1, -130, 0.5, -25), 23)
				b.Activated:Connect(function() local nr = pedir(accion, id); if nr then pintarConstruir(nr) end end)
			end
		end
		-- Ampliación
		titulo("🏗️ Ampliación del local")
		local A = r.ampliacion
		if A then filaCompra("🎲 " .. A.nombre, A.desc, A.costo, A.tiene, A.nivel, nil, "comprarLocal", A.id) end
		-- Muebles de la sala
		titulo(string.format("🪑 Muebles de la Sala de juego · tarifa de mesa: $%d por jugador", r.tarifaMesa or 0))
		for _, mb in ipairs(r.muebles or {}) do
			local bloqueo = (not (A and A.tiene)) and "Necesita la Sala de juego" or (mb.requiere and ("Antes: " .. mb.requiere)) or nil
			filaCompra((mb.tipo == "mesa" and "🎲 " or "🗄️ ") .. mb.nombre, mb.desc, mb.costo, mb.tiene, mb.nivel, bloqueo, "comprarLocal", mb.id)
		end
		titulo(string.format("🌿 Decoración · ambiente %d (más ambiente = más clientes y más paciencia)", r.ambiente or 0))
		orden += 1
		local base = orden
		-- Decoración
		for i, d in ipairs(r.decor or {}) do
			local g = E.fila(lCon, 66, 22, d.tiene and C.filaVerde or nil); g.LayoutOrder = base + i
			E.texto(g, { Size = UDim2.new(1, -170, 0, 24), Position = UDim2.new(0, 14, 0, 8), Text = d.nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(g, { Size = UDim2.new(1, -170, 0, 18), Position = UDim2.new(0, 14, 0, 36), Text = d.desc .. " · ambiente +" .. d.amb, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			if d.tiene then
				E.texto(g, { Size = UDim2.new(0, 130, 0, 26), Position = UDim2.new(1, -140, 0.5, -13), Text = "✓ Puesto", TextColor3 = C.verdeSombra, ZIndex = 23 }, "titulo")
			elseif nivel < d.nivel then
				E.texto(g, { Size = UDim2.new(0, 130, 0, 26), Position = UDim2.new(1, -140, 0.5, -13), Text = "🔒 Nivel " .. d.nivel, TextColor3 = C.tinta2, ZIndex = 23 }, "titulo")
			else
				local b = E.boton(g, "$" .. fmt(d.costo), C.verde, UDim2.new(0, 120, 0, 48), UDim2.new(1, -130, 0.5, -25), 23)
				b.Activated:Connect(function() local nr = pedir("comprarDecor", d.id); if nr then pintarConstruir(nr) end end)
			end
		end
	end
	function api.construir()
		if vCon.visible() then vCon.cerrar() return end
		local r = pedir("ver"); if not r then return end
		pintarConstruir(r); vCon.abrir()
	end

	-- ===== Reseñas: qué dicen los clientes y qué mejorar =====
	local vRes = E.ventana(gui, "Calificación de la tienda", "logros", 600, 470, C.oro)
	local lRes = lista(vRes)
	local function estrellas(n) return string.rep("★", n) .. string.rep("☆", 5 - n) end
	local function pintarResenas(v)
		vaciar(lRes)
		local orden = 0
		local function o() orden += 1; return orden end
		local cab = E.fila(lRes, 70, 22); cab.LayoutOrder = o()
		E.texto(cab, { Size = UDim2.new(0, 110, 0, 50), Position = UDim2.new(0, 14, 0.5, -25), Text = v.calificacion and string.format("%.1f", v.calificacion) or "—", ZIndex = 23 }, "titulo")
		E.texto(cab, { Size = UDim2.new(1, -150, 0, 26), Position = UDim2.new(0, 130, 0, 8), Text = v.calificacion and estrellas(math.floor(v.calificacion + 0.5)) or "Aún sin reseñas", TextColor3 = C.oro, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
		E.texto(cab, { Size = UDim2.new(1, -150, 0, 20), Position = UDim2.new(0, 130, 0, 38), Text = string.format("Promedio de las últimas %d reseñas", v.n or 0), TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
		if #(v.conteo or {}) > 0 then
			E.texto(lRes, { Size = UDim2.new(1, 0, 0, 24), Text = "📊 Qué dicen y qué hacer", TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = o(), ZIndex = 23 }, "titulo")
			for _, c in ipairs(v.conteo) do
				local malo = c.estrellas <= 2
				local f = E.fila(lRes, 66, 22, malo and Color3.fromRGB(253, 232, 236) or C.filaVerde); f.LayoutOrder = o()
				E.texto(f, { Size = UDim2.new(1, -90, 0, 24), Position = UDim2.new(0, 14, 0, 6), Text = string.format("%s  «%s»", estrellas(c.estrellas), c.txt), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
				E.texto(f, { Size = UDim2.new(1, -90, 0, 30), Position = UDim2.new(0, 14, 0, 32), Text = (malo and "💡 " or "👍 ") .. (c.consejo or ""), TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 23 }, "cuerpo")
				E.texto(f, { Size = UDim2.new(0, 70, 0, 30), Position = UDim2.new(1, -80, 0.5, -15), Text = "×" .. c.n, TextColor3 = malo and C.rojoSombra or C.verdeSombra, ZIndex = 23 }, "titulo")
			end
		end
		if #(v.recientes or {}) > 0 then
			E.texto(lRes, { Size = UDim2.new(1, 0, 0, 24), Text = "🗨️ Reseñas recientes", TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = o(), ZIndex = 23 }, "titulo")
			for _, r in ipairs(v.recientes) do
				local f = E.fila(lRes, 44, 22); f.LayoutOrder = o()
				E.texto(f, { Size = UDim2.new(0, 110, 0, 22), Position = UDim2.new(0, 12, 0.5, -11), Text = estrellas(r.estrellas), TextColor3 = C.oro, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
				E.texto(f, { Size = UDim2.new(1, -140, 0, 22), Position = UDim2.new(0, 128, 0.5, -11), Text = r.nombre .. ": «" .. r.txt .. "»", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			end
		end
	end
	function api.resenas()
		if vRes.visible() then vRes.cerrar() return end
		local r = pedir("resenas"); if not r or not r.resenas then return end
		pintarResenas(r.resenas); vRes.abrir()
	end

	-- ===== Recompensas diarias (7 días, como My Trading Card Shop) =====
	local vRacha = E.ventana(gui, "Recompensas diarias", "regalo", 640, 330, C.naranja)
	local function pintarRacha(r)
		vaciar(vRacha.cuerpo)
		local fila = Instance.new("Frame"); fila.Size = UDim2.new(1, -28, 0, 190); fila.Position = UDim2.new(0, 14, 0, 44); fila.BackgroundTransparency = 1; fila.ZIndex = 22; fila.Parent = vRacha.cuerpo
		local l = Instance.new("UIListLayout"); l.FillDirection = Enum.FillDirection.Horizontal; l.Padding = UDim.new(0, 6); l.HorizontalAlignment = Enum.HorizontalAlignment.Center; l.Parent = fila
		local hoy = ((math.max(1, r.racha.dias) - 1) % 7) + 1
		for d = 1, 7 do
			local pr = r.racha.premios[d]
			local pasado = d < hoy or (d == hoy and r.racha.cobrado)
			local esHoy = d == hoy and not r.racha.cobrado
			local col = Instance.new("Frame"); col.Size = UDim2.new(0, 80, 1, 0); col.BackgroundColor3 = esHoy and C.filaVerde or C.fila; col.ZIndex = 22; col.Parent = fila
			E.redondo(col, 14); if esHoy then E.borde(col, C.verde, 3) end
			local cab = Instance.new("Frame"); cab.Size = UDim2.new(1, 0, 0, 32); cab.BackgroundColor3 = d == 7 and C.morado or (esHoy and C.verde or C.gris); cab.ZIndex = 23; cab.Parent = col; E.redondo(cab, 14)
			E.texto(cab, { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.new(0, 4, 0, 4), Text = "DÍA " .. d, ZIndex = 24 }, "hud")
			local ic = E.icono(col, (pr.origen or pr.premium) and "sobres" or "dinero", UDim2.new(0, 58, 0, 58), 23); ic.Position = UDim2.new(0.5, -29, 0, 44)
			E.texto(col, { Size = UDim2.new(1, -8, 0, 44), Position = UDim2.new(0, 4, 0, 110), Text = pr.txt, TextWrapped = true, ZIndex = 23 }, "titulo")
			if pasado then
				local ok = E.texto(col, { Size = UDim2.new(0, 50, 0, 50), Position = UDim2.new(0.5, -25, 0, 48), Text = "✓", TextColor3 = C.verde, ZIndex = 26 }, "titulo")
				ic.Visible = false; ok.Visible = true
			end
		end
		local msg = E.texto(vRacha.cuerpo, { Size = UDim2.new(1, -40, 0, 20), Position = UDim2.new(0, 20, 0, 244), ZIndex = 22, TextColor3 = C.tinta2,
			Text = r.racha.cobrado and "Ya cobraste la de hoy. Vuelve mañana para no perder la racha" or string.format("Llevas %d día%s seguido%s. ¡Si faltas un día vuelves al día 1!", r.racha.dias, r.racha.dias == 1 and "" or "s", r.racha.dias == 1 and "" or "s") }, "cuerpo")
		local b = E.boton(vRacha.cuerpo, r.racha.cobrado and "De acuerdo" or "¡Cobrar!", r.racha.cobrado and C.azul or C.verde, UDim2.new(0, 220, 0, 56), UDim2.new(0.5, -110, 1, -66), 24)
		b.Activated:Connect(function()
			if r.racha.cobrado then vRacha.cerrar() return end
			local nr = pedir("cobrarRacha"); if nr then pintarRacha(nr) end
		end)
	end
	function api.racha()
		local r = pedir("ver"); if not r then return end
		pintarRacha(r); vRacha.abrir()
	end

	-- ===== ¡Subiste de nivel! (con confeti) =====
	local vNivel = E.ventana(gui, "¡Subiste de nivel!", "nivel", 440, 320, C.azul)
	function api.subioNivel(nivel, premio, desbloqueo)
		vaciar(vNivel.cuerpo)
		E.texto(vNivel.cuerpo, { Size = UDim2.new(1, 0, 0, 80), Position = UDim2.new(0, 0, 0, 40), Text = "Nivel " .. nivel, TextColor3 = C.azul, ZIndex = 23 }, "titulo")
		E.texto(vNivel.cuerpo, { Size = UDim2.new(1, -40, 0, 28), Position = UDim2.new(0, 20, 0, 126), Text = string.format("Premio: $%s y 1 sobre Origen de regalo 🎁", fmt(premio)), ZIndex = 23 }, "titulo")
		if desbloqueo then E.texto(vNivel.cuerpo, { Size = UDim2.new(1, -40, 0, 44), Position = UDim2.new(0, 20, 0, 160), Text = "🔓 " .. desbloqueo, TextWrapped = true, TextColor3 = C.verdeSombra, ZIndex = 23 }, "cuerpo") end
		local b = E.boton(vNivel.cuerpo, "¡Genial!", C.verde, UDim2.new(0, 200, 0, 56), UDim2.new(0.5, -100, 1, -68), 24)
		b.Activated:Connect(vNivel.cerrar)
		vNivel.abrir()
		-- confeti
		local cols = { C.rojo, C.oro, C.verde, C.azul, C.morado, C.naranja }
		for i = 1, 70 do
			local c = Instance.new("Frame"); c.AnchorPoint = Vector2.new(0.5, 0.5); c.Size = UDim2.new(0, math.random(8, 14), 0, math.random(10, 18)); c.Position = UDim2.new(math.random(), 0, -0.05, 0)
			c.BackgroundColor3 = cols[math.random(1, #cols)]; c.Rotation = math.random(0, 180); c.BorderSizePixel = 0; c.ZIndex = 40; c.Parent = vNivel.velo
			TweenService:Create(c, TweenInfo.new(1.6 + math.random() * 1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(c.Position.X.Scale + (math.random() - 0.5) * 0.3, 0, 1.1, 0), Rotation = c.Rotation + math.random(180, 720) }):Play()
			task.delay(3.2, function() c:Destroy() end)
		end
	end

	return api
end

return Paneles
