# SecretGift360 by GpM1978

**SecretGift360** forma parte de **[Appsis360](https://appsis360.com)**, el catálogo de apps de Gerard Pasan Mora.

Usar la app: [secretgift360.appsis360.com](https://secretgift360.appsis360.com) · Ficha: [appsis360.com/apps/secretgift360/](https://appsis360.com/apps/secretgift360/) · Manual: [appsis360.com/apps/secretgift360/manual/](https://appsis360.com/apps/secretgift360/manual/)

Organiza un amigo invisible: apunta a la gente, sortea y envía por WhatsApp a quién regala cada uno. Solo quien organiza necesita la app.

- Participantes desde la agenda (Android con Chrome), a mano, pegando una lista o con un archivo .vcf.
- Temática, fecha, lugar, presupuesto, normas y parejas prohibidas.
- Uno a uno (cada cual ve directamente el suyo) o un mensaje para todo el grupo.
- Pantalla «Mis sorteos» con todos los que organizas y en los que participas. Se pueden copiar sin repetir parejas.
- Recorrido inicial, ejemplo sin envíos y ayuda para quien recibe el enlace.
- El sorteo no usa servidor: los datos se quedan en el dispositivo de quien organiza y el resultado viaja codificado (no cifrado) en el enlace.
- Votación en directo (`#v…`): nombres y notas en Supabase, tablas `sg360_` (`supabase-votacion.sql`), que se borran a los 30 días.

**Versión actual: v17 (24/12/2026).** Aparece en el pie de la app.

## Al hacer cambios

- Sube `VERSION` en `app.js` y en `sw.js` a la vez, el número `?v=` de `index.html` y `FECHA` en `app.js`.
- Los enlaces `#1…` a `#6…` (desde v7; impar personal, par de grupo, según la paleta) y `#r-…` y `#g-…` (hasta v6) tienen que seguir leyéndose siempre: hay mensajes ya enviados.

## Seguridad

- Las tablas `sg360_` no son accesibles desde fuera; solo se usan funciones que comprueban código y clave. Las claves se guardan como huella.
- Pedir los votos cierra la votación, así que nadie puede ver antes de quién es cada regalo.
- Todo dato que llega de otro móvil se valida en el servidor y se escapa en pantalla.
- Límite de votaciones por conexión con huella y sal diaria; no se guarda la IP.
- Sin librerías externas en línea y con CSP estricta.

## Historial de versiones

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
