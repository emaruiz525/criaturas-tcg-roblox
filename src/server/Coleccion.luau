--!nocheck
-- Colección del jugador fuera de los sobres: gradeo, cartas gradeadas, vitrina y mesa de sueltas.
-- Mismos números que la web: gradeo $8 y 60 s; notas 6–10 con multiplicador de valor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sobres = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Sobres"))

local Coleccion = {}

Coleccion.COSTO_GRADEO = 8
Coleccion.TIEMPO_GRADEO = 60
Coleccion.MULT = { [6] = 1, [7] = 1.2, [8] = 1.6, [9] = 2.5, [10] = 5 }
Coleccion.MAX_MESA = 8
Coleccion.MAX_VITRINA = 6

local function asegurar(p)
	p.gradeando = p.gradeando or {}
	p.gradeadas = p.gradeadas or {}
	p.mesa = p.mesa or {}
	p.vitrina = p.vitrina or {}
	p.sigId = p.sigId or 1
end

local function notaAlAzar()
	local r = math.random()
	if r < 0.08 then return 10 elseif r < 0.3 then return 9 elseif r < 0.62 then return 8 elseif r < 0.85 then return 7 end
	return 6
end

local function quitarCopia(p, clave)
	local n = p.coleccion[clave] or 0
	if n <= 0 then return false end
	if n == 1 then p.coleccion[clave] = nil else p.coleccion[clave] = n - 1 end
	return true
end

-- Valor de una carta suelta (en dólares enteros para cobrar fácil, mínimo $1)
function Coleccion.valorSuelta(clave) return Sobres.info(clave).valor end
function Coleccion.valorGradeada(g) return Sobres.info(g.clave).valor * (Coleccion.MULT[g.nota] or 1) end

-- Probabilidad de que un cliente compre una carta a cierto precio (igual que la web: probVenta)
function Coleccion.probVenta(precio, valor)
	return math.clamp((1.6 - precio / math.max(valor, 0.01)) / 0.7, 0, 1)
end

function Coleccion.estado(p)
	asegurar(p)
	local ahora = os.time()
	local gradeando = {}
	for i, g in ipairs(p.gradeando) do gradeando[i] = { clave = g.clave, restante = math.max(0, g.fin - ahora) } end
	return { coleccion = p.coleccion, gradeando = gradeando, gradeadas = p.gradeadas, mesa = p.mesa, vitrina = p.vitrina, costoGradeo = Coleccion.COSTO_GRADEO }
end

function Coleccion.gradear(p, clave)
	asegurar(p)
	if typeof(clave) ~= "string" then return false, "Carta inválida" end
	if #p.gradeando >= 3 then return false, "Ya tienes 3 cartas gradeándose" end
	if p.dinero < Coleccion.COSTO_GRADEO then return false, "El gradeo cuesta $" .. Coleccion.COSTO_GRADEO end
	if not quitarCopia(p, clave) then return false, "No tienes esa carta" end
	p.dinero -= Coleccion.COSTO_GRADEO
	table.insert(p.gradeando, { clave = clave, fin = os.time() + Coleccion.TIEMPO_GRADEO })
	return true
end

function Coleccion.recoger(p, i)
	asegurar(p)
	local g = p.gradeando[i]
	if not g then return false, "No hay nada que recoger" end
	if os.time() < g.fin then return false, "Todavía no está lista" end
	table.remove(p.gradeando, i)
	local nueva = { id = p.sigId, clave = g.clave, nota = notaAlAzar() }
	p.sigId += 1
	table.insert(p.gradeadas, nueva)
	return true, nueva
end

-- Mesa de sueltas: precio en dólares enteros a partir del valor (×0.8, ×1 o ×1.3)
function Coleccion.ponerEnMesa(p, clave, mult)
	asegurar(p)
	if #p.mesa >= Coleccion.MAX_MESA then return false, "La mesa ya tiene " .. Coleccion.MAX_MESA .. " cartas" end
	if mult ~= 0.8 and mult ~= 1 and mult ~= 1.3 then return false, "Precio inválido" end
	if not quitarCopia(p, clave) then return false, "No tienes esa carta" end
	local precio = math.max(1, math.floor(Coleccion.valorSuelta(clave) * mult + 0.5))
	table.insert(p.mesa, { clave = clave, precio = precio })
	return true
end

function Coleccion.quitarDeMesa(p, i)
	asegurar(p)
	local m = table.remove(p.mesa, i)
	if not m then return false end
	p.coleccion[m.clave] = (p.coleccion[m.clave] or 0) + 1
	return true
end

function Coleccion.ponerEnVitrina(p, id)
	asegurar(p)
	if #p.vitrina >= Coleccion.MAX_VITRINA then return false, "La vitrina ya está llena" end
	if table.find(p.vitrina, id) then return false, "Ya está en la vitrina" end
	for _, g in ipairs(p.gradeadas) do
		if g.id == id then table.insert(p.vitrina, id); return true end
	end
	return false, "No encontré esa carta"
end

function Coleccion.quitarDeVitrina(p, id)
	asegurar(p)
	local i = table.find(p.vitrina, id)
	if i then table.remove(p.vitrina, i) end
	return true
end

function Coleccion.gradeadaPorId(p, id)
	asegurar(p)
	for i, g in ipairs(p.gradeadas) do if g.id == id then return g, i end end
end

-- Lo que un cliente podría comprar además de sobres: una suelta de la mesa o una gradeada de la vitrina
function Coleccion.elegirCompra(p, esColeccionista)
	asegurar(p)
	if esColeccionista and #p.vitrina > 0 then
		local id = p.vitrina[math.random(1, #p.vitrina)]
		local g = Coleccion.gradeadaPorId(p, id)
		if g then
			local precio = math.max(1, math.floor(Coleccion.valorGradeada(g) + 0.5))
			if math.random() < 0.55 then return { tipo = "vitrina", id = id, precio = precio, clave = g.clave, nota = g.nota } end
		end
	end
	if #p.mesa > 0 and math.random() < 0.6 then
		local i = math.random(1, #p.mesa)
		local m = p.mesa[i]
		if math.random() < Coleccion.probVenta(m.precio, Coleccion.valorSuelta(m.clave)) then
			return { tipo = "mesa", indice = i, precio = m.precio, clave = m.clave }
		end
	end
	return nil
end

-- Aparta lo que eligió el cliente (sale de la mesa o vitrina hasta que pague)
function Coleccion.apartar(p, compra)
	if compra.tipo == "mesa" then
		for i, m in ipairs(p.mesa) do
			if m.clave == compra.clave and m.precio == compra.precio then table.remove(p.mesa, i); return true end
		end
	elseif compra.tipo == "vitrina" then
		local g, i = Coleccion.gradeadaPorId(p, compra.id)
		if g then
			table.remove(p.gradeadas, i)
			Coleccion.quitarDeVitrina(p, compra.id)
			compra.gradeada = g
			return true
		end
	end
	return false
end

-- Si el cliente se va sin pagar, la carta regresa
function Coleccion.devolver(p, compra)
	if compra.tipo == "mesa" then
		table.insert(p.mesa, { clave = compra.clave, precio = compra.precio })
	elseif compra.tipo == "vitrina" and compra.gradeada then
		table.insert(p.gradeadas, compra.gradeada)
		if #p.vitrina < Coleccion.MAX_VITRINA then table.insert(p.vitrina, compra.gradeada.id) end
	end
end

return Coleccion
