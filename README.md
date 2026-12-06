# Invitación · Stephanie & Gerardo

Invitación digital con sobre, pase de abordar y video de revelación. Funciona como página estática en **GitHub Pages**. Los invitados y las confirmaciones se guardan en **Supabase** (plan gratis).

```
index.html            la invitación y el panel de los novios
config.js             llaves públicas de Supabase y URL del sitio
supabase/schema.sql   tablas, permisos y funciones
video/revelacion.mp4  el video (lo agregas tú)
```

Sin `config.js` lleno, la página funciona en **modo vista previa**: todo se ve, pero no se guarda nada.

---

## 1. Supabase (10 minutos)

1. Crea un proyecto en [supabase.com](https://supabase.com). La región más cercana a México es `us-east-1` o `us-west-1`.
2. Ve a **SQL Editor**, pega todo `supabase/schema.sql` y presiona **Run**.
3. En **Authentication → Users → Add user → Create new user**, crea un usuario para cada uno con correo y contraseña. Marca *Auto Confirm User*.
4. De vuelta en **SQL Editor**, corre esto con sus correos:
   ```sql
   insert into public.admins (email) values ('tu-correo@ejemplo.com'), ('correo-de-gerardo@ejemplo.com')
     on conflict do nothing;
   ```
5. En **Authentication → Sign In / Providers**, desactiva **Allow new users to sign up**. Así nadie más puede crear cuentas. Aunque alguien lo lograra, solo los correos de `admins` entran al panel.
6. En **Project Settings → API Keys**, copia la **Project URL** y la llave **anon public** (o **publishable**). Pégalas en `config.js`.

> **Actualizaciones:** si tu proyecto ya existía, corre solo los archivos nuevos en el SQL Editor: `supabase/presupuesto-y-mesas.sql`, `supabase/croquis.sql` y `supabase/hoteles.sql`, en ese orden. Todos se pueden correr más de una vez sin problema.

> Supabase pausa los proyectos gratis después de 7 días sin actividad. Si eso pasa, entra al dashboard y dale *Restore*. Cuando ya estén mandando invitaciones, el uso diario lo mantiene activo.

## 2. GitHub Pages

1. Sube estos archivos a un repositorio **público**. Pages gratis solo funciona con repos públicos. No hay datos privados en el código: los invitados viven en Supabase.
2. Ve a **Settings → Pages → Build and deployment → Deploy from a branch → `main` / `/ (root)`**.
3. En 1 o 2 minutos queda en `https://<tu-usuario>.github.io/<repo>/`. Pon esa URL en `siteUrl` dentro de `config.js`.

## 3. El video

- Súbelo a `video/revelacion.mp4`. La web de GitHub acepta archivos de hasta 25 MB.
- Lo ideal es vertical, de 10 a 20 segundos y menos de 10 MB. Para comprimirlo:
  ```bash
  ffmpeg -i original.mov -vf "scale=720:-2" -c:v libx264 -crf 26 -preset slow -c:a aac -b:a 128k -movflags +faststart video/revelacion.mp4
  ```

## 3b. La canción

- Súbela a `audio/cancion.m4a`. Empieza cuando el invitado abre el sobre, se pausa durante el video y se puede silenciar con el botón ♪.
- Mejor de menos de 5 MB. En Mac se convierte sin instalar nada:
  ```bash
  afconvert -f m4af -d aac -b 128000 original.wav audio/cancion.m4a
  ```

## 4. Usarla

- **Panel de los novios:** `https://<tu-usuario>.github.io/<repo>/#admin`. Entras con tu correo y contraseña. Ahí agregas invitados con sus acompañantes, llenas los ajustes (horas, lugar, hotel, vestimenta, depósito, fecha límite) y ves las confirmaciones.
- **Link de cada invitado:** `…/#inv-<código>`. Se copia o se manda por WhatsApp desde el panel.
- Las confirmaciones no llegan en vivo. Usa **Actualizar** en el panel para ver las nuevas.
- **Mesas:** un croquis del salón. Agregas mesas redondas, rectangulares, la de novios, pista, barra, DJ, pastel y entrada, y las acomodas arrastrándolas (cuadrícula de 25 cm). Tocar una mesa la abre para cambiar nombre, lugares, forma, girarla o borrarla. Las personas se arrastran desde **Sin mesa** a una mesa, de una mesa a otra o de regreso. Al arrastrar el nombre de la invitación se mueve a todos juntos. En el celular también puedes tocar a una persona y luego la mesa. El tamaño del salón y la **lista por mesa (CSV)** están al final de esa pestaña.
- **Presupuesto → Hoteles:** una ficha por hotel con el paquete de boda, las tarifas por tipo de habitación, requisitos del bloqueo, cargos extra, lugares, condiciones y pros y contras. Arriba aparece una tabla que los compara lado a lado y marca en verde el mejor valor de cada fila. El hotel marcado como **Elegido** suma su costo de evento al total del presupuesto, así que no lo agregues también como proveedor.
- **Descargar CSV** baja la lista completa con estado, quién asiste, hospedaje, alimentación, mensajes y links. Se abre directo en Excel o Google Sheets.

## 5. Para que nada se apague

- `.github/workflows/keepalive.yml` consulta Supabase todos los días para que el proyecto gratis no se pause. Lee las llaves de `config.js`, así que no hay que configurar secretos.
- GitHub apaga las tareas programadas de repos públicos tras 60 días sin commits. Por eso la misma tarea hace un commit pequeño el día 1 de cada mes.
- Para probarla: **Actions → Mantener Supabase activo → Run workflow**.

## Seguridad, en corto

- Un invitado solo puede leer **su** invitación y responder con **su** código. No puede ver la lista de invitados ni las respuestas de otros.
- El número de acompañantes lo validan los novios en la base de datos: aunque alguien modifique la página, no puede confirmar a más personas de las que tiene su invitación.
- Los datos para depósito y del hotel son visibles para cualquiera que abra la invitación.
