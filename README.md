# SecretGift360 by GpM1978

**SecretGift360** forma parte de **[Appsis360](https://appsis360.com)**, el catálogo de apps de Gerard Pasan Mora.

Usar la app: [secretgift360.appsis360.com](https://secretgift360.appsis360.com) · Ficha: [appsis360.com/apps/secretgift360/](https://appsis360.com/apps/secretgift360/) · Manual: [appsis360.com/apps/secretgift360/manual/](https://appsis360.com/apps/secretgift360/manual/)

Regalos en secreto, en tres apartados: **Amigo invisible** (sorteo por WhatsApp), **Roba un regalo** (turnos sorteados en directo) y **Lista de deseos** (cada uno reserva lo que regala sin que lo vea quien la hizo).

- Participantes desde la agenda (Android con Chrome), a mano, pegando una lista o con un archivo .vcf.
- Temática, fecha, lugar, presupuesto, normas y parejas prohibidas.
- Uno a uno (cada cual ve directamente el suyo) o un mensaje para todo el grupo.
- Pantalla «Mis sorteos» con todos los que organizas y en los que participas. Se pueden copiar sin repetir parejas.
- Recorrido inicial, ejemplo sin envíos y ayuda para quien recibe el enlace.
- El sorteo no usa servidor: los datos se quedan en el dispositivo de quien organiza y el resultado viaja codificado (no cifrado) en el enlace.
- Lista de deseos (`#d…`): un solo enlace para todo el grupo, en Supabase (`supabase-listas.sql`). No caduca: se conserva hasta que la borra quien la hizo. `#m…` es el acceso privado del dueño para otro móvil.
- Votación en directo (`#v…`): nombres y notas en Supabase, tablas `sg360_` (`supabase-votacion.sql`), que se borran a los 30 días.

**Versión actual: v29 (27/12/2026).** Aparece en el pie de la app.

## Al hacer cambios

- Sube `VERSION` en `app.js` y en `sw.js` a la vez, el número `?v=` de `index.html` y `FECHA` en `app.js`.
- Los enlaces `#1…` a `#6…` (desde v7; impar personal, par de grupo, según la paleta) y `#r-…` y `#g-…` (hasta v6), `#v…`, `#w…`, `#d…` y `#m…` tienen que seguir leyéndose siempre: hay mensajes ya enviados.

## Seguridad

- Las tablas `sg360_` no son accesibles desde fuera; solo se usan funciones que comprueban código y clave. Las claves se guardan como huella.
- Pedir los votos cierra la votación, así que nadie puede ver antes de quién es cada regalo.
- Todo dato que llega de otro móvil se valida en el servidor y se escapa en pantalla.
- Lista de deseos: dos claves, guardadas solo como huella. La del dueño nunca recibe reservas, salvo al abrir los regalos o en la lista de un niño con «Ver reservas». Cada invitado solo cambia lo suyo. Quien hizo la lista podría ver las reservas si abre el enlace del grupo en otro móvil: la app lo avisa.
- Las fotos se reducen y se vuelven a codificar en el móvil, sin ubicación; el servidor solo admite JPEG de hasta 80 KB, 40 por lista y 200 MB en total.
- Límite de votaciones, listas, reservas y fotos por conexión con huella y sal diaria; no se guarda la IP.
- Sin librerías externas en línea y con CSP estricta.

## Historial de versiones

- **v29 · 27/12/2026:** recordatorios de temporada activados por defecto, en una casilla pequeña al final del inicio para quitarlos, como en NextStop360. Solo llegan con los avisos permitidos; la pregunta única tras sortear o crear una lista se conserva para pedir ese permiso, y «No, gracias» los desmarca. `atras360.js`: al cerrar una ventana ya no se deshace el cambio de pantalla que viene después (por ejemplo, al borrar o copiar una lista).
- **v28 · 27/12/2026:** el saludo del inicio ya no lleva botón.
- **v27 · 27/12/2026:** «Recordatorios de temporada» al final del inicio, apagados por defecto, y una sola pregunta tras sortear o crear una lista. 10 avisos al año a las 11:00, separados 6 días y nunca a quien ha usado la app en 3 días. Infraestructura nueva: `sg360_push_cfg`, `sg360_temp_subs` (el móvil solo se guarda mientras están encendidos), `sg360_temporada` y la función `sg360-push` (`supabase-temporada.sql`, `sg360-push-*.ts`).
- **v26 · 27/12/2026:** saludo del inicio que cambia según la hora, el día y las fechas (Navidad, Reyes, San Valentín…), con `saludo360.js` y `saludos.js`.
- **v25 · 27/12/2026:** se retira «Letra grande»; pie más corto.
- **v24 · 27/12/2026:** el botón atrás cierra ventanas y avisa antes de salir (`atras360.js`); «Letra grande» en el pie (`colores360.js`).
- **v23 · 25/12/2026:** la app se abre siempre en la pantalla principal, con los tres botones y ninguno elegido; cada uno abre su apartado (`#amigos`, `#robo`, `#listas`).
- **v22 · 25/12/2026:** al añadir un deseo se puede guardar y seguir con otro sin salir; menos avisos en la lista; lo escrito en un deseo no se pierde si falla la conexión.
- **v21 · 25/12/2026:** el título del inicio pasa a ser «SecretGift».
- **v20 · 25/12/2026:** Lista de deseos con fotos, reservas en secreto, regalos a medias y copia de un año a otro; inicio con tres botones (Amigo invisible, Roba un regalo y Lista de deseos); arreglo de botones que no se leían.
- **v19 · 25/12/2026:** enlace «Privacidad» en el pie con el compromiso de privacidad y lo que guarda la app (`privacidad360.js`).
- **v18 · 24/12/2026:** aviso común de las apps 360 al entrar tras una actualización, con «Ver novedades» (`novedades.json`); sustituye al aviso propio.
- **v17 · 24/12/2026:** tu nombre y lo escrito en Gente ya no se pierden si no pulsas el botón; aviso si quien organiza no está en la lista.
- **v16 · 24/12/2026:** nueva modalidad «Robar el regalo»: sala en directo con turnos sorteados. Botón para compartir la app en la cabecera.
- **v15 · 24/12/2026:** botones para volver atrás; colores a un toque; el cubo lleva los nombres también en el enlace individual; participación que se cierra y se reabre; lista, detalles, regalos y notas solo cambian si quien organiza lo permite; Regalo de Oro y Premio Limón en el resultado.
- **v14 · 24/12/2026:** pantalla de inicio con todos los sorteos; Votar pasa a ser una pestaña; el enlace lleva un nombre corto del sorteo.
- **v13 · 24/12/2026:** vista previa del enlace válida para sorteo y votación.
- **v12 · 24/12/2026:** los enlaces ya no arrastran añadidos de la dirección con la que se entró.
- **v11 · 24/12/2026:** refuerzo de seguridad de la votación.
- **v10 · 24/12/2026:** votación de los regalos en directo, con QR, podio y clasificación; quien queda último organiza el próximo.
- **v9 · 24/12/2026:** tres paletas a elegir en cada amigo invisible; los participantes ven la misma.
- **v8 · 24/12/2026:** guía para instalarla en Android, iPhone y ordenador, tras el recorrido y en el pie.
- **v7 · 24/12/2026:** enlaces de WhatsApp mucho más cortos.
- **v6 · 24/12/2026:** arreglo: tras publicar, la caché podía mezclar la página nueva con el código anterior.
- **v5 · 24/12/2026:** historial de amigos invisibles para copiarlos; el envío uno a uno pasa a ser el principal y muestra el resultado directamente; las 4 cifras quedan solo para el mensaje de grupo. Quien recibe su resultado puede organizar el suyo, instalar la app o recomendarla.
- **v4 · 24/12/2026:** la app pasa a su propia dirección, secretgift360.appsis360.com.
- **v3 · 24/12/2026:** recorrido inicial, ejemplo para probar, ayuda para participantes y aviso de versión nueva.
- **v2 · 24/12/2026:** logo nuevo.
- **v1 · 24/12/2026:** primera versión.
