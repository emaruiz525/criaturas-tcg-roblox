--!strict
-- Una sola regla para «qué día es hoy» en todo el juego:
-- el día cambia a las 00:00 UTC = 6:00 PM en la Ciudad de México (México ya no cambia de horario en verano).
-- Se eligió UTC para que cada quien pueda cubrir su día en la mañana o en la noche.
-- La usan las misiones diarias, la recompensa diaria y las temporadas (Navidad, etc.).
local Reloj = {}

Reloj.OFFSET = 0 -- UTC. Para otra hora, solo se cambia este número (en segundos) y todo el juego se mueve junto
Reloj.ZONA = "00:00 UTC (6:00 PM en la Ciudad de México)"

-- Fecha de hoy como tabla { year, month, day, hour, ... } según la regla del día (UTC)
function Reloj.hoy(segundos: number?)
	return os.date("!*t", (segundos or os.time()) + Reloj.OFFSET)
end
-- "2026-12-12"
function Reloj.fecha(segundos: number?): string
	local t = Reloj.hoy(segundos)
	return string.format("%04d-%02d-%02d", t.year, t.month, t.day)
end
-- Segundos que faltan para el siguiente cambio de día
function Reloj.faltaMedianoche(): number
	local t = os.time() + Reloj.OFFSET
	return 86400 - (t % 86400)
end

return Reloj
