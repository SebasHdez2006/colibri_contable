# Manual de usuarios y contraseñas — Colibrí

Referencia de las **credenciales de acceso**, las **reglas de contraseña**, el **bloqueo por intentos** y los **mecanismos de recuperación** del sistema. Aplica igual al repositorio de desarrollo y al paquete portable de distribución.

> **Alcance.** Las contraseñas documentadas aquí son las **credenciales iniciales de demostración** que genera el bootstrap en una base vacía. Colibrí es un prototipo académico: en un uso real estas claves deben reemplazarse antes de introducir información sensible.

---

## 1. Credenciales iniciales

El bootstrap crea estas dos cuentas **solo si no existen** en la base (la primera ejecución sobre una base vacía). Nunca restablece ni sobrescribe una cuenta ya creada.

| Usuario | Contraseña | Rol | Para qué sirve |
|---|---|---|---|
| `contador` | **`Colibri2026!`** | **Contador** | Operación contable completa: Empresa, Parametrización, Registros, Inventario, Costos y Reportes. |
| `soporte` | **`Soporte2026!`** | **Soporte Técnico** | Usuarios, Base de datos, Entorno, Monitoreo y Accesos. **No** ve saldos, partidas ni estados financieros. |

> En el **paquete portable**, cada equipo genera su propia base local en `%LOCALAPPDATA%\Colibri\` la primera vez que se ejecuta. Por eso **todos los equipos arrancan con estas mismas credenciales**, pero son bases independientes: cambiar la contraseña en un equipo no afecta a los demás.

---

## 2. Reglas de la contraseña

- Longitud: **12 a 128 caracteres**.
- No hay requisitos de mayúsculas, números o símbolos (aunque se recomiendan).
- La clave nueva **no puede ser idéntica a la clave temporal** emitida por soporte: el sistema la compara con la contraseña actual y la rechaza si coincide.
- La contraseña se guarda con hash **PBKDF2-HMAC-SHA256 + sal**; nunca se almacena en texto plano ni aparece en logs.

---

## 3. Bloqueo por intentos fallidos

| Regla | Valor |
|---|---|
| Intentos fallidos permitidos | **5** |
| Bloqueo inicial | **15 minutos** |
| Escalado | Cada bloqueo reciente **duplica** la espera: 15 → 30 → 60 → 120 → 240 minutos (tope) |
| Desbloqueo manual | No existe desde la pantalla de acceso; se obtiene con el **código de recuperación** o una **clave temporal** de soporte |

El mensaje de bloqueo indica la hora exacta hasta la que debe esperar.

---

## 4. Sesión por inactividad

- La sesión expira tras **15 minutos de inactividad**.
- La expiración se detecta al abrir una sección: el sistema muestra *“Sesión no activa o expirada por inactividad”* y devuelve a la pantalla de acceso.
- Solo puede haber **una instancia** de la aplicación por equipo (bloqueo de instancia): una segunda apertura se rechaza.

---

## 5. Código de recuperación (un solo uso)

Es el mecanismo de **autoservicio** para restablecer la contraseña sin intervención de soporte.

- **Dónde está:** `%USERPROFILE%\.colibri\recovery-code.txt` (en el equipo del usuario).
- **Cuándo se genera:** la primera vez que el bootstrap crea la cuenta `contador` en una base vacía. En el paquete portable eso ocurre en la **primera ejecución de cada equipo** — cada máquina tiene su propio archivo con su propio código.
- **Cómo se usa:** en la pantalla de acceso, enlace **“Recuperar contraseña con código local”** → completar Usuario, Código, Nueva contraseña y Confirmación (12–128 caracteres, deben coincidir).
- **Rotación:** al utilizarlo con éxito, el sistema muestra un **código nuevo de un solo uso**; el anterior queda invalidado. **Guarde el nuevo código** en lugar seguro.
- **Alcance:** desbloquea la cuenta y restablece la contraseña. No sirve para entrar sin conocer el usuario ni para otras cuentas (el código generado en el bootstrap corresponde a `contador`; los códigos de recuperación de usuarios creados por soporte se entregan por canal seguro al crearlos).

> **En el paquete portable:** si el usuario borra `%USERPROFILE%\.colibri\recovery-code.txt` o no lo guardó, puede recuperarlo leyendo el archivo de nuevo — pero si también perdió acceso al equipo, soporte debe emitir una clave temporal (ver §6). Si se borra toda la carpeta `%LOCALAPPDATA%\Colibri\`, la base se regenera con las credenciales iniciales y un código nuevo en el siguiente arranque.

---

## 6. Clave temporal emitida por Soporte Técnico

Mecanismo **asistido** para desbloquear cuentas o restablecer accesos.

- **Quién la emite:** usuario con rol **Soporte Técnico** → sección **Accesos** → seleccionar la cuenta → **“Desbloquear cuenta / Generar clave temporal”**.
- **Vigencia:** **24 horas** desde su emisión; si vence sin usarse, soporte debe emitir otra.
- **Efecto:** **sustituye la contraseña** del usuario (no es un código separado: es la nueva contraseña temporal).
- **Primer uso obligatorio:** al iniciar sesión con la clave temporal, el sistema **obliga a definir una clave propia** (12–128 caracteres, distinta de la temporal) antes de entrar; la temporal queda invalidada en ese momento.
- **Entrega:** por canal seguro (no por el mismo medio en que se comunicó la solicitud si es posible).

---

## 7. Cómo cambiar la contraseña

Colibrí **no tiene un cambio de contraseña dentro de la sesión**. Los dos caminos son:

| Situación | Camino |
|---|---|
| Recuerda el código de recuperación | Login → **“Recuperar contraseña con código local”** → nueva contraseña → guardar el código nuevo que se muestra. |
| Perdió el código o la cuenta está bloqueada | Soporte técnico emite **clave temporal** (Accesos → Desbloquear cuenta) → el usuario entra con ella y el sistema lo obliga a definir clave propia. |

Ambos caminos quedan registrados en la bitácora de accesos.

---

## 8. Resumen rápido para soporte

| Problema | Solución |
|---|---|
| “Nombre de usuario o contraseña incorrectos” | Verificar mayúsculas y que el usuario exista; 5 fallos → bloqueo temporario. |
| “Cuenta bloqueada hasta …” | Esperar lo indicado o emitir **clave temporal** desde Accesos. |
| “Sesión expirada por inactividad” | Iniciar sesión de nuevo; no es un error de credenciales. |
| Usuario olvidó su contraseña | Pedir el **código de recuperación** de `%USERPROFILE%\.colibri\recovery-code.txt` o emitir **clave temporal**. |
| Clave temporal venció (>24 h) | Emitir una nueva desde Accesos. |
| Equipo nuevo con paquete portable | Las credenciales iniciales son las mismas de siempre; la base y el código de recuperación son propios de ese equipo. |

---

*Documento alineado con `BootstrapService`, `AuthService` (`MAX_INTENTOS=5`, `MINUTOS_BLOQUEO=15` con escalado, `MINUTOS_INACTIVIDAD=15`, `MINUTOS_VIGENCIA_CLAVE_TEMPORAL=24 h`) y `AppContext` (escritura de `recovery-code.txt`). Para el flujo por pantalla, consulte `MANUAL_DE_USO_COLIBRI.md` §1.4 y §10.5.*
