# Alexandria

[![CI](https://github.com/maurogs/alexandria/actions/workflows/ci.yml/badge.svg)](https://github.com/maurogs/alexandria/actions/workflows/ci.yml)

Tu biblioteca personal de enlaces. Guarda artículos, vídeos, posts de Reddit, papers o repositorios, y deja que DeepSeek los lea, resuma, etiquete y clasifique por ti.

Alexandria está pensada para una sola persona y para funcionar en local o en tu propio servidor. Sin cuentas de terceros, sin muros de pago y sin depender de un servicio de marcadores.

---

## Qué incluye

- **Biblioteca rica** — título, descripción, imagen, favicon, autor, fecha, idioma, tiempo de lectura, texto extraído de la página y estado de lectura.
- **Clasificación con IA (DeepSeek)** — resumen en 2–3 frases, puntos clave, categoría, etiquetas, tipo de contenido, dificultad y sentimiento.
- **Funciona sin clave de IA** — un clasificador heurístico local deja la biblioteca ordenada desde el primer enlace. Cuando añades la clave, puedes reprocesar todo.
- **Captura desde el móvil**:
  - PWA instalable con **menú Compartir → Alexandria** en Android.
  - **Bot de Telegram**: envía un enlace y se guarda al instante.
  - **API personal** para Atajos de iOS, scripts o curl.
- **Multimedia** — envía fotos, PDFs, audios, notas de voz o documentos por Telegram y quedan guardados y clasificados en una galería privada.
- **Memoria** — notas, objetos («¿dónde está…?»), lugares con mapa, eventos con avisos y una bóveda cifrada para WiFi y contraseñas. Todo separado de la biblioteca.
- **Guías** — guarda documentos HTML autocontenidos y ábrelos tal cual, con su diseño y su interactividad, en un visor aislado y seguro.
- **Preguntar a la biblioteca** — un bibliotecario IA responde usando tus enlaces como fuentes y las cita.
- **Búsqueda instantánea** con paleta de comandos (`⌘K` / `Ctrl+K`).
- **Etiquetas, categorías, favoritos y archivo** con navegación rápida.
- **Exportación** a CSV y a marcadores HTML.
- **Modo claro y oscuro**, diseño editorial responsive, atajos de teclado y estados de carga en vivo con Turbo.
- **Seguridad** — autenticación propia, sesiones firmadas, protección SSRF al leer páginas externas y respeto por `prefers-reduced-motion`.

## Stack

Ruby on Rails 8.1 · PostgreSQL · Hotwire (Turbo + Stimulus) · Propshaft · Solid Queue · Solid Cache/Cable · DeepSeek API · Telegram Bot API.

No hay paso de build de JavaScript ni de CSS: importmap + CSS artesanal.

---

## Puesta en marcha

Requisitos: Ruby 4.0+, PostgreSQL 14+ y las gemas del `Gemfile`.

```bash
bin/setup            # instala gemas, prepara la base de datos y arranca el servidor
```

Si prefieres hacerlo a mano:

```bash
bundle install
bin/rails db:prepare
bin/rails db:schema:load:queue   # tablas de Solid Queue (desarrollo)
bin/rails db:schema:load:cable   # tablas de Solid Cable (desarrollo)
bin/rails server
```

Abre <http://localhost:3000>. La primera visita te lleva a **crear tu cuenta**: no hay registro público ni usuarios adicionales.

### Datos de demostración (opcional)

```bash
DEMO=true bin/rails db:seed
# usuario: mauro@example.com / contraseña: alexandria123
```

### Variables de entorno

La app se configura desde **Ajustes**, pero también acepta:

| Variable | Para qué |
| --- | --- |
| `DEEPSEEK_API_KEY` | Clave de DeepSeek si prefieres no guardarla en la base de datos. |
| `DEEPSEEK_BASE_URL` | Endpoint alternativo compatible con OpenAI. Por defecto `https://api.deepseek.com`. |
| `TELEGRAM_WEBHOOK_SECRET` | Solo si decides usar webhook en lugar de polling. |
| `DATABASE_URL` | URL de PostgreSQL en producción. Alexandria usa una sola base de datos. |
| `RAILS_MASTER_KEY` | Clave para descifrar `config/credentials.yml.enc` en producción. |
| `SOLID_QUEUE_IN_PUMA=1` | Arranca el supervisor de Solid Queue dentro de Puma en producción. |
| `SLACK_BOT_TOKEN` | Token opcional para pre-rellenar la importación desde Slack. |
| `SLACK_CHANNEL_ID` | Canal por defecto para la importación desde Slack. |
| `APP_HOST` | Dominio público para los enlaces de los emails (reset de contraseña). |
| `MAILER_FROM` | Remitente de los emails de Alexandria. |

---

## Inteligencia artificial

1. Crea una clave en [platform.deepseek.com](https://platform.deepseek.com/api_keys).
2. Entra en **Ajustes → Inteligencia artificial** y pégala.
3. Pulsa **Probar conexión**.
4. Los enlaces nuevos se clasifican en segundo plano. Para los antiguos, usa **Reanalizar pendientes**.

El modelo por defecto es `deepseek-chat` (rápido y barato). También puedes elegir `deepseek-reasoner`.

Cada enlace pasa por:

1. **MetadataFetcher** — descarga la página (con protección contra IPs privadas), extrae OpenGraph, autor, fecha, imagen y texto legible. YouTube usa oEmbed + página; Reddit se enriquece con el archivo público Arctic Shift, porque Reddit bloquea las peticiones anónimas. Así recuperamos título, texto, autor, puntuación e imagen de preview.
2. **HeuristicClassifier** — detecta tipo, categoría, idioma y tiempo de lectura, y propone etiquetas locales.
3. **Ai::Classifier** — pide a DeepSeek un JSON estructurado y lo valida antes de aplicarlo. Si algo falla, el enlace queda marcado y puedes reintentar desde la ficha.

La clasificación se actualiza en vivo en el navegador gracias a Turbo Streams (Solid Cable).

### Preguntar a tu biblioteca

En **Preguntar**, escribe una pregunta. Alexandria busca los enlaces más relevantes, construye un contexto con sus resúmenes y puntos clave, y pide a DeepSeek una respuesta citando las fuentes. Las preguntas quedan guardadas para volver a ellas.

---

## Captura desde el móvil

### Android — PWA con menú Compartir

1. Sirve la app por **HTTPS** (en producción o con un túnel tipo `ngrok`).
2. Abre la app en Chrome y elige **Añadir a pantalla de inicio**.
3. Desde cualquier página: **Compartir → Alexandria**.
4. La pantalla de captura llega con la URL rellenada; confirma y listo.

El manifiesto declara `share_target` (`GET /quick_add`), de modo que el sistema operativo entrega `title`, `text` y `url`. El service worker guarda una copia de la última pantalla y una página offline.

### iPhone — Atajo o Telegram

iOS no permite compartir con webs desde el menú del sistema. Dos opciones:

- **Atajo de Shortcuts**: acción «Obtener URLs de Safari» + `POST https://tu-dominio/api/v1/links` con cabecera `Authorization: Bearer TU_TOKEN` y cuerpo `{"url": "URL"}`.
- **Telegram**: comparte el enlace con tu bot; funciona igual desde iOS y Android.

### Bot de Telegram

1. Habla con **@BotFather**, envía `/newbot` y copia el token.
2. En **Ajustes → Telegram**, pega el token y guarda.
3. En **Ajustes → Telegram** copia el comando de vinculación (`/start CÓDIGO`) y envíalo a tu bot. Solo ese chat podrá vincularse; el código se renueva tras el emparejamiento.
4. A partir de ahí, reenvía cualquier enlace al bot.

También puedes enviar fotos, PDFs, audios o notas de voz: aparecerán en **Multimedia** o, si eliges un tipo en los botones, en **Memoria**. Los archivos se guardan en PostgreSQL (hasta 15 MB), así que sobreviven a los redeploys. Las notas de voz y los audios Ogg Opus o WAV se transcriben con **DeepSeek Speech to Text** (máximo 2 minutos y 8 MB) y la transcripción se usa para clasificarlos.

Los archivos `.html` se guardan como **Guías** y se abren en un visor con `sandbox`: conservan su CSS, su JavaScript y sus botones, pero no pueden acceder a tu sesión ni a tus datos. Los secretos se cifran con ActiveRecord Encryption; la clave se deriva de `SECRET_KEY_BASE`, así que **no cambies ese valor** si no quieres perder las contraseñas guardadas.

Alexandria consulta los mensajes con **long polling** cada 10 segundos desde un job recurrente de Solid Queue. No necesitas abrir puertos ni configurar webhooks. Comandos disponibles:

```
/buscar <tema>   busca en tu biblioteca
/ultimos         últimos enlaces guardados
/aleatorio       una lectura pendiente
/recordar <algo> guarda una nota en Memoria
/help            ayuda

Al enviar una foto, un audio o un PDF, el bot pregunta con botones si es una nota, un evento, un lugar, un objeto o un secreto. También acepta mensajes de ubicación de Telegram para los lugares y muestra recordatorios de los eventos por este mismo chat.
```

Si prefieres webhook, existe `POST /telegram/webhook` protegido por `TELEGRAM_WEBHOOK_SECRET`; en ese caso desactiva el job de polling o borra el webhook con `deleteWebhook`.

### Importar desde Slack

En **Importar** (`/imports`) puedes traer enlaces de tres formas:

1. **Pegar el texto o el JSON** de la conversación (incluida la salida del MCP de Slack).
2. **Subir un archivo** `.txt`, `.html`, `.json` o `.csv` de hasta 5 MB.
3. **Conectar el canal por API**: necesitas el **Bot User OAuth Token** (`xoxb-…`, no el App-Level Token `xapp-…`) con `channels:history` (y `groups:history` para canales privados), invitar el bot al canal y pegar el enlace o ID (`C0123ABC`). El token no se guarda.

Alexandria extrae las URLs, ignora enlaces internos de Slack e imágenes sueltas, deduplica contra la biblioteca, añade una etiqueta y encola cada enlace para clasificarlo con IA.

> Los bots no pueden leer DMs entre personas. Si la conversación es un DM (incluido tu “DM contigo mismo”), necesitas un **User Token** (`xoxp-…`) con `im:history` como mínimo, además del ID del DM (`D…`). También puedes pegar el export o el JSON del MCP sin token.

También puedes importar por consola:

```bash
bin/rails "links:import[ruta/al/export.json,mauro@example.com,slack]"
```

Si el MCP te devuelve la conversación en JSON, guárdala en un archivo o pégala directamente en la página de importación.

### API personal

El token está en **Ajustes → Captura móvil**. Ejemplo:

```bash
curl -X POST https://tu-dominio/api/v1/links \
  -H "Authorization: Bearer TU_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"url":"https://example.com/articulo","tags":["lectura"]}'
```

Endpoints:

- `POST /api/v1/links` — guarda un enlace (idempotente por URL canónica).
- `GET /api/v1/links?q=...&status=unread&tag=...` — lista y busca.
- `GET /api/v1/links/:id` — detalle con resumen y puntos clave.

---

## Desarrollo

```bash
bin/dev               # servidor (Solid Queue va dentro de Puma en desarrollo)
bin/rails test        # suite de tests
bin/rails console
bin/rubocop
bin/brakeman
```

La app usa tres bases de datos en desarrollo: `alinxandria_development`, `alinxandria_development_queue` y `alinxandria_development_cable`. `bin/setup` prepara las tres.

### Estructura

```
app/
  controllers/       dashboard, links, quick_add, ask, settings, api, telegram…
  services/
    metadata_fetcher.rb       lectura de páginas (OpenGraph, YouTube, Reddit)
    heuristic_classifier.rb   clasificación local sin IA
    deep_seek_client.rb       cliente JSON de DeepSeek
    ai/classifier.rb          enriquecimiento estructurado
    ai/librarian.rb           preguntas sobre la biblioteca
    link_capture.rb           captura unificada (web, API, Telegram)
    link_enrichment.rb        orquesta metadata + heurística + IA
  jobs/              LinkEnrichmentJob, TelegramPollJob
  javascript/        controladores Stimulus (paleta, notas, tema, filtros…)
  assets/stylesheets/application.css   sistema de diseño completo
  views/             interfaz editorial server-rendered
```

### Decisiones de diseño

- **Tipografía editorial**: Cormorant Garamond para titulares, Inter para interfaz y Crimson Pro para lectura. Paleta pergamino/tinta con ámbar como color de anotación; modo oscuro cálido.
- **Sin framework CSS**: tokens semánticos, componentes accesibles, foco visible y movimiento reducido.
- **Server-rendered + Turbo**: sin SPA, con actualizaciones en vivo y navegación instantánea.
- **Degradación elegante**: sin JavaScript la app sigue funcionando; sin clave de IA la biblioteca sigue siendo útil.

## Despliegue

La app está preparada para desplegarse con **Coolify** usando el `Dockerfile` incluido. Usa una sola base de datos PostgreSQL: las tablas de Solid Queue, Solid Cache y Solid Cable se crean con las migraciones normales.

### 1. GitHub

El repositorio se sube a GitHub y GitHub Actions ejecuta RuboCop, Brakeman, bundler-audit, importmap audit y los tests en cada push a `main`.

### 2. Coolify

1. Crea un recurso **PostgreSQL** en Coolify y copia su **Internal Database URL**.
2. Crea una **Application** nueva conectada a tu repositorio de GitHub.
3. Configura:
   - **Build Pack:** Dockerfile
   - **Branch:** `main`
   - **Port:** `80`
   - **Health check:** `GET /up`
4. Añade estas variables de entorno. Marca los secretos como **Runtime only** (no como build variables):

```env
RAILS_ENV=production
RAILS_MASTER_KEY=<contenido de config/master.key>
DATABASE_URL=postgres://usuario:password@postgres-interno:5432/base_de_datos
APP_HOST=alexandria.tudominio.com
SOLID_QUEUE_IN_PUMA=1
```

Opcionales:

```env
DEEPSEEK_API_KEY=sk-...
MAILER_FROM=alexandria@tudominio.com
SLACK_BOT_TOKEN=xoxb-...
SLACK_CHANNEL_ID=C...
```

5. Asigna tu dominio en Coolify y activa HTTPS (Let's Encrypt).
6. Despliega. El entrypoint ejecuta `bin/rails db:prepare` automáticamente.
7. La primera visita al dominio te lleva a crear tu cuenta.

Notas:

- `APP_HOST` debe ser el dominio sin `https://`; se usa para `config.hosts` y para los enlaces de los emails.
- Mantén **una sola réplica**: el supervisor de Solid Queue y el polling de Telegram corren dentro de Puma.
- Activa las copias de seguridad del PostgreSQL de Coolify.
- La PWA y el menú «Compartir con Alexandria» requieren HTTPS; Coolify lo gestiona con Traefik.
- Para pasar tus enlaces locales a producción, sube el archivo de marcadores desde **Importar** o restaura un dump de PostgreSQL si quieres conservar notas y estados exactos.

### Dominio en Cloudflare

**Si el servidor tiene IP pública y los puertos 80/443 abiertos:**

1. En Cloudflare DNS crea un registro `A` para `alexandria` apuntando a la IP del servidor, con el proxy **desactivado** (nube gris) durante la primera emisión del certificado.
2. Despliega en Coolify con `APP_HOST=alexandria.tudominio.com` y deja que Traefik emita el certificado Let's Encrypt.
3. Cuando HTTPS funcione contra el origen, puedes activar el proxy de Cloudflare (nube naranja) y poner SSL/TLS en **Full (strict)**, «Always Use HTTPS» y TLS mínimo 1.2. WebSockets ya están soportados para Action Cable.

**Si Coolify está en una red local sin IP pública**, usa un **Cloudflare Tunnel** en lugar de abrir puertos. Con un contenedor `cloudflared` en el mismo Proxmox:

1. En Cloudflare Zero Trust → Networks → Tunnels → tu túnel → **Public Hostname**, añade `alexandria.tudominio.com`.
2. Como servicio usa `HTTP` y una de estas URLs:
   - `http://IP_LAN_DEL_HOST:80` si Coolify publica el puerto 80 en el host.
   - `http://coolify-proxy:80` si `cloudflared` y el proxy de Coolify comparten red Docker.
   - `http://127.0.0.1:80` si `cloudflared` usa `network_mode: host`.
3. No crees un registro `A`: el túnel crea el `CNAME` hacia `*.cfargotunnel.com`.
4. En Coolify asigna el dominio como `http://alexandria.tudominio.com` y desactiva la generación de certificado: Cloudflare termina el HTTPS. Pon `APP_HOST=alexandria.tudominio.com` sin esquema.
5. En Cloudflare usa SSL/TLS **Full** (no Flexible) y activa «Always Use HTTPS».

No uses el modo SSL **Flexible**: puede provocar bucles de redirección con Rails.


### CI/CD con Coolify

El CI de GitHub ejecuta RuboCop, Brakeman, bundler-audit, importmap audit, tests y build de la imagen Docker. Si todo pasa y el push va a `main`, el job `deploy` llama al **Deploy Webhook de Coolify** con los secretos `COOLIFY_WEBHOOK` y `COOLIFY_TOKEN`. Así el despliegue depende de que los tests pasen y queda visible en la pestaña Actions.

Requisitos:

- Un runner self-hosted con acceso a la red de Coolify (variable `COOLIFY_DEPLOY_RUNNER`, por defecto `self-hosted`).
- Los secretos `COOLIFY_WEBHOOK` y `COOLIFY_TOKEN` en `Settings → Secrets and variables → Actions`.
- En Coolify, `Advanced → Build & Deploy → Auto deploy` debe estar en **Manual deployments only** (o desactivado). Si se deja en *Deploy on push*, el push lanzaría dos despliegues: el de Coolify y el del CI.

También existe el workflow manual **Deploy** (`Actions → Deploy → Run workflow`) para relanzar un despliegue sin repetir todo el CI.

---

Hecho para una sola persona: tú y tu biblioteca.
