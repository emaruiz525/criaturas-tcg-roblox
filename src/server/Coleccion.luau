--!nocheck
-- Colección fuera de los sobres: gradeo, vitrina y mesa de sueltas.
-- Reglas copiadas de la versión web (fase3.js y Game.js) para que el juego se sienta igual:
--   · Gradeo por servicio: Económico $2 / 3 días, Estándar $4 / 2 días, Exprés $10 / 1 día (nivel 4).
--   · Nota de 1 a 10 con las mismas probabilidades y multiplicadores; no se gradean comunes ni trofeos; máximo 5 a la vez.
--   · Al regresar: «A la vitrina» (máximo 6) o «Vender ya» al 55 %.
--   · Mesa de sueltas: máximo 6, precio redondeado a $0.50.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sobres = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Sobres"))

local Coleccion = {}

Coleccion.SERVICIOS = {
	{ id = "eco", nombre = "Económico", icono = "🐢", costo = 2, dias = 3 },
	{ id = "std", nombre = "Estándar", icono = "📬", costo = 4, dias = 2 },
	{ id = "exp", nombre = "Exprés", icono = "⚡", costo = 10, dias = 1, nivel = 4 },
}
Coleccion.MULT = { [1] = 0.4, [2] = 0.5, [3] = 0.6, [4] = 0.75, [5] = 0.85, [6] = 1, [7] = 1.2, [8] = 1.6, [9] = 2.5, [10] = 5 }
Coleccion.ETIQUETA = { [10] = "Gema perfecta", [9] = "Impecable", [8] = "Casi impecable", [7] = "Excelente", [6] = "Muy buena", [5] = "Buena", [4] = "Aceptable", [3] = "Usada", [2] = "Maltratada", [1] = "Dañada" }
local PROB_NOTA = { { 10, 0.06 }, { 9, 0.2 }, { 8, 0.28 }, { 7, 0.2 }, { 6, 0.12 }, { 5, 0.07 }, { 4, 0.04 }, { 3, 0.02 }, { 2, 0.007 }, { 1, 0.003 } }
Coleccion.VENTA_RAPIDA = 0.55
Coleccion.MAX_GRADEO = 5
Coleccion.MAX_MESA = 8
Coleccion.MAX_VITRINA = 6
-- Con la Zona de coleccionistas (7.11b) caben más: vitrina 2 (+6 gradeadas) y mesa de sueltas 2 (+8 cartas)
function Coleccion.maxVitrina(p) return Coleccion.MAX_VITRINA + ((p.muebles and p.muebles.vitrina2) and 6 or 0) end
function Coleccion.maxMesa(p) return Coleccion.MAX_MESA + ((p.muebles and p.muebles.mesaSueltas2) and 8 or 0) end

local function r2(v) return math.floor(v * 100 + 0.5) / 100 end
local function r05(v) return math.max(0.5, math.floor(v * 2 + 0.5) / 2) end
Coleccion.r2, Coleccion.r05 = r2, r05
-- $5 → "5", $0.5 → "0.50", $12.3 → "12.30"
function Coleccion.fmt(v) if math.abs(v - math.floor(v)) < 0.001 then return tostring(math.floor(v)) end return string.format("%.2f", v) end

local function notaAlAzar()
	local r, acc = math.random(), 0
	for _, par in ipairs(PROB_NOTA) do acc += par[2]; if r < acc then return par[1] end end
	return 8
end

-- Valor de la carta suelta (web: singleValue, sin los efectos de mercado que llegan después)
function Coleccion.valorSuelta(clave) return math.max(0.1, math.floor(Sobres.info(clave).valor * 10 + 0.5) / 10) end
function Coleccion.valorGradeada(clave, nota) return math.floor(Sobres.info(clave).valor * (Coleccion.MULT[nota] or 1) * 10 + 0.5) / 10 end
function Coleccion.ventaRapida(v) return math.max(0.5, math.floor(v * Coleccion.VENTA_RAPIDA * 2) / 2) end
-- Toda carta se puede vender: el precio mínimo es $0.50, así que se compara contra al menos $0.50, y la peor probabilidad es 10 %
function Coleccion.probVenta(precio, valor) return math.clamp((1.6 - precio / math.max(valor, 0.5)) / 0.7, 0.1, 1) end

local function asegurar(p)
	p.gradeando = p.gradeando or {}
	p.gradeListas = p.gradeListas or {}
	p.mesa = p.mesa or {}
	p.vitrina = p.vitrina or {}
	p.sigId = p.sigId or 1
	p.tienda = p.tienda or { estante = 0, bodega = 0, dia = 1 }
	-- Datos de la prueba anterior (gradeo por minutos y lista «gradeadas»): se pasan al formato nuevo
	if p.gradeadas then
		local enVit = {}
		for _, v in ipairs(p.vitrina) do if type(v) == "number" then enVit[v] = true end end
		local nuevaVit = {}
		for _, v in ipairs(p.vitrina) do if type(v) == "table" then table.insert(nuevaVit, v) end end
		for _, g in ipairs(p.gradeadas) do
			local item = { id = g.id, clave = g.clave, nota = g.nota, valor = Coleccion.valorGradeada(g.clave, g.nota) }
			if enVit[g.id] and #nuevaVit < Coleccion.maxVitrina(p) then table.insert(nuevaVit, item) else table.insert(p.gradeListas, item) end
		end
		p.vitrina = nuevaVit
		p.gradeadas = nil
	end
	for _, g in ipairs(p.gradeando) do
		if g.fin and not g.listoDia then g.listoDia = p.tienda.dia; g.tier = "std"; g.fin = nil end
	end
	for i = #p.mesa, 1, -1 do
		local m = p.mesa[i]
		m.precio = r05(m.precio or Coleccion.valorSuelta(m.clave))
	end
end
Coleccion.asegurar = asegurar

function Coleccion.estado(p)
	asegurar(p)
	return {
		coleccion = p.coleccion, gradeando = p.gradeando, gradeListas = p.gradeListas, mesa = p.mesa, vitrina = p.vitrina,
		dia = p.tienda.dia, nivel = p.nivel, servicios = Coleccion.SERVICIOS, etiquetas = Coleccion.ETIQUETA, mult = Coleccion.MULT,
		maxVitrina = Coleccion.maxVitrina(p), maxMesa = Coleccion.maxMesa(p), maxGradeo = Coleccion.MAX_GRADEO,
		probNota = PROB_NOTA, paquete = #(p.paquete or {}),
	}
end

local function quitarCopia(p, clave)
	local n = p.coleccion[clave] or 0
	if n <= 0 then return false end
	if n == 1 then p.coleccion[clave] = nil else p.coleccion[clave] = n - 1 end
	return true
end

function Coleccion.gradear(p, clave, servicio)
	asegurar(p)
	if typeof(clave) ~= "string" then return false, "Carta inválida" end
	local s
	for _, x in ipairs(Coleccion.SERVICIOS) do if x.id == servicio then s = x end end
	if not s then return false, "Elige un servicio" end
	local r = Sobres.info(clave).rareza
	if r == "comun" or r == "trofeo" then return false, "Las comunes y los trofeos no se gradean" end
	if #p.gradeando >= Coleccion.MAX_GRADEO then return false, "Ya tienes 5 cartas en gradeo" end
	if s.nivel and (p.nivel or 1) < s.nivel then return false, "El servicio Exprés se desbloquea en el nivel " .. s.nivel end
	if p.dinero < s.costo then return false, "No te alcanza" end
	if not quitarCopia(p, clave) then return false, "No tienes esa carta" end
	p.dinero = r2(p.dinero - s.costo)
	table.insert(p.gradeando, { clave = clave, listoDia = p.tienda.dia + s.dias, tier = s.id })
	return true, { dia = p.tienda.dia + s.dias, nombre = s.nombre }
end

-- Al abrir el día regresan los gradeos listos (con su nota)
function Coleccion.revisar(p)
	asegurar(p)
	local n = 0
	for i = #p.gradeando, 1, -1 do
		local g = p.gradeando[i]
		if g.listoDia <= p.tienda.dia then
			table.remove(p.gradeando, i)
			local nota = notaAlAzar()
			table.insert(p.gradeListas, { id = p.sigId, clave = g.clave, nota = nota, valor = Coleccion.valorGradeada(g.clave, nota) })
			p.paquete = p.paquete or {}
			table.insert(p.paquete, p.sigId) -- llegan en un paquete que el jugador abre para ver las calificaciones
			p.sigId += 1; n += 1
		end
	end
	return n
end

-- Abrir el paquete de gradeo: regresa las cartas con su calificación (siguen en «gradeadas listas» para decidir)
function Coleccion.abrirPaquete(p)
	asegurar(p)
	local ids = p.paquete or {}
	if #ids == 0 then return false, "No tienes paquetes por abrir" end
	local items = {}
	for _, id in ipairs(ids) do
		for _, g in ipairs(p.gradeListas) do if g.id == id then table.insert(items, { clave = g.clave, nota = g.nota, valor = g.valor }) end end
		for _, g in ipairs(p.vitrina) do if g.id == id then table.insert(items, { clave = g.clave, nota = g.nota, valor = g.valor }) end end
	end
	p.paquete = {}
	return true, items
end

-- Decidir qué hacer con una gradeada que regresó
function Coleccion.resolver(p, id, decision)
	asegurar(p)
	local idx
	for i, g in ipairs(p.gradeListas) do if g.id == id then idx = i end end
	if not idx then return false, "Esa carta ya no está" end
	local g = p.gradeListas[idx]
	if decision == "vitrina" then
		if #p.vitrina >= Coleccion.maxVitrina(p) then return false, "La vitrina ya está llena" end
		table.remove(p.gradeListas, idx); table.insert(p.vitrina, g)
		return true, { texto = "🏅 A la vitrina: los coleccionistas vienen por ella" }
	elseif decision == "vender" then
		table.remove(p.gradeListas, idx)
		local v = Coleccion.ventaRapida(g.valor)
		p.dinero = r2(p.dinero + v)
		return true, { texto = string.format("💰 Vendida al momento por $%s", tostring(v)) }
	end
	return false, "Decisión inválida"
end

function Coleccion.ponerEnMesa(p, clave, mult)
	asegurar(p)
	if #p.mesa >= Coleccion.maxMesa(p) then return false, "La mesa ya está llena (" .. Coleccion.maxMesa(p) .. "): quita una o espera a que se vendan" end
	if mult ~= 0.8 and mult ~= 1 and mult ~= 1.3 then return false, "Precio inválido" end
	if Sobres.info(clave).rareza == "trofeo" then return false, "Los trofeos no se venden" end
	if not quitarCopia(p, clave) then return false, "No tienes esa carta" end
	table.insert(p.mesa, { clave = clave, precio = r05(Coleccion.valorSuelta(clave) * mult) })
	return true
end

function Coleccion.quitarDeMesa(p, i)
	asegurar(p)
	local m = table.remove(p.mesa, i)
	if not m then return false, "Esa carta ya no está" end
	p.coleccion[m.clave] = (p.coleccion[m.clave] or 0) + 1
	return true
end

-- Coleccionista (web: decideAtVitrina): elige la gradeada más valiosa; si cabe en su presupuesto, se la lleva
function Coleccion.compraColeccionista(p)
	asegurar(p)
	if #p.vitrina == 0 then return nil, "vacia" end
	local mejor, idx = nil, nil
	for i, g in ipairs(p.vitrina) do if not mejor or g.valor > mejor.valor then mejor, idx = g, i end end
	local presupuesto = (20 + math.random() * 300) * ((p.nivel or 1) >= 8 and 1.6 or 1)
	if mejor.valor > presupuesto then return nil, "cara" end
	table.remove(p.vitrina, idx)
	return { tipo = "vitrina", g = mejor, precio = mejor.valor, nombre = Sobres.info(mejor.clave).carta.nombre .. " " .. mejor.nota .. "/10", clave = mejor.clave }
end

-- Cliente de sueltas (web: decideAtMesa): acepta las que estén a buen precio y se lleva una al azar
function Coleccion.compraSueltas(p)
	asegurar(p)
	if #p.mesa == 0 then return nil end
	local opciones = {}
	for i, m in ipairs(p.mesa) do
		if m.precio <= Coleccion.valorSuelta(m.clave) * (0.9 + math.random() * 0.7) then table.insert(opciones, i) end
	end
	if #opciones == 0 then return nil end
	local i = opciones[math.random(1, #opciones)]
	local m = table.remove(p.mesa, i)
	return { tipo = "mesa", m = m, precio = m.precio, nombre = Sobres.info(m.clave).carta.nombre, clave = m.clave }
end

-- Si el cliente se va sin pagar, la carta regresa a su lugar
function Coleccion.devolver(p, compra)
	if not compra then return end
	if compra.tipo == "mesa" then table.insert(p.mesa, compra.m)
	elseif compra.tipo == "vitrina" then table.insert(p.vitrina, compra.g) end
end

return Coleccion
