--!nocheck
-- Card Shows (entrega 7) con la guía de diseño: invitación y maleta, la barra del show, el regateo con
-- visitantes, los puestos de otros vendedores, el torneo y el resumen al terminar.
local CardShow = {}

local Musica = require(script.Parent:WaitForChild("Musica"))
local ArteSobres = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("ArteSobres"))
local Grados = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Grados"))
local function redondo(v) if v >= 9.75 then return math.floor(v + 0.5) end return math.max(0.5, math.floor(v * 2 + 0.5) / 2) end
local function paso(v) return v < 10 and 0.5 or v < 50 and 1 or v < 200 and 5 or 10 end
local function subir(v) local s = paso(v); return redondo((math.floor(v / s + 1e-6) + 1) * s) end
local function bajar(v) local s = paso(v - 0.01); return math.max(0.5, redondo((math.ceil(v / s - 1e-6) - 1) * s)) end
local function fmt(v) v = math.floor(v * 100 + 0.5) / 100; if math.abs(v - math.floor(v)) < 0.001 then return tostring(math.floor(v)) end return string.format("%.2f", v) end

function CardShow.iniciar(gui, Remotos, ui, pintarPerfil, imagenCarta, Sobres)
	local E = require(script.Parent:WaitForChild("Estilo"))
	local C = E.C
	local api = {}
	local ocupado = false

	local function pedir(accion, a, b)
		if ocupado then return nil end
		ocupado = true
		local ok, r = pcall(function() return Remotos.CardShow:InvokeServer(accion, a, b) end)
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
	local function lista(padre, size, pos)
		local s = Instance.new("ScrollingFrame"); s.Size = size; s.Position = pos; s.BackgroundTransparency = 1; s.BorderSizePixel = 0
		s.ScrollBarThickness = 6; s.AutomaticCanvasSize = Enum.AutomaticSize.Y; s.CanvasSize = UDim2.new(); s.ZIndex = 22; s.Parent = padre
		local l = Instance.new("UIListLayout"); l.Padding = UDim.new(0, 8); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Parent = s
		return s
	end
	local function rejilla(padre, alto, orden, celda)
		local f = Instance.new("Frame"); f.Size = UDim2.new(1, 0, 0, alto); f.BackgroundTransparency = 1; f.LayoutOrder = orden; f.ZIndex = 22; f.Parent = padre
		f.AutomaticSize = Enum.AutomaticSize.Y
		local g = Instance.new("UIGridLayout"); g.CellSize = celda; g.CellPadding = UDim2.new(0, 8, 0, 8); g.SortOrder = Enum.SortOrder.LayoutOrder; g.Parent = f
		return f
	end
	local function texto(padre, t, orden, alto, estilo, color)
		return E.texto(padre, { Size = UDim2.new(1, 0, 0, alto or 20), Text = t, TextColor3 = color or (estilo == "cuerpo" and C.tinta2 or C.tinta), TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = orden, ZIndex = 23 }, estilo or "cuerpo")
	end

	-- ===================== Panel: invitación y maleta =====================
	local vCS = E.ventana(gui, "Card Show", "cardshow", 780, 540, C.naranja)
	local cuerpo = lista(vCS.cuerpo, UDim2.new(1, -28, 1, -58), UDim2.new(0, 14, 0, 44))
	local function pintar(v)
		vaciar(cuerpo)
		local n = 0
		local function o() n += 1; return n end
		texto(cuerpo, string.format("⭐ Reputación: %d · Card Shows visitados: %d. Con más reputación te invitan a shows más grandes.", v.rep, v.hechos), o(), 34)
		-- sedes
		local sedes = rejilla(cuerpo, 30, o(), UDim2.new(0, 160, 0, 30))
		for i, s in ipairs(v.sedes) do
			local f = Instance.new("Frame"); f.BackgroundColor3 = s.ok and C.filaVerde or C.fila; f.LayoutOrder = i; f.ZIndex = 22; f.Parent = sedes; E.redondo(f, 10)
			E.texto(f, { Size = UDim2.new(1, -10, 1, -8), Position = UDim2.new(0, 5, 0, 4), Text = (s.ok and "✅ " or "🔒 ") .. s.ciudad .. (s.ok and "" or (" · ⭐" .. s.rep)), TextColor3 = s.ok and C.verdeSombra or C.tinta2, ZIndex = 23 }, "cuerpo")
		end
		if v.nivel < v.nivelMin then texto(cuerpo, "🔒 Las invitaciones a Card Shows llegan desde el nivel " .. v.nivelMin .. ".", o(), 24, "titulo"); return end
		if not v.inv then texto(cuerpo, string.format("📭 No tienes invitaciones por ahora. Llegará una en %d día(s).", v.proxima), o(), 24, "titulo"); return end
		local i = v.inv
		local f = E.fila(cuerpo, 110, 22, C.filaVerde); f.LayoutOrder = o()
		E.texto(f, { Size = UDim2.new(1, -220, 0, 26), Position = UDim2.new(0, 14, 0, 8), Text = "🎪 " .. i.nombre .. " · " .. i.ciudad, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
		local cuando = i.faltan <= 0 and "¡hoy!" or i.faltan == 1 and "mañana" or ("en " .. i.faltan .. " días")
		E.texto(f, { Size = UDim2.new(1, -220, 0, 62), Position = UDim2.new(0, 14, 0, 38), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 23, TextColor3 = C.tinta2,
			Text = string.format("Día %d (%s) · Stand $%d · Maleta de %d espacios\nAquí lo que más buscan: %s%s\n📍 %s", i.dia, cuando, i.cuota, i.espacio, i.mas, i.fav and (" · pagan +30%% por " .. i.fav) or "", i.lugar or i.ciudad) }, "cuerpo")
		if i.inscrito then
			E.texto(f, { Size = UDim2.new(0, 180, 0, 30), Position = UDim2.new(1, -194, 0, 14), Text = "✅ Inscrito", TextColor3 = C.verdeSombra, ZIndex = 23 }, "titulo")
			if i.faltan <= 0 then
				local b = E.boton(f, "🚐 ¡Vámonos!", C.naranja, UDim2.new(0, 180, 0, 54), UDim2.new(1, -194, 1, -62), 23)
				b.Activated:Connect(function() local r = pedir("ir"); if r and r.ok then vCS.cerrar() end end)
			end
		else
			local b = E.boton(f, "Inscribirme $" .. i.cuota, C.verde, UDim2.new(0, 180, 0, 54), UDim2.new(1, -194, 0.5, -28), 23)
			b.Activated:Connect(function() local r = pedir("inscribir"); if r and r.vista then pintar(r.vista) end end)
			texto(cuerpo, "Al inscribirte preparas tu maleta: eliges qué cajas de sobres, cartas sueltas y gradeadas llevar. Allá los visitantes te ofrecen y tú regateas. También puedes comprarle a otros vendedores y entrar al torneo.", o(), 44)
			return
		end
		if i.faltan <= 0 then
			local bNo = E.boton(cuerpo, "No voy esta vez", C.gris, UDim2.new(0, 200, 0, 44), nil, 23); bNo.LayoutOrder = o()
			bNo.Activated:Connect(function() local r = pedir("noIr"); if r and r.vista then pintar(r.vista) end end)
		end
		-- maleta
		local tit = texto(cuerpo, string.format("🧳 Tu maleta · %d/%d espacios", v.usado, i.espacio), o(), 26, "titulo")
		local _ = tit
		local barra = Instance.new("Frame"); barra.Size = UDim2.new(1, 0, 0, 12); barra.BackgroundTransparency = 1; barra.LayoutOrder = o(); barra.ZIndex = 22; barra.Parent = cuerpo
		local poner = E.barra(barra, UDim2.new(1, 0, 1, 0), UDim2.new(), v.usado >= i.espacio and C.naranja or C.verde, 23); poner(v.usado / i.espacio)
		texto(cuerpo, string.format("Lo que metes aquí se guarda en la maleta y ya no se vende en tu tienda hasta que regreses del show (si quitas algo, vuelve a su lugar). Cada caja ocupa 3 espacios, cada gradeada 1 y las sueltas viajan en carpetas de %d cartas (1 espacio por carpeta). Si no llevas nada, igual puedes ir a comprar.", v.porCarpeta or 10), o(), 58)
		if v.mano then texto(cuerpo, "👐 Traes una caja en las manos: toca + en su renglón y se guarda en la maleta.", o(), 22, "titulo", C.naranjaSombra) end
		if #v.cajas == 0 then texto(cuerpo, "📦 No tienes cajas con sobres en tu plataforma de entregas. Pide en 🏪 Tienda si quieres llevar sobres.", o(), 22) end
		for _, c in ipairs(v.cajas) do
			local fc = E.fila(cuerpo, 58, 22, c.llevo > 0 and C.filaVerde or nil); fc.LayoutOrder = o()
			E.texto(fc, { Size = UDim2.new(1, -220, 0, 22), Position = UDim2.new(0, 14, 0, 8), Text = "📦 Cajas de " .. c.nombre, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(fc, { Size = UDim2.new(1, -220, 0, 16), Position = UDim2.new(0, 14, 0, 32), Text = string.format("%d en tu tienda%s · allá ~$%s cada sobre", c.hay, c.enMano and " (una en tus manos)" or "", fmt(c.precio)), TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			local bm = E.boton(fc, "−", C.gris, UDim2.new(0, 50, 0, 44), UDim2.new(1, -180, 0.5, -24), 23)
			E.texto(fc, { Size = UDim2.new(0, 50, 0, 30), Position = UDim2.new(1, -125, 0.5, -15), Text = tostring(c.llevo), ZIndex = 23 }, "titulo")
			local bp = E.boton(fc, "+", C.verde, UDim2.new(0, 50, 0, 44), UDim2.new(1, -70, 0.5, -24), 23)
			bm.Activated:Connect(function() local r = pedir("caja", c.tipo, -1); if r and r.vista then pintar(r.vista) end end)
			bp.Activated:Connect(function() local r = pedir("caja", c.tipo, 1); if r and r.vista then pintar(r.vista) end end)
		end
		texto(cuerpo, "🏅 Gradeadas (de tu vitrina y las que regresaron del gradeo) · las verdes ya van en la maleta", o(), 24, "titulo")
		if #v.gradeadas == 0 then texto(cuerpo, "No tienes cartas gradeadas.", o()) end
		if #v.gradeadas > 0 then
			local g = rejilla(cuerpo, 146, o(), UDim2.new(0, 78, 0, 146))
			for k, x in ipairs(v.gradeadas) do
				local b = Instance.new("TextButton"); b.Text = ""; b.BackgroundColor3 = x.llevo and C.verde or C.fila; b.LayoutOrder = k; b.ZIndex = 23; b.Parent = g; E.redondo(b, 10)
				local img = carta(b, x.clave, 70, 98, 24); img.Position = UDim2.new(0, 4, 0, 4)
				E.texto(b, { Size = UDim2.new(1, -4, 0, 26), Position = UDim2.new(0, 2, 0, 103), Text = string.format("%d/10 · ~$%d", x.nota, x.precio), TextColor3 = x.llevo and Color3.new(1, 1, 1) or C.tinta, ZIndex = 25 }, "cuerpo")
				E.texto(b, { Size = UDim2.new(1, -4, 0, 14), Position = UDim2.new(0, 2, 0, 128), Text = x.llevo and "🧳 en la maleta" or (x.donde == "vitrina" and "en la vitrina" or "sin acomodar"), TextColor3 = x.llevo and Color3.new(1, 1, 1) or C.tinta2, ZIndex = 25 }, "cuerpo")
				b.Activated:Connect(function() local r = pedir("gradeada", x.id); if r and r.vista then pintar(r.vista) end end)
			end
		end
		local carp = math.ceil((v.nSueltas or 0) / (v.porCarpeta or 10))
		texto(cuerpo, string.format("🃏 Cartas sueltas · llevas %d en %d carpeta%s (toca para llevar una copia; otra vez para quitarla)", v.nSueltas or 0, carp, carp == 1 and "" or "s"), o(), 24, "titulo")
		if (v.totalSueltas or 0) > #v.sueltas then texto(cuerpo, string.format("Se muestran tus %d cartas más valiosas de %d.", #v.sueltas, v.totalSueltas), o()) end
		if #v.sueltas == 0 then texto(cuerpo, "Abre sobres para tener cartas que llevar.", o()) end
		if #v.sueltas > 0 then
			local g = rejilla(cuerpo, 130, o(), UDim2.new(0, 78, 0, 132))
			for k, x in ipairs(v.sueltas) do
				local b = Instance.new("TextButton"); b.Text = ""; b.BackgroundColor3 = x.llevo > 0 and C.verde or C.fila; b.LayoutOrder = k; b.ZIndex = 23; b.Parent = g; E.redondo(b, 10)
				local img = carta(b, x.clave, 70, 98, 24); img.Position = UDim2.new(0, 4, 0, 4)
				E.texto(b, { Size = UDim2.new(1, -4, 0, 26), Position = UDim2.new(0, 2, 0, 103), Text = string.format("%s×%d · ~$%s", x.fav and "★" or "", x.tengo, fmt(x.precio)) .. (x.llevo > 0 and (" (" .. x.llevo .. ")") or ""), TextColor3 = x.llevo > 0 and Color3.new(1, 1, 1) or C.tinta, ZIndex = 25 }, "cuerpo")
				b.Activated:Connect(function() local r = pedir("suelta", x.clave, x.llevo > 0 and -1 or 1); if r and r.vista then pintar(r.vista) end end)
			end
		end
	end
	function api.abrir()
		if vCS.visible() then vCS.cerrar() return end
		local r = pedir("ver"); if not r or not r.vista then return end
		if r.vista.enShow then ui.aviso("🎪 Estás en el Card Show: atiende tu stand", "bien"); return end
		pintar(r.vista); vCS.abrir()
	end

	-- ===================== Barra del show (arriba) =====================
	local contB, barraShow = E.tarjeta(gui, UDim2.new(0, 470, 0, 64), UDim2.new(0.5, -235, 0, 80), 6)
	contB.Visible = false
	local lShow = E.texto(barraShow, { Size = UDim2.new(1, -170, 0, 24), Position = UDim2.new(0, 14, 0, 6), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 }, "titulo")
	local lShow2 = E.texto(barraShow, { Size = UDim2.new(1, -170, 0, 18), Position = UDim2.new(0, 14, 0, 36), Text = "", TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 }, "cuerpo")
	local bTerminar = E.boton(barraShow, "Terminar", C.rojo, UDim2.new(0, 140, 0, 46), UDim2.new(1, -150, 0.5, -25), 8)
	bTerminar.Activated:Connect(function() pedir("terminar") end)

	-- ===================== Regateo con un visitante =====================
	local vTr = E.ventana(gui, "Un visitante quiere comprar", "cardshow", 620, 470, C.verde)
	local trArte = Instance.new("Frame"); trArte.Size = UDim2.new(0, 160, 0, 224); trArte.Position = UDim2.new(0, 18, 0, 48); trArte.BackgroundTransparency = 1; trArte.ZIndex = 23; trArte.Parent = vTr.cuerpo
	local trNombre = E.texto(vTr.cuerpo, { Size = UDim2.new(1, -210, 0, 28), Position = UDim2.new(0, 196, 0, 48), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
	local trInfo = E.texto(vTr.cuerpo, { Size = UDim2.new(1, -210, 0, 60), Position = UDim2.new(0, 196, 0, 80), Text = "", TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 23 }, "cuerpo")
	local trMsg = E.texto(vTr.cuerpo, { Size = UDim2.new(1, -210, 0, 52), Position = UDim2.new(0, 196, 0, 146), Text = "", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
	local bAcepta = E.boton(vTr.cuerpo, "Aceptar", C.verde, UDim2.new(0, 190, 0, 54), UDim2.new(0, 196, 0, 210), 23)
	local bMenos = E.boton(vTr.cuerpo, "−", C.gris, UDim2.new(0, 54, 0, 48), UDim2.new(0, 18, 1, -130), 23)
	local lPrecio = E.texto(vTr.cuerpo, { Size = UDim2.new(0, 100, 0, 36), Position = UDim2.new(0, 78, 1, -126), Text = "$0", ZIndex = 23 }, "titulo")
	local bMas = E.boton(vTr.cuerpo, "+", C.verde, UDim2.new(0, 54, 0, 48), UDim2.new(0, 184, 1, -130), 23)
	local bPide = E.boton(vTr.cuerpo, "Pedir", C.azul, UDim2.new(0, 190, 0, 54), UDim2.new(0, 252, 1, -134), 23)
	local bNo = E.boton(vTr.cuerpo, "No vender", C.rojo, UDim2.new(0, 150, 0, 54), UDim2.new(1, -168, 1, -134), 23)
	local trAbierto = false
	local function botonesTrato(si) for _, b in ipairs({ bAcepta, bMenos, bMas, bPide, bNo }) do b.Visible = si end; lPrecio.Visible = si end
	local function pintarTrato(t)
		trAbierto = true
		botonesTrato(true)
		vaciar(trArte)
		if t.clave then
			carta(trArte, t.clave, 160, 224, 24)
		else
			local s = Sobres.datos.sobres[t.pack]
			local f = Instance.new("Frame"); f.Size = UDim2.new(0, 150, 0, 210); f.BackgroundColor3 = Color3.fromHex((string.gsub(s.color, "#", ""))); f.ZIndex = 24; f.Parent = trArte; E.redondo(f, 16)
			E.texto(f, { Size = UDim2.new(1, -16, 0.5, 0), Position = UDim2.new(0, 8, 0.25, 0), Text = "📦\n" .. s.corto, ZIndex = 25 }, "hud")
			if ArteSobres[t.pack] then
				f.BackgroundTransparency = 1
				local im = Instance.new("ImageLabel"); im.Size = UDim2.fromScale(1, 1); im.BackgroundTransparency = 1; im.ScaleType = Enum.ScaleType.Fit; im.Image = ArteSobres[t.pack]; im.ZIndex = 26; im.Parent = f
			end
			local n = Instance.new("TextLabel"); n.Size = UDim2.new(0, 54, 0, 32); n.Position = UDim2.new(1, -50, 1, -30); n.BackgroundColor3 = C.oro or Color3.fromRGB(255, 210, 61); n.TextColor3 = Color3.fromRGB(27, 21, 56)
			n.Font = Enum.Font.FredokaOne; n.TextScaled = true; n.Text = "×" .. t.n; n.ZIndex = 27; n.Parent = f; E.redondo(n, 10)
		end
		trNombre.Text = t.nombre
		trInfo.Text = string.format("🏪 En tu tienda vale ~$%s\n🎪 En este show suelen pagar $%s–$%s", fmt(t.tienda), fmt(t.lo), fmt(t.hi))
		trMsg.Text = t.msg or ("Te ofrece $" .. fmt(t.oferta))
		E.pintarBoton(bAcepta, C.verde, "Aceptar $" .. fmt(t.oferta))
		lPrecio.Text = "$" .. fmt(t.precio)
		E.pintarBoton(bPide, C.azul, "Pedir $" .. fmt(t.precio))
		if not vTr.visible() then vTr.abrir() end
	end
	local function venta(a)
		local r = pedir("venta", a)
		if not r then return end
		if r.trato then pintarTrato(r.trato) end
		if r.cerrado then
			trAbierto = false
			if r.final then -- deja ver la respuesta del visitante antes de cerrar
				trMsg.Text = r.final; botonesTrato(false)
				task.delay(1.8, function() if not trAbierto then vTr.cerrar() end end)
			else
				vTr.cerrar()
			end
		end
	end
	bAcepta.Activated:Connect(function() venta("acepta") end)
	bPide.Activated:Connect(function() venta("pide") end)
	bMenos.Activated:Connect(function() venta("menos") end)
	bMas.Activated:Connect(function() venta("mas") end)
	bNo.Activated:Connect(function() venta("no") end)
	vTr.alCerrar = function() if trAbierto then trAbierto = false; pedir("venta", "salir") end end

	-- ===================== Puesto de otro vendedor =====================
	local vPu = E.ventana(gui, "Puesto", "tienda", 780, 500, C.azul)
	local puLista = lista(vPu.cuerpo, UDim2.new(0, 330, 1, -58), UDim2.new(0, 14, 0, 44))
	local puArte = Instance.new("Frame"); puArte.Size = UDim2.new(0, 150, 0, 210); puArte.Position = UDim2.new(0, 360, 0, 48); puArte.BackgroundTransparency = 1; puArte.ZIndex = 23; puArte.Parent = vPu.cuerpo
	local puInfo = E.texto(vPu.cuerpo, { Size = UDim2.new(0, 240, 0, 120), Position = UDim2.new(0, 520, 0, 48), Text = "", TextWrapped = true, TextColor3 = C.tinta2, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 23 }, "cuerpo")
	local puMsg = E.texto(vPu.cuerpo, { Size = UDim2.new(0, 400, 0, 50), Position = UDim2.new(0, 360, 0, 266), Text = "", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
	local bCompra = E.boton(vPu.cuerpo, "Comprar", C.verde, UDim2.new(0, 190, 0, 54), UDim2.new(0, 360, 1, -76), 23)
	local bOMenos = E.boton(vPu.cuerpo, "−", C.gris, UDim2.new(0, 50, 0, 46), UDim2.new(0, 360, 1, -140), 23)
	local lOferta = E.texto(vPu.cuerpo, { Size = UDim2.new(0, 90, 0, 32), Position = UDim2.new(0, 414, 1, -134), Text = "$0", ZIndex = 23 }, "titulo")
	local bOMas = E.boton(vPu.cuerpo, "+", C.verde, UDim2.new(0, 50, 0, 46), UDim2.new(0, 508, 1, -140), 23)
	local bOfrece = E.boton(vPu.cuerpo, "Ofrecer", C.azul, UDim2.new(0, 190, 0, 54), UDim2.new(0, 566, 1, -144), 23)
	local puActual, sel, oferta
	local function pintarPuesto(pu, msg)
		puActual = pu
		vPu.titulo.Text = "🛒 " .. pu.nombre
		if not sel or not pu.items[sel] or (pu.items[sel].vendido and not msg) then
			sel = nil
			for k, it in ipairs(pu.items) do if not it.vendido then sel = k; break end end
		end
		vaciar(puLista)
		for k, it in ipairs(pu.items) do
			local f = Instance.new("TextButton"); f.Text = ""; f.Size = UDim2.new(1, -8, 0, 92); f.BackgroundColor3 = k == sel and C.filaVerde or C.fila; f.LayoutOrder = k; f.ZIndex = 22; f.Parent = puLista; E.redondo(f, E.R.fila)
			local img = carta(f, it.clave, 56, 78, 23); img.Position = UDim2.new(0, 8, 0.5, -39)
			if it.nota > 0 then E.borde(img, Grados.color(it.nota), 4) end
			E.texto(f, { Size = UDim2.new(1, -80, 0, 22), Position = UDim2.new(0, 72, 0, 10), Text = it.nombre .. (it.nota > 0 and ("  🏅" .. it.nota .. "/10") or ""), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
			E.texto(f, { Size = UDim2.new(1, -80, 0, 16), Position = UDim2.new(0, 72, 0, 38), Text = it.vendido and "✓ Ya es tuya" or ("Pide $" .. fmt(it.pide)), TextColor3 = it.vendido and C.verdeSombra or C.tinta, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			E.texto(f, { Size = UDim2.new(1, -80, 0, 16), Position = UDim2.new(0, 72, 0, 60), Text = it.tengo > 0 and ("LA TIENES (" .. it.tengo .. ")") or "⭐ TE FALTA", TextColor3 = it.tengo > 0 and C.tinta2 or C.naranja, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
			f.Activated:Connect(function() sel = k; oferta = nil; pintarPuesto(puActual) end)
		end
		vaciar(puArte)
		local it = sel and pu.items[sel]
		if not it then
			puInfo.Text = "¡Ya le compraste todo!"; puMsg.Text = "«Gracias, vuelve pronto»"
			for _, b in ipairs({ bCompra, bOMenos, bOMas, bOfrece }) do b.Visible = false end
			lOferta.Visible = false
		else
			carta(puArte, it.clave, 150, 210, 24)
			puInfo.Text = string.format("%s\n📊 Vale $%s\n%s", it.rareza, fmt(it.valor), it.tengo > 0 and ("✅ Ya la tienes (" .. it.tengo .. ")") or "⭐ ¡Te falta para tu álbum!")
			puMsg.Text = msg or (it.enojado and ("«Ya no te rebajo nada. Si la quieres, son $" .. fmt(it.pide) .. "»") or ("«Esa te la dejo en $" .. fmt(it.pide) .. "»"))
			oferta = math.min(it.pide, oferta or bajar(it.pide))
			bCompra.Visible = not it.vendido; E.pintarBoton(bCompra, C.verde, "Comprar $" .. fmt(it.pide))
			local regatea = not it.vendido and not it.enojado
			for _, b in ipairs({ bOMenos, bOMas, bOfrece }) do b.Visible = regatea end
			lOferta.Visible = regatea; lOferta.Text = "$" .. fmt(oferta)
			E.pintarBoton(bOfrece, C.azul, "Ofrecer $" .. fmt(oferta))
		end
		if not vPu.visible() then vPu.abrir() end
	end
	local function comprar(modo)
		if not puActual or not sel then return end
		local r = pedir("comprar", puActual.i, { k = sel, modo = modo, oferta = oferta })
		if r and r.puesto then oferta = nil; pintarPuesto(r.puesto, r.msg) end
	end
	bCompra.Activated:Connect(function() comprar("compra") end)
	bOfrece.Activated:Connect(function() comprar("ofrece") end)
	bOMenos.Activated:Connect(function() if oferta then oferta = bajar(oferta); lOferta.Text = "$" .. fmt(oferta); E.pintarBoton(bOfrece, C.azul, "Ofrecer $" .. fmt(oferta)) end end)
	bOMas.Activated:Connect(function()
		local it = puActual and sel and puActual.items[sel]
		if oferta and it then oferta = math.min(it.pide, subir(oferta)); lOferta.Text = "$" .. fmt(oferta); E.pintarBoton(bOfrece, C.azul, "Ofrecer $" .. fmt(oferta)) end
	end)

	-- ===================== Torneo del show: cuadro de 8 =====================
	local vTo = E.ventana(gui, "🏆 Torneo del show", "duelo", 860, 560, C.morado)
	local toCuerpo = Instance.new("Frame"); toCuerpo.Size = UDim2.new(1, -28, 1, -56); toCuerpo.Position = UDim2.new(0, 14, 0, 44); toCuerpo.BackgroundTransparency = 1; toCuerpo.ZIndex = 22; toCuerpo.Parent = vTo.cuerpo
	local function pintarTorneo(v)
		vaciar(toCuerpo)
		-- Cuadro: 4 columnas (cuartos, semis, final, campeón)
		local cols = { "Cuartos", "Semifinal", "Final", "Campeón" }
		local CW, CH = 118, 30
		local rondas = v.rondas or { { 1, 2, 3, 4, 5, 6, 7, 8 } }
		local jug = v.jug or { "Tú", "?", "?", "?", "?", "?", "?", "?" }
		for c = 1, 4 do
			local x = (c - 1) * (CW + 16)
			E.texto(toCuerpo, { Size = UDim2.new(0, CW, 0, 20), Position = UDim2.new(0, x, 0, 0), Text = cols[c], TextColor3 = C.tinta2, ZIndex = 23 }, "cuerpo")
			local n = 8 / 2 ^ (c - 1)
			local lista = rondas[c]
			local alto = 330
			for k = 1, n do
				local y = 26 + (k - 0.5) * (alto / n) - CH / 2
				local id = lista and lista[k]
				local esTu = id == 1
				local perdio = id and rondas[c + 1] and not table.find(rondas[c + 1], id)
				local f = Instance.new("Frame"); f.Size = UDim2.new(0, CW, 0, CH); f.Position = UDim2.new(0, x, 0, y); f.ZIndex = 23; f.Parent = toCuerpo; E.redondo(f, 8)
				f.BackgroundColor3 = (c == 4 and id) and C.oro or esTu and (perdio and C.rojo or C.verde) or (perdio and C.gris or C.fila)
				E.texto(f, { Size = UDim2.new(1, -10, 1, -6), Position = UDim2.new(0, 5, 0, 3), Text = id and ((c == 4 and "🏆 " or "") .. jug[id]) or "—", TextColor3 = (esTu or (c == 4 and id)) and Color3.new(1, 1, 1) or C.tinta, ZIndex = 24, TextXAlignment = Enum.TextXAlignment.Left }, "cuerpo")
				if c < 4 then -- línea hacia la siguiente ronda
					local l = Instance.new("Frame"); l.Size = UDim2.new(0, 16, 0, 2); l.Position = UDim2.new(0, x + CW, 0, y + CH / 2); l.BackgroundColor3 = C.gris; l.BorderSizePixel = 0; l.ZIndex = 22; l.Parent = toCuerpo
				end
			end
		end
		-- Premio, inscripción y botón
		local px = 4 * (CW + 16)
		local pr = v.premio
		local tarj = Instance.new("Frame"); tarj.Size = UDim2.new(1, -px, 0, 360); tarj.Position = UDim2.new(0, px, 0, 0); tarj.BackgroundColor3 = C.fila; tarj.ZIndex = 22; tarj.Parent = toCuerpo; E.redondo(tarj, 14)
		E.texto(tarj, { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.new(0, 8, 0, 8), Text = "🎁 Premio del campeón", ZIndex = 23 }, "titulo")
		local img = carta(tarj, pr.clave, 96, 134, 24); img.Position = UDim2.new(0, 10, 0, 40)
		local et = Instance.new("TextLabel"); et.Size = UDim2.new(0, 96, 0, 22); et.Position = UDim2.new(0, 10, 0, 176); et.BackgroundColor3 = Grados.color(pr.nota); et.TextColor3 = Color3.new(1, 1, 1)
		et.Font = Enum.Font.FredokaOne; et.TextScaled = true; et.Text = "🏅 " .. pr.nota .. "/10"; et.ZIndex = 25; et.Parent = tarj; E.redondo(et, 6)
		E.texto(tarj, { Size = UDim2.new(1, -124, 0, 150), Position = UDim2.new(0, 116, 0, 40), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 23, TextColor3 = C.tinta2,
			Text = string.format("%s gradeada %d/10 (vale ~$%s)\n+ $%d en efectivo\n\n🥈 Subcampeón: $%d + sobre Origen\n\nTotal del premio: ~$%s", pr.nombre, pr.nota, fmt(pr.valor), pr.dinero, pr.segundo, fmt(pr.total)) }, "cuerpo")
		local estadoTxt, color
		if not v.inscrito then estadoTxt = "Inscripción gratis · 8 jugadores · 3 rondas"; color = C.tinta
		elseif v.estado == "jugando" then estadoTxt = "Te toca: " .. v.rondasNombres[v.ronda]; color = C.verdeSombra
		elseif v.estado == "campeon" then estadoTxt = "🏆 ¡CAMPEÓN DEL TORNEO! El premio va a tu vitrina"; color = C.verdeSombra
		elseif v.estado == "subcampeon" then estadoTxt = "🥈 Subcampeón: perdiste la final"; color = C.naranjaSombra
		else estadoTxt = "❌ Quedaste eliminado. Así terminó el torneo."; color = C.rojoSombra end
		E.texto(tarj, { Size = UDim2.new(1, -16, 0, 50), Position = UDim2.new(0, 8, 0, 208), Text = estadoTxt, TextWrapped = true, TextColor3 = color, ZIndex = 23 }, "titulo")
		if not v.inscrito and not v.terminado then
			local b = E.boton(tarj, "Inscribirme gratis", C.verde, UDim2.new(1, -20, 0, 54), UDim2.new(0, 10, 1, -66), 23)
			b.Activated:Connect(function() local r = pedir("torneoInscribir"); if r and r.torneo then pintarTorneo(r.torneo) end end)
		elseif v.estado == "jugando" then
			local b = E.boton(tarj, "⚔️ Jugar " .. v.rondasNombres[v.ronda], C.naranja, UDim2.new(1, -20, 0, 54), UDim2.new(0, 10, 1, -66), 23)
			b.Activated:Connect(function() local r = pedir("torneoJugar"); if r and r.ok then vTo.cerrar() end end)
		end
		-- Tus cartas
		E.texto(toCuerpo, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0, 368), Text = "🃏 Juegas con tus 5 cartas más fuertes (o el mazo que armaste en 🏘️ La calle):", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "titulo")
		for i, k in ipairs(v.mazo or {}) do
			local c = carta(toCuerpo, k, 76, 106, 24); c.Position = UDim2.new(0, (i - 1) * 86, 0, 394)
		end
		if not vTo.visible() then vTo.abrir() end
	end

	-- ===================== Resumen al terminar =====================
	local vFin = E.ventana(gui, "Card Show", "cardshow", 520, 500, C.naranja)
	local finLista = lista(vFin.cuerpo, UDim2.new(1, -28, 1, -140), UDim2.new(0, 14, 0, 44))
	local bVolver = E.boton(vFin.cuerpo, "🚐 Volver a mi tienda", C.verde, UDim2.new(0, 280, 0, 60), UDim2.new(0.5, -140, 1, -80), 23)
	local function fila(t, valor, color, orden)
		local f = E.fila(finLista, 44, 22); f.LayoutOrder = orden
		E.texto(f, { Size = UDim2.new(0.62, -14, 1, -14), Position = UDim2.new(0, 14, 0, 7), Text = t, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 }, "cuerpo")
		E.texto(f, { Size = UDim2.new(0.38, -14, 1, -12), Position = UDim2.new(0.62, 0, 0, 6), Text = valor, TextColor3 = color or C.tinta, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 23 }, "titulo")
	end
	local function pintarFin(r)
		contB.Visible = false
		trAbierto = false; vTr.cerrar(); vPu.cerrar(); vTo.cerrar()
		vFin.titulo.Text = "🎪 " .. r.nombre
		vaciar(finLista)
		fila("Ventas en tu stand", tostring(r.ventas), nil, 1)
		fila("Dinero de ventas", "+$" .. fmt(r.vendido), C.verdeSombra, 2)
		if r.ventas > 0 then fila("Sobre el valor de tienda", (r.sobreValor >= 0 and "+$" or "−$") .. fmt(math.abs(r.sobreValor)), r.sobreValor >= 0 and C.verdeSombra or C.rojoSombra, 3) end
		fila("Compras a otros vendedores", r.compras .. " · −$" .. fmt(r.gastado), nil, 4)
		fila("Inscripción del stand", "−$" .. fmt(r.cuota), C.rojoSombra, 5)
		if r.torneo then fila("Torneo", r.torneo, nil, 6) end
		fila("Reputación ganada", "+" .. r.rep .. " ⭐ (total " .. r.repTotal .. ")", C.verdeSombra, 7)
		fila("Regresan a tu tienda", r.quedan .. " artículo(s)", nil, 8)
		if r.ciudades then texto(finLista, "¡Con tu reputación ya te invitan a shows en otras ciudades!", 9, 24, "titulo", C.verdeSombra) end
		vFin.abrir()
	end
	bVolver.Activated:Connect(function() local r = pedir("volver"); if r then contB.Visible = false; vFin.cerrar(); ui.aviso("🏪 De regreso en tu tienda: ya es un día nuevo", "bien") end end)
	vFin.alCerrar = function() task.defer(function() if not vFin.visible() then pedir("volver") end end) end

	-- ===================== Eventos del servidor =====================
	Remotos.CardShowEv.OnClientEvent:Connect(function(que, a)
		if que == "estado" then
			if not contB.Visible then Musica.contexto("show") end
			contB.Visible = true
			local m = math.floor(a.restante / 60)
			lShow.Text = string.format("🎪 %s · ⏱ %d:%02d", a.nombre, m, a.restante % 60)
			lShow2.Text = a.cerrando and "🔔 Cerrando: atiende a los últimos" or string.format("Vendido $%s (%d) · 🙋 %d esperando en tu stand", fmt(a.vendido), a.ventas, a.esperando)
		elseif que == "atender" then
			local r = pedir("atender")
			if r and r.trato then pintarTrato(r.trato) end
		elseif que == "abrirPuesto" then
			sel = nil; oferta = nil
			local r = pedir("puesto", a)
			if r and r.puesto then pintarPuesto(r.puesto) end
		elseif que == "torneo" or que == "torneoAct" then
			pintarTorneo(a)
		elseif que == "fin" then
			pintarFin(a)
		elseif que == "salir" then
			contB.Visible = false; trAbierto = false; vTr.cerrar(); vPu.cerrar(); vTo.cerrar()
			Musica.contexto("tienda")
		end
	end)

	return api
end

return CardShow
