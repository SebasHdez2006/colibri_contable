# Guía de inicio — distribución portable de Colibrí

Guía completa del **ciclo de vida del paquete portable**: qué es, cómo se genera, cómo se distribuye (Google Drive u otro medio), qué ocurre en el equipo del usuario final, cómo dar soporte y cuáles son sus límites. Está pensada para quien **prepara y distribuye** el paquete; el usuario final solo necesita el `LEEME.txt` que va dentro del zip.

---

## 1. Qué es el paquete portable

Un único archivo **`Colibri-Portable.zip`** (~143 MB) que contiene todo lo necesario para ejecutar Colibrí en un equipo Windows **sin instalar nada**:

```text
Colibri-Portable.zip
└── Colibri/                     (carpeta raíz dentro del zip)
    ├── ABRIR-COLIBRI.bat        ← el usuario hace doble clic aquí
    ├── Iniciar-Colibri.ps1      ← orquesta el arranque
    ├── LEEME.txt                ← instrucciones para el destinatario
    ├── runtime\bin\javaw.exe    ← Java 25 recortado con jlink (~61 MB)
    ├── pgsql\                   ← PostgreSQL 18 portable (bin, lib, share)
    └── app\lib\ + lib-jfx\      ← aplicación compilada + JavaFX + dependencias
```

- **No requiere** Java, PostgreSQL, internet ni permisos de administrador en el equipo receptor.
- **Sí requiere** Windows 10/11 (64 bits) y PowerShell (incluido en Windows).
- Es **una sola instancia por equipo**; no es multiusuario de red.

---

## 2. Generar el paquete (una sola vez por versión)

Desde la raíz del repositorio, en la máquina de desarrollo:

```powershell
# Compila el proyecto y genera dist\Colibri\ + dist\Colibri-Portable.zip
.\scripts\Crear-Paquete-Portable.ps1 -ConZip
```

| Parámetro | Uso |
|---|---|
| *(sin parámetros)* | Compila todo y arma `dist\Colibri\` sin comprimir |
| `-ConZip` | Además genera `dist\Colibri-Portable.zip` (~143 MB, ~2100 archivos) |
| `-OmitirCompilar` | Reutiliza el build existente (más rápido para iterar) |
| `-PostgresHome <ruta>` | PostgreSQL a empaquetar (por defecto: el de mayor versión en `C:\Program Files\PostgreSQL`) |
| `-JavaHome <ruta>` | JDK a recortar (por defecto: `JAVA_HOME` o `java` en PATH) |

**Requisitos en la máquina de construcción:** JDK 25+ y PostgreSQL 18 instalado. El script compila con `mvnw`, recorta el JDK con `jlink`, copia `bin/lib/share` de PostgreSQL y ensambla los jars de la aplicación.

**Salida:** `dist\Colibri-Portable.zip` — este es el único archivo que se distribuye. La carpeta `dist\` está excluida de git (es artefacto de build).

---

## 3. Distribuir

1. Suba `Colibri-Portable.zip` a **Google Drive** (o el medio elegido) con un nombre claro, p. ej. `Colibri-Portable-v1.0.zip`.
2. Comparta el enlace con permiso de **lectura** a los destinatarios.
3. Instrucciones que debe recibir el usuario final (también están en el `LEEME.txt` del zip):
   - Descargar el zip.
   - Clic derecho → **Extraer todo** → elegir una carpeta (ej. `Escritorio\Colibri`).
   - Entrar a la carpeta y hacer **doble clic en `ABRIR-COLIBRI.bat`**.
   - La primera vez tarda 1–2 minutos (prepara la base de datos sola); las siguientes abre directo.
   - Acceso: `contador` / `Colibri2026!` (detalle completo en `MANUAL_CONTRASENAS_USUARIOS.md`).

---

## 4. Qué ocurre en la primera ejecución del usuario

`ABRIR-COLIBRI.bat` invoca `Iniciar-Colibri.ps1`, que realiza en orden:

| Paso | Acción | Dónde queda |
|---|---|---|
| 1 | Verifica `runtime\bin\javaw.exe` y `pgsql\bin\pg_ctl.exe` | — |
| 2 | `initdb` crea el clúster de datos (usuario `colibri`, auth `trust` local) | `%LOCALAPPDATA%\Colibri\pgsql\data` |
| 3 | `pg_ctl start` levanta PostgreSQL en el puerto **5434** | log: `pgsql\postgres.log` |
| 4 | `createdb colibri` si la base no existe | dentro del clúster |
| 5 | `FlywayMigrator` aplica las **30 migraciones** V1–V30 | esquema `colibri` |
| 6 | Bootstrap: empresa, usuarios `contador`/`soporte`, ejercicio 2026 + 12 períodos; siembra del caso de demostración | base `colibri` |
| 7 | Lanza `ColibriApp` con `javaw` (sin consola) | logs en `%LOCALAPPDATA%\Colibri\logs\` |

Las ejecuciones siguientes detectan que el puerto ya responde o que `PG_VERSION` existe, reutilizan la base y saltan directo a la aplicación.

**Al cerrar la aplicación** (la X de la ventana), el lanzador ejecuta `pg_ctl stop -m fast` sobre el clúster embebido: el motor de base de datos se detiene y **no quedan procesos de Colibrí corriendo**. Si el equipo se apaga con la app abierta, el próximo arranque reutiliza el clúster y PostgreSQL se recupera solo.

**Variables de entorno opcionales** (el usuario no las necesita; sirven para soporte):

| Variable | Efecto |
|---|---|
| `COLIBRI_PG_PORT` | Puerto alterno de PostgreSQL (por defecto `5434`) |
| `COLIBRI_DB_URL` / `COLIBRI_DB_USER` / `COLIBRI_DB_PASSWORD` | Sobrescriben la conexión JDBC |
| `COLIBRI_DB_MIGRATE_USER` / `COLIBRI_DB_MIGRATE_PASSWORD` | Credenciales del usuario de migraciones Flyway |
| `COLIBRI_SEED_DEMO` | `true`/`false`: activa la semilla del ejercicio de demostración |

---

## 5. Credenciales y accesos

| Usuario | Contraseña | Rol |
|---|---|---|
| `contador` | `Colibri2026!` | Contador — operación contable completa |
| `soporte` | `Soporte2026!` | Soporte Técnico — usuarios, entorno, monitoreo, accesos |

Cada equipo tiene **su propia base y su propio código de recuperación** (`%USERPROFILE%\.colibri\recovery-code.txt`, generado en la primera ejecución). Las credenciales son las mismas en todos los equipos porque cada base arranca vacía con la misma semilla.

**Referencia completa:** `MANUAL_CONTRASENAS_USUARIOS.md` — reglas de contraseña (12–128 caracteres), bloqueo progresivo (5 intentos → 15–240 min), sesión de 15 min, código de recuperación de un solo uso y clave temporal de 24 h.

---

## 6. Soporte al usuario final

| Síntoma | Causa probable | Acción |
|---|---|---|
| La ventana negra muestra un error y se cierra | Carpeta descomprimida incompleta o puerto 5434 ocupado | Verificar que estén `runtime\`, `pgsql\` y `app\`; cerrar el programa que use el puerto o definir `COLIBRI_PG_PORT` |
| "No se pudo iniciar la base de datos interna" | Puerto ocupado o datos corruptos | Revisar `%LOCALAPPDATA%\Colibri\pgsql\postgres.log` y `pg_ctl.log` |
| La app no abre pero PostgreSQL sí | Error de JavaFX o de migraciones | Revisar `%LOCALAPPDATA%\Colibri\logs\colibri-*.log` |
| "Cuenta bloqueada hasta …" | 5 intentos fallidos | Esperar el tiempo indicado o usar código de recuperación / clave temporal de soporte |
| Perdió la contraseña | — | El código está en `%USERPROFILE%\.colibri\recovery-code.txt` del **equipo del usuario**; si no está, soporte emite clave temporal |

**Logs útiles para diagnóstico:**

- `%LOCALAPPDATA%\Colibri\logs\colibri-AAAA-MM-DD.log` — arranque del lanzador.
- `%LOCALAPPDATA%\Colibri\pgsql\postgres.log` y `pg_ctl.log` — motor de base de datos.
- `%USERPROFILE%\.colibri\colibri.log` — log interno de la aplicación (`AppLog`).

**Para reportar un problema**, pedir al usuario la carpeta `%LOCALAPPDATA%\Colibri\logs\` completa.

---

## 7. Actualizar el paquete en un equipo que ya lo usa

Los datos **no** viven dentro del zip sino en `%LOCALAPPDATA%\Colibri\`. Para actualizar:

1. Generar el nuevo zip con `Crear-Paquete-Portable.ps1 -ConZip`.
2. El usuario descomprime el nuevo zip **encima de la carpeta anterior** (o en otra y usa el nuevo `.bat` — los datos se reutilizan igual porque `%LOCALAPPDATA%\Colibri\pgsql\data` ya existe y Flyway migra hacia adelante).
3. **No** borrar `%LOCALAPPDATA%\Colibri\` si se quieren conservar los datos; borrarlo equivale a empezar de cero (base nueva con semilla demo).

---

## 8. Limitaciones conocidas del modo portable

- **Respaldo desde la app no disponible:** Soporte Técnico → Base de datos busca `pg_dump` en la ruta fija `C:\Program Files\PostgreSQL\18\bin\pg_dump.exe`, que no existe en equipos sin PostgreSQL instalado. Alternativa: copiar `%LOCALAPPDATA%\Colibri\pgsql\data` con la aplicación cerrada, o instalar PostgreSQL 18.
- **Una instancia por equipo** (bloqueo de instancia); no hay multiusuario de red.
- **Sin instalador ni desinstalador formal:** como nada se instala en el sistema, "desinstalar" es manual pero simple: (1) cerrar la aplicación, (2) borrar la carpeta descomprimida del programa, (3) borrar `%LOCALAPPDATA%\Colibri\` si también se quieren eliminar los datos contables, y (4) opcionalmente `%USERPROFILE%\.colibri\` (código de recuperación y log). Como el lanzador detiene PostgreSQL al cerrar la app, no quedan procesos que bloqueen el borrado de la carpeta.
- **Primera ejecución más lenta** (1–2 min por initdb + 30 migraciones); las siguientes son directas.
- **Puerto 5434 por defecto:** si otro programa lo usa, definir `COLIBRI_PG_PORT` antes de ejecutar (el `LEEME.txt` lo menciona).
- Los datos de cada equipo son **independientes**: no hay sincronización entre instalaciones.

---

## 9. Checklist de liberación

Antes de subir un zip a distribución:

- [ ] `Crear-Paquete-Portable.ps1 -ConZip` terminó sin errores.
- [ ] El zip abre y contiene `ABRIR-COLIBRI.bat`, `Iniciar-Colibri.ps1`, `LEEME.txt`, `runtime\`, `pgsql\` y `app\`.
- [ ] Prueba de humo en un equipo limpio (o perfil de Windows nuevo): doble clic → la app abre con datos demo → login `contador` / `Colibri2026!` → cerrar.
- [ ] `LEEME.txt` refleja las credenciales y el puerto correctos.
- [ ] Versión del zip identificable por nombre de archivo.

---

*Documentos relacionados: `README.md` (sección "Paquete portable"), `MANUAL_DE_USO_COLIBRI.md` §1.1, `MANUAL_CONTRASENAS_USUARIOS.md`, `scripts/portable/LEEME.txt` (instrucciones del destinatario dentro del zip).*
