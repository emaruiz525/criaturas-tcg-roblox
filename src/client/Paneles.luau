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
			local f = E.fila(lPer, 84, 22, e.tiene and C.filaVerde or nil); f.LayoutOrder = 10 * k
			local ic = E.icono(f, "empleado", UDim2.new(0, 56, 0, 56), 23); ic.Position = UDim2.new(0, 8, 0.5, -28)
			E.texto(f, { Size = UDim2.new(1, -220, 0, 24), Position = UDim2.new(0, 72, 0, 8), Text = (e.genero == "mujer" and "👩 " or "👨 ") .. e.nombre .. string.format("  ·  $%d al día", e.sueldo), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(f, { Size = UDim2.new(1, -220, 0, 40), Position = UDim2.new(0, 72, 0, 34), Text = e.txt, TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 23 }, "cuerpo")
			if nivel < e.nivel then
				E.texto(f, { Size = UDim2.new(0, 130, 0, 26), Position = UDim2.new(1, -138, 0.5, -13), Text = "🔒 Nivel " .. e.nivel, TextColor3 = C.tinta2, ZIndex = 23 }, "titulo")
			else
				local b = E.boton(f, e.tiene and "Despedir" or "Contratar", e.tiene and C.rojo or C.verde, UDim2.new(0, 130, 0, 50), UDim2.new(1, -140, 0.5, -26), 23)
				b.Activated:Connect(function() local nr = pedir("empleado", { id = e.id, si = not e.tiene }); if nr then pintarPersonal(nr) end end)
			end
			-- Reglas de Renata (como en el juego de Xbox): rango de valor, copias que siempre te deja y precio
			if e.rol == "sueltas" and nivel >= e.nivel and r.reglasSueltas then
				local R, L = r.reglasSueltas, r.limitesSueltas
				local g = E.fila(lPer, 176, 22, C.fila); g.LayoutOrder = 10 * k + 1; g.Name = "ReglasRenata"
				E.texto(g, { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 12, 0, 6), Text = "📋 Reglas de Renata para la mesa de sueltas", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
				local function siguiente(lista, actual, paso)
					local i = table.find(lista, actual) or 1
					return lista[math.clamp(i + paso, 1, #lista)]
				end
				local function guardar(cambio)
					local nuevo = { min = R.min, max = R.max, copias = R.copias, mult = R.mult }
					for kk, vv in pairs(cambio) do nuevo[kk] = vv end
					local nr = pedir("reglasSueltas", nuevo); if nr then pintarPersonal(nr) end
				end
				local function selector(y, etiqueta, texto, alMenos, alMas)
					E.texto(g, { Size = UDim2.new(0, 190, 0, 30), Position = UDim2.new(0, 12, 0, y), Text = etiqueta, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
					local bm = E.boton(g, "–", C.gris, UDim2.new(0, 40, 0, 32), UDim2.new(0, 206, 0, y - 1), 23)
					E.texto(g, { Size = UDim2.new(0, 110, 0, 30), Position = UDim2.new(0, 250, 0, y), Text = texto, ZIndex = 23 }, "titulo")
					local bM = E.boton(g, "+", C.verde, UDim2.new(0, 40, 0, 32), UDim2.new(0, 364, 0, y - 1), 23)
					bm.Activated:Connect(alMenos); bM.Activated:Connect(alMas)
				end
				selector(34, "Cartas desde", "$" .. fmt(R.min), function() guardar({ min = siguiente(L.valores, R.min, -1) }) end, function() local v = siguiente(L.valores, R.min, 1); if v <= R.max then guardar({ min = v }) end end)
				selector(68, "hasta", "$" .. fmt(R.max), function() local v = siguiente(L.valores, R.max, -1); if v >= R.min then guardar({ max = v }) end end, function() guardar({ max = siguiente(L.valores, R.max, 1) }) end)
				selector(102, "Siempre dejarme", R.copias .. (R.copias == 1 and " copia" or " copias"), function() guardar({ copias = siguiente(L.copias, R.copias, -1) }) end, function() guardar({ copias = siguiente(L.copias, R.copias, 1) }) end)
				local nomPrecio = { [0.8] = "Barato −20%", [1] = "Su valor", [1.3] = "Caro +30%" }
				selector(136, "Precio", nomPrecio[R.mult] or "Su valor", function() guardar({ mult = siguiente(L.mult, R.mult, -1) }) end, function() guardar({ mult = siguiente(L.mult, R.mult, 1) }) end)
			end
		end
	end
	function api.personal()
		if vPer.visible() then vPer.cerrar() return end
		local r = pedir("ver"); if not r then return end
		pintarPersonal(r); vPer.abrir()
	end

	-- ===== Construir: pintar, ampliaciones, muebles (mover y vender) y decoración =====
	local vCon = E.ventana(gui, "Construir", "construir", 600, 480, C.morado)
	local lCon = lista(vCon)
	local pintarConstruir
	local function boton(padre, texto, color, ancho, x, fn)
		local b = E.boton(padre, texto, color, UDim2.new(0, ancho, 0, 44), UDim2.new(1, x, 0.5, -23), 23)
		b.Activated:Connect(fn)
		return b
	end
	pintarConstruir = function(r)
		vaciar(lCon)
		local nivel = (r.perfil and r.perfil.nivel) or 1
		local orden = 0
		local function o() orden += 1; return orden end
		local function titulo(t) E.texto(lCon, { Size = UDim2.new(1, 0, 0, 24), Text = t, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = o(), ZIndex = 23 }, "titulo") end
		local function accion(a, arg) local nr = pedir(a, arg); if nr and nr.construir then pintarConstruir(nr) end end
		-- fila: nombre, descripción y a la derecha: comprar / candado / bloqueo / (si ya lo tiene) mover y vender
		local function fila(nombre, desc, costo, tiene, nivelReq, bloqueo, alComprar, extras)
			local g = E.fila(lCon, 74, 22, tiene and C.filaVerde or nil); g.LayoutOrder = o()
			E.texto(g, { Size = UDim2.new(1, -250, 0, 24), Position = UDim2.new(0, 14, 0, 8), Text = nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(g, { Size = UDim2.new(1, -250, 0, 32), Position = UDim2.new(0, 14, 0, 36), Text = desc, TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 23 }, "cuerpo")
			if tiene then
				if extras and extras.vender then boton(g, "Vender $" .. fmt(extras.vender), C.rojo, 116, -126, extras.alVender) end
				if extras and extras.mover then boton(g, "↔️ Mover", C.azul, 100, -236, extras.mover) end
				if not (extras and (extras.vender or extras.mover)) then E.texto(g, { Size = UDim2.new(0, 130, 0, 26), Position = UDim2.new(1, -140, 0.5, -13), Text = "✓ Ya lo tienes", TextColor3 = C.verdeSombra, ZIndex = 23 }, "titulo") end
			elseif nivel < nivelReq then
				E.texto(g, { Size = UDim2.new(0, 130, 0, 26), Position = UDim2.new(1, -140, 0.5, -13), Text = "🔒 Nivel " .. nivelReq, TextColor3 = C.tinta2, ZIndex = 23 }, "titulo")
			elseif bloqueo then
				E.texto(g, { Size = UDim2.new(0, 160, 0, 44), Position = UDim2.new(1, -168, 0.5, -22), Text = bloqueo, TextWrapped = true, TextColor3 = C.tinta2, ZIndex = 23 }, "cuerpo")
			else
				boton(g, "$" .. fmt(costo), C.verde, 120, -130, alComprar)
			end
		end
		local cons = r.construir or {}
		-- 🎨 Pintar
		titulo(string.format("🎨 Pintar tu tienda · $%d por cambio", cons.costoPintar or 20))
		for _, sup in ipairs(cons.superficies or {}) do
			local g = E.fila(lCon, 64, 22); g.LayoutOrder = o()
			E.texto(g, { Size = UDim2.new(0, 96, 0, 24), Position = UDim2.new(0, 12, 0.5, -12), Text = sup.nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			local tira = Instance.new("ScrollingFrame"); tira.Size = UDim2.new(1, -120, 0, 52); tira.Position = UDim2.new(0, 110, 0.5, -26); tira.BackgroundTransparency = 1; tira.BorderSizePixel = 0
			tira.ScrollBarThickness = 4; tira.ScrollingDirection = Enum.ScrollingDirection.X; tira.AutomaticCanvasSize = Enum.AutomaticSize.X; tira.CanvasSize = UDim2.new(); tira.ZIndex = 23; tira.Parent = g
			local hl = Instance.new("UIListLayout"); hl.FillDirection = Enum.FillDirection.Horizontal; hl.Padding = UDim.new(0, 6); hl.VerticalAlignment = Enum.VerticalAlignment.Center; hl.Parent = tira
			for ci, c in ipairs(cons.colores or {}) do
				local b = Instance.new("TextButton"); b.Size = UDim2.new(0, 40, 0, 40); b.Text = ""; b.AutoButtonColor = true; b.BackgroundColor3 = Color3.fromRGB(c.r, c.g, c.b); b.ZIndex = 24; b.Parent = tira
				E.redondo(b, 20)
				local actual = (cons.actuales or {})[sup.id] == ci
				E.borde(b, actual and C.verde or Color3.fromRGB(255, 255, 255), actual and 4 or 2)
				b.Activated:Connect(function() if not actual then accion("pintar", { s = sup.id, c = ci }) end end)
			end
		end
		-- 🏗️ Ampliaciones
		titulo("🏗️ Ampliaciones del local")
		local A = r.ampliacion
		if A then fila("🎲 " .. A.nombre, A.desc, A.costo, A.tiene, A.nivel, nil, function() accion("comprarLocal", A.id) end) end
		local A2 = cons.ampliacion2
		if A2 then fila("🏅 " .. A2.nombre, A2.desc, A2.costo, A2.tiene, A2.nivel, A2.bloqueo, function() accion("comprarLocal", A2.id) end) end
		-- 🪑 Muebles
		titulo(string.format("🪑 Muebles · tarifa de mesa: $%d por jugador", r.tarifaMesa or 0))
		for _, mb in ipairs(r.muebles or {}) do
			local bloqueo
			if mb.sinSala then bloqueo = nil
			elseif not (A and A.tiene) then bloqueo = "Necesita la Sala de juego"
			elseif mb.zona and not (A2 and A2.tiene) then bloqueo = "Necesita la Zona de coleccionistas"
			elseif mb.requiere then bloqueo = "Antes: " .. mb.requiere end
			local icono = mb.tipo == "mesa" and "🎲 " or mb.tipo == "vitrina" and "🏅 " or mb.tipo == "sueltas" and "🃏 " or mb.tipo == "coleccion" and "⭐ " or "🗄️ "
			fila(icono .. mb.nombre, mb.desc, mb.costo, mb.tiene, mb.nivel, bloqueo, function() accion("comprarLocal", mb.id) end, {
				vender = mb.reembolso, alVender = function() accion("venderMueble", mb.id) end,
				mover = mb.tipo == "mesa" and function() vCon.cerrar(); api.mover(mb.id, mb.nombre) end or nil,
			})
		end
		-- 🌿 Decoración
		titulo(string.format("🌿 Decoración · ambiente %d (más ambiente = más clientes y más paciencia)", r.ambiente or 0))
		for _, d in ipairs(r.decor or {}) do
			fila(d.nombre, d.desc .. " · ambiente +" .. d.amb, d.costo, d.tiene, d.nivel, nil, function() accion("comprarDecor", d.id) end,
				{ vender = d.reembolso, alVender = function() accion("venderDecor", d.id) end })
		end
		E.texto(lCon, { Size = UDim2.new(1, 0, 0, 20), Text = "💸 Al vender un mueble o adorno te regresan la mitad de lo que costó", TextColor3 = C.tinta2, LayoutOrder = o(), ZIndex = 23 }, "cuerpo")
	end
	function api.construir()
		if vCon.visible() then vCon.cerrar() return end
		local r = pedir("ver"); if not r then return end
		pintarConstruir(r); vCon.abrir()
	end

	-- ===== Mover una mesa: flechas según hacia dónde mira tu cámara, girar y listo =====
	local panelMover
	function api.mover(id, nombre)
		if panelMover then panelMover:Destroy() end
		local jugador = game:GetService("Players").LocalPlayer
		local resaltado
		local function miMesa()
			for _, m in ipairs(workspace:GetChildren()) do
				if m:IsA("Model") and m:GetAttribute("Dueno") == jugador.UserId then return m:FindFirstChild("MesaJuego_" .. id, true) end
			end
		end
		local function resaltar()
			if resaltado then resaltado:Destroy() end
			local m = miMesa()
			if m then resaltado = Instance.new("Highlight"); resaltado.FillColor = C.verde; resaltado.FillTransparency = 0.6; resaltado.OutlineColor = Color3.new(1, 1, 1); resaltado.Parent = m end
		end
		local f = Instance.new("Frame"); f.AnchorPoint = Vector2.new(0.5, 1); f.Size = UDim2.new(0, 430, 0, 148); f.Position = UDim2.new(0.5, 0, 1, -14); f.BackgroundColor3 = Color3.new(1, 1, 1); f.ZIndex = 30; f.Parent = gui
		E.redondo(f, 18); E.borde(f, C.morado, 3)
		panelMover = f
		E.texto(f, { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0, 10, 0, 8), Text = "↔️ Moviendo " .. (nombre or "mesa") .. " · las flechas siguen a tu cámara", ZIndex = 31 }, "titulo")
		local function mover(dir, girar)
			local dx, dz = 0, 0
			if dir then
				local cam = workspace.CurrentCamera.CFrame
				local adelante = Vector3.new(cam.LookVector.X, 0, cam.LookVector.Z)
				local derecha = Vector3.new(cam.RightVector.X, 0, cam.RightVector.Z)
				local v = (dir == "arriba" and adelante) or (dir == "abajo" and -adelante) or (dir == "der" and derecha) or -derecha
				if math.abs(v.X) > math.abs(v.Z) then dx = v.X > 0 and 2 or -2 else dz = v.Z > 0 and 2 or -2 end
			end
			local r = pedir("moverMesa", { id = id, dx = dx, dz = dz, girar = girar })
			if r and r.ok ~= false then task.wait(0.15); resaltar() end
		end
		-- cruceta: ⬆️ arriba, ⬅️ ⬇️ ➡️ abajo, y 🔄 para girar
		local bs = { { "⬆️", 76, 38, function() mover("arriba") end }, { "⬅️", 18, 90, function() mover("izq") end }, { "⬇️", 76, 90, function() mover("abajo") end },
			{ "➡️", 134, 90, function() mover("der") end }, { "🔄", 210, 64, function() mover(nil, true) end } }
		for _, b in ipairs(bs) do
			local bb = E.boton(f, b[1], b[1] == "🔄" and C.naranja or C.azul, UDim2.new(0, 54, 0, 46), UDim2.new(0, b[2], 0, b[3]), 31)
			bb.Activated:Connect(b[4])
		end
		local listo = E.boton(f, "✓ Listo", C.verde, UDim2.new(0, 110, 0, 52), UDim2.new(1, -122, 1, -64), 31)
		listo.Activated:Connect(function() if resaltado then resaltado:Destroy() end; f:Destroy(); panelMover = nil end)
		resaltar()
	end

	-- ===== Torneo en tu tienda (se abre desde 🏪 Tienda → 🏆 Torneo) =====
	local vTor = E.ventana(gui, "🏆 Torneo en tu tienda", "duelo", 820, 590, C.morado)
	local cTor = Instance.new("Frame"); cTor.Size = UDim2.new(1, -28, 1, -56); cTor.Position = UDim2.new(0, 14, 0, 44); cTor.BackgroundTransparency = 1; cTor.ZIndex = 22; cTor.Parent = vTor.cuerpo
	local ultimaVistaTorneo, ultimaListaTorneos = nil, nil
	local ultimoPersonal, modoPersonal = nil, false
	local borrador = { insc = 10, premio = 50, carta = nil }
	local pintarTorneo
	-- qué tan rápido se llena (la misma regla que el servidor: premio total contra inscripción × 8)
	local function atractivo(insc, premio, valorCarta) return (premio + (valorCarta or 0)) / math.max(1, insc * 8) end
	local function textoAtractivo(a)
		local m = 1 / math.max(a, 0.001) - 1
		local pct = math.floor(m * 100 + 0.5)
		if m <= 0 then return "🔥 Se llena en medio día (no ganas, pero mueves la carta rápido)", C.verde end
		if m <= 0.2 then return string.format("😀 Ganancia sana (%d %%): se llena en un día", pct), C.verde end
		if m <= 0.35 then return string.format("😐 Ganancia alta (%d %%): tarda varios días", pct), C.naranja end
		if m < 0.5 then return string.format("🥶 Ganancia muy alta (%d %%): casi nadie se inscribe", pct), C.rojo end
		return "🚫 Nadie se inscribe: quieres ganar más de la mitad del premio", C.rojo
	end
	local function pintarPersonal()
		local v = ultimoPersonal or {}
		E.texto(cTor, { Size = UDim2.new(1, -180, 0, 30), Position = UDim2.new(0, 0, 0, 0), Text = "🛠️ Torneo personalizado", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
		local bAtras = E.boton(cTor, "⬅ Torneos", C.gris, UDim2.new(0, 160, 0, 40), UDim2.new(1, -160, 0, -4), 23)
		bAtras.Activated:Connect(function() modoPersonal = false; pintarTorneo() end)
		if v.abierta then
			-- inscripciones abiertas: ver quién se va inscribiendo
			local a = v.abierta
			local t, col = a.texto, C.tinta2
			E.texto(cTor, { Size = UDim2.new(1, 0, 0, 64), Position = UDim2.new(0, 0, 0, 40), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = col, ZIndex = 23,
				Text = string.format("Inscripción $%s × 8 = $%s · premio $%s%s\nSi se llena ganas $%s · %s", fmt(a.insc), fmt(a.insc * 8), fmt(a.premio), a.carta and string.format(" + %s %d/10 ($%s)", a.carta.nombre, a.carta.nota, fmt(a.carta.valor)) or "", fmt(a.ganancia), t) }, "cuerpo")
			E.texto(cTor, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 0, 112), Text = string.format("✅ Torneo creado · 📋 Inscritos: %d / 8", #a.nombres), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			for k = 1, 8 do
				local col_, fil = (k - 1) % 4, math.floor((k - 1) / 4)
				local f = Instance.new("Frame"); f.Size = UDim2.new(0, 186, 0, 52); f.Position = UDim2.new(0, col_ * 196, 0, 150 + fil * 62); f.ZIndex = 23; f.Parent = cTor; E.redondo(f, 10)
				f.BackgroundColor3 = a.nombres[k] and C.filaVerde or C.fila
				E.texto(f, { Size = UDim2.new(1, -12, 1, -8), Position = UDim2.new(0, 6, 0, 4), Text = a.nombres[k] and ("🎴 " .. a.nombres[k]) or "…lugar libre", TextColor3 = a.nombres[k] and C.tinta or C.tinta2, ZIndex = 24 }, "cuerpo")
			end
			E.texto(cTor, { Size = UDim2.new(1, 0, 0, 46), Position = UDim2.new(0, 0, 0, 282), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.tinta2, ZIndex = 23,
				Text = "Se inscriben mientras tu tienda está abierta. Con 8 inscritos el torneo empieza solo (si ese día aún no hiciste otro). Cada uno te paga la inscripción al llegar; tú pagas el premio al campeón." }, "cuerpo")
			local bC = E.boton(cTor, "Cancelar torneo", C.rojo, UDim2.new(0, 240, 0, 54), UDim2.new(0, 0, 0, 340), 23)
			bC.Activated:Connect(function()
				local r = pedir("cancelarTorneoPersonal")
				if r and r.construir then ultimoPersonal = r.construir.personal; ultimaListaTorneos = r.construir.torneos; pintarTorneo() end
			end)
			return
		end
		-- formulario
		local function selector(y, etiqueta, valor, alMenos, alMas)
			E.texto(cTor, { Size = UDim2.new(0, 260, 0, 44), Position = UDim2.new(0, 0, 0, y), Text = etiqueta, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			local bm = E.boton(cTor, "–", C.gris, UDim2.new(0, 54, 0, 44), UDim2.new(0, 270, 0, y), 23)
			E.texto(cTor, { Size = UDim2.new(0, 300, 0, 44), Position = UDim2.new(0, 330, 0, y), Text = valor, ZIndex = 23 }, "titulo")
			local bM = E.boton(cTor, "+", C.verde, UDim2.new(0, 54, 0, 44), UDim2.new(0, 636, 0, y), 23)
			bm.Activated:Connect(function() alMenos(); pintarTorneo() end); bM.Activated:Connect(function() alMas(); pintarTorneo() end)
		end
		local function mover(lista, actual, paso) local i = table.find(lista, actual) or 1; return lista[math.clamp(i + paso, 1, #lista)] end
		local L1, L2 = v.inscripciones or { 10 }, v.premios or { 50 }
		local cartaSel
		for _, g in ipairs(v.vitrina or {}) do if g.id == borrador.carta then cartaSel = g end end
		if not cartaSel then borrador.carta = nil end
		selector(44, "Inscripción por jugador", "$" .. fmt(borrador.insc), function() borrador.insc = mover(L1, borrador.insc, -1) end, function() borrador.insc = mover(L1, borrador.insc, 1) end)
		selector(98, "Premio en efectivo", "$" .. fmt(borrador.premio), function() borrador.premio = mover(L2, borrador.premio, -1) end, function() borrador.premio = mover(L2, borrador.premio, 1) end)
		-- carta de premio: una gradeada de tu vitrina (o ninguna)
		local opciones = { false }
		for _, g in ipairs(v.vitrina or {}) do table.insert(opciones, g.id) end
		local actual = borrador.carta or false
		selector(152, "Carta de premio (de tu vitrina)", cartaSel and string.format("%s %d/10 · $%s", cartaSel.nombre, cartaSel.nota, fmt(cartaSel.valor)) or (#opciones > 1 and "Ninguna" or "Ninguna (vitrina vacía)"),
			function() local x = mover(opciones, actual, -1); borrador.carta = x or nil end,
			function() local x = mover(opciones, actual, 1); borrador.carta = x or nil end)
		local vc = cartaSel and cartaSel.valor or 0
		local a = atractivo(borrador.insc, borrador.premio, vc)
		local txt, col = textoAtractivo(a)
		local ganas = borrador.insc * 8 - borrador.premio - vc
		local f = Instance.new("Frame"); f.Size = UDim2.new(1, 0, 0, 120); f.Position = UDim2.new(0, 0, 0, 210); f.BackgroundColor3 = C.fila; f.ZIndex = 22; f.Parent = cTor; E.redondo(f, 14)
		E.texto(f, { Size = UDim2.new(1, -24, 0, 30), Position = UDim2.new(0, 12, 0, 8), Text = txt, TextColor3 = col, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
		E.texto(f, { Size = UDim2.new(1, -24, 0, 72), Position = UDim2.new(0, 12, 0, 42), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.tinta2, ZIndex = 23,
			Text = string.format("Cobras $%s × 8 = $%s · pagas $%s%s de premio → si se llena ganas $%s\nLo sano es ganar hasta 20 %% sobre el premio: así se llena en un día. Sirve para mover cartas caras (pon una gradeada de premio).",
				fmt(borrador.insc), fmt(borrador.insc * 8), fmt(borrador.premio), vc > 0 and (" + carta de $" .. fmt(vc)) or "", fmt(ganas)) }, "cuerpo")
		if v.ok then
			local b = E.boton(cTor, "✅ Crear torneo", C.verde, UDim2.new(0, 340, 0, 64), UDim2.new(0.5, -170, 0, 346), 23)
			b.Activated:Connect(function()
				local r = pedir("torneoPersonal", { insc = borrador.insc, premio = borrador.premio, carta = borrador.carta })
				if r and r.ok then ui.aviso("✅ ¡Torneo creado! Ya están abiertas las inscripciones", "bien") end
				if r and r.construir then ultimoPersonal = r.construir.personal; ultimaListaTorneos = r.construir.torneos; pintarTorneo() end
			end)
		else
			E.texto(cTor, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 360), Text = "🔒 " .. tostring(v.motivo), TextColor3 = C.tinta2, ZIndex = 23 }, "titulo")
		end
	end
	local function cuadro(v, padre, ancho)
		local cols = { "Cuartos", "Semifinal", "Final", "Campeón" }
		local CW, CH = math.floor((ancho - 3 * 14) / 4), 30
		for c = 1, 4 do
			local x = (c - 1) * (CW + 14)
			E.texto(padre, { Size = UDim2.new(0, CW, 0, 20), Position = UDim2.new(0, x, 0, 0), Text = cols[c], TextColor3 = C.tinta2, ZIndex = 23 }, "cuerpo")
			local n = 8 / 2 ^ (c - 1)
			local lista_ = v.rondas and v.rondas[c]
			for k = 1, n do
				local y = 26 + (k - 0.5) * (300 / n) - CH / 2
				local id = lista_ and lista_[k]
				local perdio = id and v.rondas[c + 1] and #v.rondas[c + 1] >= math.ceil(k / 2) and not table.find(v.rondas[c + 1], id)
				local f = Instance.new("Frame"); f.Size = UDim2.new(0, CW, 0, CH); f.Position = UDim2.new(0, x, 0, y); f.ZIndex = 23; f.Parent = padre; E.redondo(f, 8)
				f.BackgroundColor3 = (c == 4 and id) and C.oro or (perdio and C.gris or C.fila)
				E.texto(f, { Size = UDim2.new(1, -10, 1, -6), Position = UDim2.new(0, 5, 0, 3), Text = id and ((c == 4 and "🏆 " or "") .. (v.jug[id] or "?")) or "—", TextColor3 = (c == 4 and id) and Color3.new(1, 1, 1) or C.tinta, ZIndex = 24, TextXAlignment = Enum.TextXAlignment.Left }, "cuerpo")
			end
		end
	end
	pintarTorneo = function()
		vaciar(cTor)
		if modoPersonal and not (ultimaVistaTorneo and ultimaVistaTorneo.estado ~= "terminado") then pintarPersonal(); return end
		local v = ultimaVistaTorneo
		if v and (v.estado ~= "terminado" or not ultimaListaTorneos) then
			-- en curso: el cuadro en vivo
			cuadro(v, cTor, 520)
			local tarj = Instance.new("Frame"); tarj.Size = UDim2.new(1, -540, 0, 340); tarj.Position = UDim2.new(0, 540, 0, 0); tarj.BackgroundColor3 = C.fila; tarj.ZIndex = 22; tarj.Parent = cTor; E.redondo(tarj, 14)
			E.texto(tarj, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0, 8, 0, 8), Text = v.nombre, ZIndex = 23 }, "titulo")
			E.texto(tarj, { Size = UDim2.new(1, -16, 0, 200), Position = UDim2.new(0, 8, 0, 42), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.tinta2, ZIndex = 23,
				Text = string.format("Inscripción: $%s × 8\nPremio del campeón: $%s%s\n\nCobrado: $%s%s\n\n%s", fmt(v.insc), fmt(v.premio), v.carta and string.format(" + %s %d/10", v.carta.nombre, v.carta.nota) or "", fmt(v.cobrado or 0), v.ganancia and ("\nGanancia: $" .. fmt(v.ganancia)) or "", v.msg or "") }, "cuerpo")
			if v.estado == "terminado" then
				local b = E.boton(tarj, "Ver torneos", C.azul, UDim2.new(1, -20, 0, 50), UDim2.new(0, 10, 1, -60), 23)
				b.Activated:Connect(function() ultimaVistaTorneo = nil; pintarTorneo() end)
			end
			return
		end
		-- sin torneo: la lista para organizar uno
		E.texto(cTor, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0, 0), Text = "Llegan 8 jugadores, te pagan la inscripción y juegan en tus mesas. Tú pagas el premio al campeón. Uno por día de tienda.", TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
		for k, d in ipairs(ultimaListaTorneos or {}) do
			local g = Instance.new("Frame"); g.Size = UDim2.new(1, 0, 0, 96); g.Position = UDim2.new(0, 0, 0, 34 + (k - 1) * 104); g.BackgroundColor3 = d.ok and C.filaVerde or C.fila; g.ZIndex = 22; g.Parent = cTor; E.redondo(g, 14)
			E.texto(g, { Size = UDim2.new(1, -260, 0, 26), Position = UDim2.new(0, 14, 0, 8), Text = "🏆 " .. d.nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(g, { Size = UDim2.new(1, -260, 0, 54), Position = UDim2.new(0, 14, 0, 36), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.tinta2, ZIndex = 23,
				Text = string.format("%s\nInscripción $%d × 8 = $%d · premio $%d · ganas $%d y +%d XP · %d mesa%s", d.desc, d.insc, d.insc * 8, d.premio, d.ganancia, d.xp, d.mesas, d.mesas > 1 and "s" or "") }, "cuerpo")
			if d.ok then
				local b = E.boton(g, "Organizar", C.verde, UDim2.new(0, 200, 0, 54), UDim2.new(1, -214, 0.5, -28), 23)
				b.Activated:Connect(function()
					local r = pedir("torneo", d.id)
					if r and r.ok ~= false and r.construir then ultimaVistaTorneo = r.construir.torneo; ultimaListaTorneos = r.construir.torneos; pintarTorneo() end
				end)
			else
				E.texto(g, { Size = UDim2.new(0, 220, 0, 54), Position = UDim2.new(1, -230, 0.5, -27), Text = "🔒 " .. (d.motivo or ""), TextWrapped = true, TextColor3 = C.tinta2, ZIndex = 23 }, "cuerpo")
			end
		end
		-- el personalizado: tú pones inscripción y premio; se van inscribiendo poco a poco
		local n = #(ultimaListaTorneos or {})
		local g = Instance.new("Frame"); g.Size = UDim2.new(1, 0, 0, 96); g.Position = UDim2.new(0, 0, 0, 34 + n * 104); g.BackgroundColor3 = C.filaVerde; g.ZIndex = 22; g.Parent = cTor; E.redondo(g, 14)
		local ab = ultimoPersonal and ultimoPersonal.abierta
		E.texto(g, { Size = UDim2.new(1, -260, 0, 26), Position = UDim2.new(0, 14, 0, 8), Text = "🛠️ Torneo personalizado", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
		E.texto(g, { Size = UDim2.new(1, -260, 0, 54), Position = UDim2.new(0, 14, 0, 36), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.tinta2, ZIndex = 23,
			Text = ab and string.format("Inscripciones abiertas · 📋 %d / 8 inscritos", #ab.nombres) or "Tú pones la inscripción y el premio (dinero y hasta una carta de tu vitrina). Los jugadores se inscriben poco a poco." }, "cuerpo")
		local b = E.boton(g, ab and "Ver inscritos" or "Crear", ab and C.azul or C.verde, UDim2.new(0, 200, 0, 54), UDim2.new(1, -214, 0.5, -28), 23)
		b.Activated:Connect(function() modoPersonal = true; pintarTorneo() end)
	end
	function api.torneo()
		if vTor.visible() then vTor.cerrar() return end
		local r = pedir("ver"); if not r or not r.construir then return end
		ultimaListaTorneos = r.construir.torneos
		ultimoPersonal = r.construir.personal
		ultimaVistaTorneo = r.construir.torneoActivo and r.construir.torneo or nil
		pintarTorneo(); vTor.abrir()
	end
	Remotos:WaitForChild("TorneoTienda").OnClientEvent:Connect(function(v, personal)
		ultimaVistaTorneo = v
		if personal ~= nil then ultimoPersonal = personal end
		if v and v.estado ~= "terminado" then modoPersonal = false end
		if vTor.visible() then pintarTorneo() end
	end)

	-- ===== Habilidades por colección y clientes regulares (7.12) =====
	local vHab = E.ventana(gui, "Habilidades", "nivel", 640, 480, C.oro)
	local lHab = lista(vHab)
	local pintarHabilidades
	pintarHabilidades = function(r)
		vaciar(lHab)
		local n = r.negocio
		if not n then return end
		local orden = 0
		local function o() orden += 1; return orden end
		E.texto(lHab, { Size = UDim2.new(1, 0, 0, 36), Text = string.format("Vende sobres de una colección (1 de experiencia por sobre) o ábrelos (3 por sobre). Cada %d = 1 punto para mejorar esa colección.", n.xpPunto), TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = o(), ZIndex = 23 }, "cuerpo")
		for _, g in ipairs(n.grupos) do
			local f = E.fila(lHab, 176, 22, g.puntos > 0 and C.filaVerde or nil); f.LayoutOrder = o()
			E.texto(f, { Size = UDim2.new(1, -200, 0, 26), Position = UDim2.new(0, 14, 0, 8), Text = "⭐ " .. g.nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(f, { Size = UDim2.new(0, 180, 0, 26), Position = UDim2.new(1, -194, 0, 8), Text = string.format("%d punto%s", g.puntos, g.puntos == 1 and "" or "s"), TextColor3 = g.puntos > 0 and C.verdeSombra or C.tinta2, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 23 }, "titulo")
			local poner = E.barra(f, UDim2.new(1, -28, 0, 10), UDim2.new(0, 14, 0, 40), C.oro, 23)
			poner(g.xp / n.xpPunto)
			for k, mj in ipairs(n.mejoras) do
				local nv = g.niv[mj.id] or 0
				local y = 58 + (k - 1) * 38
				local txt = string.format(mj.txt, mj.por * math.max(1, nv))
				E.texto(f, { Size = UDim2.new(1, -200, 0, 34), Position = UDim2.new(0, 14, 0, y), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23,
					Text = string.format("%s %s · %s", string.rep("●", nv) .. string.rep("○", 2 - nv), mj.nombre, nv > 0 and txt or string.format(mj.txt, mj.por)) }, "cuerpo")
				if nv < 2 then
					local costo = n.costoMejora[nv + 1]
					local b = E.boton(f, string.format("Mejorar (%d)", costo), g.puntos >= costo and C.verde or C.gris, UDim2.new(0, 150, 0, 34), UDim2.new(1, -164, 0, y), 23)
					b.Activated:Connect(function()
						if g.puntos < costo then ui.aviso("⚠️ Te faltan puntos de " .. g.nombre, "error") return end
						local nr = pedir("mejorar", { g = g.id, m = mj.id }); if nr then pintarHabilidades(nr) end
					end)
				else
					E.texto(f, { Size = UDim2.new(0, 150, 0, 30), Position = UDim2.new(1, -164, 0, y + 2), Text = "✓ Al máximo", TextColor3 = C.verdeSombra, ZIndex = 23 }, "titulo")
				end
			end
		end
		E.texto(lHab, { Size = UDim2.new(1, 0, 0, 26), Text = "⭐ Clientes regulares", TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = o(), ZIndex = 23 }, "titulo")
		if #n.regulares == 0 then
			E.texto(lHab, { Size = UDim2.new(1, 0, 0, 36), Text = "Todavía no llega ninguno. Los regulares traen una ⭐ con su nombre; si encuentran su colección favorita y no esperan mucho, vuelven seguido y compran más.", TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = o(), ZIndex = 23 }, "cuerpo")
		end
		for _, rg in ipairs(n.regulares) do
			local f = E.fila(lHab, 50, 22); f.LayoutOrder = o()
			E.texto(f, { Size = UDim2.new(1, -220, 0, 24), Position = UDim2.new(0, 14, 0.5, -12), Text = string.format("%s %s · fan de %s · %d visita%s", rg.emoji, rg.nombre, rg.fav, rg.visitas, rg.visitas == 1 and "" or "s"), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			E.texto(f, { Size = UDim2.new(0, 190, 0, 26), Position = UDim2.new(1, -200, 0.5, -13), Text = string.rep("❤️", rg.lealtad) .. string.rep("🤍", 5 - rg.lealtad), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 23 }, "titulo")
		end
	end
	function api.habilidades()
		if vHab.visible() then vHab.cerrar() return end
		local r = pedir("ver"); if not r then return end
		pintarHabilidades(r); vHab.abrir()
	end

	-- ===== ⚙️ Ajustes: volumen de música y efectos (7.12) =====
	local vAj = E.ventana(gui, "Ajustes", "prueba", 460, 300, C.azul)
	local ajustes = { musica = 10, efectos = 10 }
	local Musica = require(script.Parent:WaitForChild("Musica"))
	local function aplicar() Musica.volumenes(ajustes.musica, ajustes.efectos) end
	function api.cargarAjustes(a)
		if type(a) == "table" then ajustes.musica = a.musica or 10; ajustes.efectos = a.efectos or 10 end
		aplicar()
	end
	local pintarAjustes
	pintarAjustes = function()
		vaciar(vAj.cuerpo)
		for k, it in ipairs({ { "musica", "🎵 Música" }, { "efectos", "🔔 Efectos" } }) do
			local y = 54 + (k - 1) * 84
			E.texto(vAj.cuerpo, { Size = UDim2.new(0, 160, 0, 30), Position = UDim2.new(0, 24, 0, y + 12), Text = it[2], TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			local menos = E.boton(vAj.cuerpo, "-", C.morado, UDim2.new(0, 50, 0, 50), UDim2.new(0, 190, 0, y), 23)
			E.texto(vAj.cuerpo, { Size = UDim2.new(0, 90, 0, 40), Position = UDim2.new(0, 246, 0, y + 5), Text = ajustes[it[1]] == 0 and "Apagado" or (ajustes[it[1]] * 10 .. " %"), ZIndex = 23 }, "titulo")
			local mas = E.boton(vAj.cuerpo, "+", C.morado, UDim2.new(0, 50, 0, 50), UDim2.new(0, 342, 0, y), 23)
			local function cambia(d)
				ajustes[it[1]] = math.clamp(ajustes[it[1]] + d, 0, 10)
				aplicar(); pintarAjustes()
				task.spawn(function() pcall(function() Remotos.Progreso:InvokeServer("ajustes", ajustes) end) end)
			end
			menos.Activated:Connect(function() cambia(-1) end)
			mas.Activated:Connect(function() cambia(1) end)
		end
		E.texto(vAj.cuerpo, { Size = UDim2.new(1, -40, 0, 20), Position = UDim2.new(0, 20, 1, -40), Text = "Se guarda en tu partida", TextColor3 = C.tinta2, ZIndex = 23 }, "cuerpo")
	end
	function api.ajustes()
		if vAj.visible() then vAj.cerrar() return end
		pintarAjustes(); vAj.abrir()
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

	-- «Doodle» que explica algo nuevo la primera vez que aparece (clientes regulares, mercancía, empleados…)
	local vExp = E.ventana(gui, "¡Algo nuevo!", "nivel", 660, 460, C.naranja)
	local colaExp, mostrandoExp = {}, false
	local function siguienteExp()
		local d = table.remove(colaExp, 1)
		if not d then mostrandoExp = false; return end
		mostrandoExp = true
		vaciar(vExp.cuerpo)
		vExp.titulo.Text = d.titulo
		-- nota "dibujada": papel amarillo ladeado con contorno grueso y un dibujito grande
		local nota = Instance.new("Frame"); nota.Size = UDim2.new(1, -40, 0, 300); nota.Position = UDim2.new(0, 20, 0, 40); nota.Rotation = -1.5
		nota.BackgroundColor3 = Color3.fromRGB(255, 246, 200); nota.ZIndex = 22; nota.Parent = vExp.cuerpo; E.redondo(nota, 14); E.borde(nota, C.tinta, 3)
		local cara = E.texto(nota, { Size = UDim2.new(0, 96, 0, 96), Position = UDim2.new(0, 14, 0, 14), Text = d.emoji, Rotation = 6, ZIndex = 24 }, "titulo")
		-- la letra se achica sola si el texto es largo: siempre se lee completo (30 dic: antes se cortaba y no se podía deslizar)
		local tx = E.texto(nota, { Name = "TextoExplicar", Size = UDim2.new(1, -140, 1, -32), Position = UDim2.new(0, 122, 0, 16), Text = d.texto, TextWrapped = true, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 24 }, "cuerpo")
		for _, h in ipairs(tx:GetChildren()) do if h:IsA("UITextSizeConstraint") then h:Destroy() end end
		local lim = Instance.new("UITextSizeConstraint"); lim.MaxTextSize = 24; lim.MinTextSize = 12; lim.Parent = tx
		TweenService:Create(cara, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = -6 }):Play()
		local b = E.boton(vExp.cuerpo, "¡Entendido!", C.verde, UDim2.new(0, 220, 0, 58), UDim2.new(0.5, -110, 1, -74), 24)
		b.Activated:Connect(vExp.cerrar)
		vExp.abrir()
	end
	vExp.alCerrar = function() task.delay(0.3, siguienteExp) end
	function api.explicar(emoji, titulo, texto)
		table.insert(colaExp, { emoji = emoji, titulo = titulo, texto = texto })
		if not mostrandoExp then siguienteExp() end
	end

	return api
end

return Paneles
