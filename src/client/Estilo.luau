--!nocheck
-- Guía de diseño en código (ver docs/Guia_de_Diseno.html). TODA pantalla nueva usa estas piezas
-- para que el juego se vea igual en todos lados: tarjetas blancas, listones de título, botones con relieve,
-- íconos ilustrados y texto con contorno sobre el mundo 3D.
local TweenService = game:GetService("TweenService")
local Iconos = require(script.Parent:WaitForChild("Iconos"))

local E = {}

-- ===== Colores =====
E.C = {
	tarjeta = Color3.fromRGB(255, 255, 255),
	fila = Color3.fromRGB(243, 240, 252),      -- renglones y cajitas dentro de una tarjeta
	filaVerde = Color3.fromRGB(226, 248, 236),
	tinta = Color3.fromRGB(32, 25, 66),        -- texto principal
	tinta2 = Color3.fromRGB(112, 104, 146),    -- texto secundario
	marca = Color3.fromRGB(108, 60, 224),      -- morado de Criaturas
	oro = Color3.fromRGB(255, 196, 46),
	verde = Color3.fromRGB(46, 196, 110), verdeSombra = Color3.fromRGB(28, 140, 76),
	azul = Color3.fromRGB(59, 139, 240), azulSombra = Color3.fromRGB(36, 96, 190),
	rojo = Color3.fromRGB(240, 80, 110), rojoSombra = Color3.fromRGB(176, 44, 74),
	naranja = Color3.fromRGB(255, 138, 61), naranjaSombra = Color3.fromRGB(204, 95, 26),
	morado = Color3.fromRGB(155, 92, 246), moradoSombra = Color3.fromRGB(109, 59, 196),
	gris = Color3.fromRGB(196, 190, 215), grisSombra = Color3.fromRGB(150, 143, 175),
	velo = Color3.fromRGB(20, 14, 40),         -- oscurecer el fondo detrás de una ventana
}
local SOMBRA = { [E.C.verde] = E.C.verdeSombra, [E.C.azul] = E.C.azulSombra, [E.C.rojo] = E.C.rojoSombra, [E.C.naranja] = E.C.naranjaSombra, [E.C.morado] = E.C.moradoSombra, [E.C.gris] = E.C.grisSombra }

-- ===== Letras =====
E.F = { titulo = Enum.Font.FredokaOne, cuerpo = Enum.Font.GothamBold, numero = Enum.Font.FredokaOne }

-- ===== Medidas =====
E.R = { tarjeta = 22, fila = 14, boton = 16 }

function E.redondo(o, r) local c = Instance.new("UICorner"); c.CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r or 12); c.Parent = o; return c end
function E.borde(o, color, grosor) local s = Instance.new("UIStroke"); s.Color = color; s.Thickness = grosor or 2; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = o; return s end
function E.relleno(o, px) local p = Instance.new("UIPadding"); for _, k in ipairs({ "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" }) do p[k] = UDim.new(0, px) end; p.Parent = o; return p end

-- Texto. estilo: "titulo" | "cuerpo" | "numero" | "hud" (blanco con contorno, para ponerlo sobre el mundo)
function E.texto(padre, props, estilo)
	local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.TextScaled = true
	t.Font = (estilo == "cuerpo" and E.F.cuerpo) or E.F.titulo
	t.TextColor3 = estilo == "hud" and Color3.new(1, 1, 1) or E.C.tinta
	for k, v in pairs(props) do t[k] = v end
	if estilo == "hud" then local s = Instance.new("UIStroke"); s.Color = E.C.tinta; s.Thickness = 2.5; s.Parent = t end
	t.Parent = padre
	return t
end

-- Tarjeta blanca con sombra suave. Devuelve (contenedor, cuerpo): se posiciona el contenedor y se llena el cuerpo.
function E.tarjeta(padre, size, pos, z)
	z = z or 20
	local cont = Instance.new("Frame"); cont.Size = size; cont.Position = pos; cont.BackgroundTransparency = 1; cont.ZIndex = z; cont.Parent = padre
	local sombra = Instance.new("Frame"); sombra.Size = UDim2.new(1, 0, 1, 0); sombra.Position = UDim2.new(0, 0, 0, 6); sombra.BackgroundColor3 = Color3.new(0, 0, 0); sombra.BackgroundTransparency = 0.78; sombra.ZIndex = z; sombra.Parent = cont
	E.redondo(sombra, E.R.tarjeta)
	local cuerpo = Instance.new("Frame"); cuerpo.Name = "Cuerpo"; cuerpo.Size = UDim2.fromScale(1, 1); cuerpo.BackgroundColor3 = E.C.tarjeta; cuerpo.ZIndex = z + 1; cuerpo.Parent = cont
	E.redondo(cuerpo, E.R.tarjeta); E.borde(cuerpo, Color3.fromRGB(230, 224, 248), 2)
	return cont, cuerpo
end

-- Listón de título que sobresale de la orilla de arriba de una tarjeta, con ícono
function E.liston(cont, texto, color, icono, z)
	z = z or 30
	local l = Instance.new("Frame"); l.Name = "Liston"; l.AnchorPoint = Vector2.new(0, 0.5); l.Position = UDim2.new(0, -14, 0, 4); l.Size = UDim2.new(0, 0, 0, 50)
	l.AutomaticSize = Enum.AutomaticSize.X; l.BackgroundColor3 = color or E.C.verde; l.ZIndex = z; l.Parent = cont
	E.redondo(l, 16); E.borde(l, Color3.new(1, 1, 1), 3)
	local g = Instance.new("UIGradient"); g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(215, 215, 215)); g.Rotation = 90; g.Parent = l
	local pd = Instance.new("UIPadding"); pd.PaddingLeft = UDim.new(0, icono and 58 or 18); pd.PaddingRight = UDim.new(0, 20); pd.Parent = l
	local t = E.texto(l, { Size = UDim2.new(0, 0, 1, -8), Position = UDim2.new(0, 0, 0, 4), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 30, Text = texto, ZIndex = z + 1 }, "hud")
	if icono then
		local ic = E.icono(l, icono, UDim2.new(0, 62, 0, 62), z + 2); ic.Position = UDim2.new(0, -64, 0.5, -31)
	end
	return l, t
end

-- Botón con relieve: una «cara» de color encima de su sombra; al tocarlo se hunde
function E.boton(padre, texto, color, size, pos, z)
	z = z or 22
	color = color or E.C.verde
	local b = Instance.new("TextButton"); b.Size = size; b.Position = pos or UDim2.new(); b.Text = ""; b.AutoButtonColor = false
	b.BackgroundColor3 = SOMBRA[color] or color:Lerp(Color3.new(0, 0, 0), 0.28); b.ZIndex = z; b.Parent = padre
	E.redondo(b, E.R.boton)
	local cara = Instance.new("Frame"); cara.Name = "Cara"; cara.Size = UDim2.new(1, 0, 1, -5); cara.BackgroundColor3 = color; cara.ZIndex = z; cara.Active = false; cara.Parent = b
	E.redondo(cara, E.R.boton)
	local brillo = Instance.new("UIGradient"); brillo.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(225, 225, 225)); brillo.Rotation = 90; brillo.Parent = cara
	local t = E.texto(cara, { Name = "Texto", Size = UDim2.new(1, -16, 1, -12), Position = UDim2.new(0, 8, 0, 6), Text = texto, ZIndex = z + 1 }, "hud")
	b.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then cara.Position = UDim2.new(0, 0, 0, 4) end
	end)
	b.InputEnded:Connect(function() cara.Position = UDim2.new() end)
	b.MouseLeave:Connect(function() cara.Position = UDim2.new() end)
	return b, t, cara
end
function E.pintarBoton(b, color, texto)
	local cara = b:FindFirstChild("Cara")
	if color then b.BackgroundColor3 = SOMBRA[color] or color:Lerp(Color3.new(0, 0, 0), 0.28); if cara then cara.BackgroundColor3 = color end end
	if texto and cara then cara.Texto.Text = texto end
end

-- Ícono ilustrado; si la imagen aún no tiene permiso o no carga, se ve el emoji de respaldo
local RESPALDO = { tienda = "🏪", sobres = "📦", album = "📒", gradeo = "🏅", misiones = "🎯", logros = "🏆", regalo = "🎁", construir = "🛠️", dinero = "💵", prueba = "🧪", empleado = "👷", nivel = "⭐", calle = "🏘️", duelo = "⚔️", intercambio = "🔁", cardshow = "🎪", temporada = "📅", gemas = "💠" }
function E.icono(padre, nombre, size, z)
	local f = Instance.new("Frame"); f.Size = size; f.BackgroundTransparency = 1; f.ZIndex = z or 22; f.Parent = padre
	local emoji = E.texto(f, { Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), Text = RESPALDO[nombre] or "⭐", ZIndex = (z or 22) }, "titulo")
	local img = Instance.new("ImageLabel"); img.Size = UDim2.fromScale(1, 1); img.BackgroundTransparency = 1; img.Image = Iconos[nombre] or ""; img.ScaleType = Enum.ScaleType.Fit; img.ZIndex = (z or 22) + 1; img.Parent = f
	task.spawn(function()
		task.wait(2)
		if img.IsLoaded then emoji.Visible = false end
		img:GetPropertyChangedSignal("IsLoaded"):Connect(function() if img.IsLoaded then emoji.Visible = false end end)
	end)
	return f
end

-- Globito rojo con número (avisos pendientes)
function E.globito(padre, z)
	local g = Instance.new("Frame"); g.Name = "Globito"; g.AnchorPoint = Vector2.new(0.5, 0.5); g.Size = UDim2.new(0, 26, 0, 26); g.Position = UDim2.new(1, -6, 0, 6)
	g.BackgroundColor3 = E.C.rojo; g.ZIndex = (z or 25); g.Visible = false; g.Parent = padre
	E.redondo(g, 13); E.borde(g, Color3.new(1, 1, 1), 2)
	local t = E.texto(g, { Size = UDim2.new(1, -6, 1, -6), Position = UDim2.new(0, 3, 0, 3), Text = "", ZIndex = (z or 25) + 1 }, "hud")
	return function(n)
		g.Visible = (n or 0) > 0
		t.Text = (n or 0) > 9 and "9+" or tostring(n or 0)
	end
end

-- Ventana estándar: velo oscuro, tarjeta centrada, listón con ícono y botón X. Devuelve una tabla.
function E.ventana(gui, titulo, icono, ancho, alto, color)
	local velo = Instance.new("TextButton"); velo.Text = ""; velo.AutoButtonColor = false; velo.Size = UDim2.fromScale(1, 1); velo.BackgroundColor3 = E.C.velo; velo.BackgroundTransparency = 0.45; velo.Visible = false; velo.ZIndex = 18; velo.Parent = gui
	local cont, cuerpo = E.tarjeta(velo, UDim2.new(0, ancho, 0, alto), UDim2.new(0.5, -ancho / 2, 0.5, -alto / 2 + 16), 20)
	local _, lTitulo = E.liston(cont, titulo, color or E.C.verde, icono, 30)
	local x = E.boton(cont, "X", E.C.rojo, UDim2.new(0, 48, 0, 48), UDim2.new(1, -30, 0, -22), 32)
	local esc = Instance.new("UIScale"); esc.Parent = cont
	local v = { velo = velo, cont = cont, cuerpo = cuerpo, titulo = lTitulo }
	function v.abrir()
		velo.Visible = true; esc.Scale = 0.85
		TweenService:Create(esc, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		if v.alAbrir then v.alAbrir() end
	end
	function v.cerrar() velo.Visible = false; if v.alCerrar then v.alCerrar() end end
	function v.visible() return velo.Visible end
	x.Activated:Connect(v.cerrar)
	return v
end

-- Renglón dentro de una tarjeta (fondo lavanda, esquinas redondas)
function E.fila(padre, alto, z, color)
	local f = Instance.new("Frame"); f.Size = UDim2.new(1, 0, 0, alto); f.BackgroundColor3 = color or E.C.fila; f.ZIndex = z or 22; f.Parent = padre
	E.redondo(f, E.R.fila)
	return f
end

-- Barra de progreso
function E.barra(padre, size, pos, color, z)
	local fondo = Instance.new("Frame"); fondo.Size = size; fondo.Position = pos; fondo.BackgroundColor3 = Color3.fromRGB(226, 222, 240); fondo.ZIndex = z or 22; fondo.Parent = padre
	E.redondo(fondo, UDim.new(1, 0))
	local lleno = Instance.new("Frame"); lleno.Size = UDim2.fromScale(0, 1); lleno.BackgroundColor3 = color or E.C.azul; lleno.ZIndex = (z or 22) + 1; lleno.Parent = fondo
	E.redondo(lleno, UDim.new(1, 0))
	return function(frac) TweenService:Create(lleno, TweenInfo.new(0.3), { Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1) }):Play() end
end

return E
