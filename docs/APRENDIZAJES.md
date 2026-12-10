# Aprendizajes de la versión Roblox

- **Arte nuevo = permisos.** Las imágenes que subimos por Open Cloud quedan «Restringidas». JL tiene que darle permiso al juego: Creator Hub → Criaturas TCG → Configuraciones → Permisos → pegar los IDs → Agregar → Guardar cambios. Siempre pasarle la lista de IDs separada por comas (sale de `herramientas/imagenes.json`).
- **Studio cerrado al publicar.** Con Creación en equipo prendida y Studio abierto, la API responde «Server is busy». `publicar.py` reintenta; si sigue fallando, pedirle a JL que cierre Studio.
- **Diagnóstico de arte.** El dueño ve «Arte: X/N hojas cargadas». 0/N = falta el permiso de las imágenes.
- **Explosiones** solo para rara o mejor (o brillante), igual que la web.
- **Rojo y posiciones:** en default.project.json la posición de una pieza va como `"CFrame": {"CFrame": {"position": [...], "orientation": [[1,0,0],[0,1,0],[0,0,1]]}}`. Rojo ignora `Position`, y eso dejó el piso base 10 studs más alto y la tienda enterrada.
- **Antes de programar, leer la web.** Cada sistema se copia de la versión web (números y flujo) y después se adapta. La revisión del 9 dic encontró 23 diferencias (gradeo, vitrina, mesa, cobro, álbum); ver docs/Revision_Web_vs_Roblox.html.
- **Letreros al revés.** La cara «Front» de una pieza mira hacia -Z. Para que un letrero o un sobre se vea desde el pasillo, la pieza se orienta con `CFrame.lookAt(pos, pos + haciaDondeMira)`. Los letreros del estante viejo y el de la entrada miraban hacia la pared.
- **Ropa de NPC:** solo prendas gratuitas creadas por Roblox (se buscan con catalog.roblox.com, CreatorName=Roblox, MaxPrice=0). No necesitan permiso. Si una no carga, el cliente sale sin ropa en vez de no salir.
- **Animar NPC en el servidor:** el script «Animate» del modelo es LocalScript y no corre en un NPC; se cargan las animaciones R15 de Roblox (caminar 507777826, quieto 507766388) en el Animator desde el servidor.
