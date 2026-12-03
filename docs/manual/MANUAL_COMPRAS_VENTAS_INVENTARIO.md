# Manual operativo — Compras, ventas e inventario (Colibrí)

Guía práctica para registrar **compras**, **ventas** y **movimientos de inventario** en Colibrí, con los asientos que el sistema genera realmente y las normas que los rigen.

> **Alcance.** Este manual cubre el rol **Contador**. Los documentos que emite el sistema son **registros internos de demostración**: Colibrí **no emite DTE oficiales** ni genera declaraciones tributarias. Los libros de IVA son auxiliares sujetos a revisión.
>
> **Cómo se ejecuta.** El sistema se distribuye como **paquete portable autocontenido** (`Colibri-Portable.zip`): el usuario final descomprime y hace doble clic en `ABRIR-COLIBRI.bat`, sin instalar Java ni PostgreSQL. Los datos quedan en `%LOCALAPPDATA%\Colibri\`. El acceso de demostración es `contador` / `Colibri2026!` (detalle en `MANUAL_DE_USO_COLIBRI.md` §1.1 y `README.md`).

---

## 1. Requisitos previos (normativa del sistema)

Antes de registrar cualquier operación se debe cumplir:

| Requisito | Dónde se configura | Consecuencia si falta |
|---|---|---|
| Sesión con rol **Contador** | Login | Todas las operaciones exigen contador; soporte técnico no puede registrar. |
| **Período contable abierto** | Empresa → Períodos / Parametrización → Períodos contables | La fecha de la operación debe caer en un período abierto. La fecha por defecto es el inicio del período abierto. |
| **Parámetros fiscales** (tasa de IVA, retención) | Parametrización → Parámetros fiscales | Sin parámetros fiscales no se puede calcular IVA ni contabilizar ventas/compras. |
| **Perfil de contabilización** del evento | Parametrización → Mapeo de módulos / Políticas | Debe existir el perfil `VENTA`, `COMPRA`, `INVENTARIO`, `COSTO_VENTA`, etc., con cuentas válidas que admitan movimiento. |
| **Tercero** registrado y activo | Registros → Documentos | La operación exige un tercero seleccionado; NIT único, razón social obligatoria. |
| Marca de perfil del tercero | Registros → Documentos | **Cliente** para vender, **Proveedor** para comprar. Un tercero puede ser ambos. |

---

## 2. Módulos y secciones: qué se hace en cada uno

| Módulo | Sección | Qué se hace |
|---|---|---|
| **Registros** | Documentos | Altas/bajas de **terceros**; registro de operaciones con plantillas (**Venta licencia**, **Venta SaaS ingreso**, **Compra**, **Cobro**, **Pago**, **Anticipo SaaS**, **Aplicar anticipo a DTE**); previsualización del asiento antes de contabilizar; emisión de **notas de crédito y débito**; consulta de documentos tributarios internos. |
| **Registros** | Libro diario | Captura manual de partidas (borrador → aprobada → contabilizada), cuadre Debe/Haber, anulación y reversión de partidas, comprobante de impresión/PDF, importación CSV. |
| **Registros** | Plantillas | Asientos recurrentes: crea plantillas balanceadas y genera el borrador del mes (no contabiliza solo). |
| **Registros** | Planilla | Devengo agregado de planilla del período con ISSS, ISR, prestaciones y centro de costo. |
| **Registros** | Ajustes | Devengos manuales, depreciación, amortización, liquidación de IVA y cierre del período. |
| **Inventario** | Productos | Catálogo de productos digitales y sus versiones; ciclo de vida **En producción → Liberada → Descontinuada**. Es prerequisito para liberar lotes. |
| **Inventario** | Digitales | **Liberar lotes** de licencias (asiento de entrada a inventario), **vender licencia por PEPS** (venta + costo en un solo asiento), **devolver/revocar** licencias entregadas y **deterioro de inventario** por lote. |
| **Inventario** | Kárdex | Consulta de movimientos del lote: liberación, salida PEPS, devolución, revocación, con saldos de unidades y valor. |
| **Inventario** | Servicios / Accesos | Catálogo de planes de servicio (tarifa, modalidad, cuenta de ingreso) y acumulación gerencial de costos MOD/servicios/CIF por plan. |
| **Costos** | A la medida | Órdenes de servicio/proyectos: ciclo de vida, MOD, reconocimiento de costo y margen. |
| **Costos** | Licencias descargables | Comparación **PEPS / promedio / UEPS** sobre los lotes (solo referencia gerencial; no genera asientos). |
| **Costos** | Suscripción SaaS | Usuarios-mes por plan y costo por usuario-mes (cálculo informativo, sin reparto contable). |
| **Costos** | Procesos y CIF | Cédula de costo por procesos (unidades equivalentes, PEPS aplicado) y análisis de CIF sub/sobreaplicado. |
| **Costos** | Estimación y políticas | Estimación de costos de software (9 métodos), comparaciones gerenciales y políticas documentales. |
| **Reportes** | Obligatorios | Diario, mayor, balanza, cuenta T, hoja de trabajo, estados financieros y **libros de IVA** (compras, ventas CCF, consumidor final). |
| **Reportes** | Auxiliares | Auxiliares de clientes, proveedores, **inventario** (cuentas `1107%`), órdenes de servicio y centros de costo. |
| **Reportes** | Societarios | Estados y reportes societarios de solo lectura. |

---

## 3. Advertencias normativas importantes

### 3.1 No existen cuentas de mercaderías (inventario físico)

El catálogo de cuentas de Colibrí **no tiene un grupo de inventarios de bienes tangibles** ni cuentas de "mercaderías" al estilo NIC 2 clásico. La empresa modelada es de **software y servicios**, por lo que el inventario es **digital**:

| Cuenta | Nombre | Naturaleza |
|---|---|---|
| `1107` | Inventario de software genérico propio | Grupo (no admite movimiento) |
| `110701` | Versiones genéricas en producción | Activo corriente — trabajo en proceso (WIP) |
| `110702` | Licencias de versiones liberadas | Activo corriente — inventario terminado |
| `1108` / `110801` | Deterioro de inventario digital / Estimación por deterioro | Cuenta de valuación acreedora |
| `1105` / `110501`–`110503` | Servicios en proceso (MOD, servicios y CIF de órdenes) | WIP de proyectos a medida |

> **Consecuencia práctica:** si compra mercadería física, el sistema la registrará como **gasto o activo** según la cuenta que indique — **nunca creará existencias de inventario**. El único inventario que sube o baja en cuentas es el de licencias digitales, y lo hace exclusivamente por los flujos de la sección 5.

### 3.2 La compra genérica NO alimenta el inventario

La plantilla **Compra** de Registros → Documentos carga por defecto la cuenta `610102` (gastos) en el Debe. Es decir, la compra se reconoce como **gasto/compra del período**, no como entrada a inventario. Para que un costo llegue a `110702` hay que usar **Inventario → Digitales → Liberar lote**, donde el costo se captura **manualmente** por lote.

### 3.3 Implementación real de los métodos de costeo

| Método | ¿Genera asiento contable? | Uso real en el sistema |
|---|---|---|
| **PEPS** | **Sí** | Es el **único** método que origina salidas contables: al vender una licencia toma la unidad disponible con fecha de liberación más antigua (`ORDER BY fecha_liberacion, codigo_lote, numero`). También es el método aplicado en la cédula de costos por procesos. |
| **Promedio** | No | Solo se muestra como **comparativo** en Costos → Licencias descargables y en la cédula de procesos. |
| **UEPS** | No | Igual: referencia gerencial, sin efecto contable. |

Además, el **costo unitario del lote se captura manualmente** al liberarlo: el sistema no consolida automáticamente costos de compras ni capitaliza producción; el asiento de liberación es `Debe 110702 / Haber 110701` por el costo total informado.

### 3.4 Otras reglas que gobiernan todo el módulo

- **Partida doble obligatoria:** toda operación genera un asiento balanceado; el sistema exige cuadre exacto para contabilizar.
- **Inmutabilidad:** una partida contabilizada no se edita; se corrige con **reversión** (genera ajuste `AJ`) o con **nota de crédito/débito** sobre el documento.
- **Documentos internos:** los folios `CCF`/`FACTURA`/`NC`/`ND` con claves `SIM-`/`DTE-` son registros internos; no se transmiten a la Administración Tributaria.
- **Trazabilidad:** cada operación queda en **bitácora** (tercero, documento, licencia, valores) y vinculada documento ↔ partida ↔ kárdex.

---

## 4. Registro de una compra

**Flujo:** Registros → Documentos.

### Paso a paso

1. **Tercero:** en la tarjeta *Tercero de la operación* escriba NIT y razón social, marque **Proveedor** (y **Activo**) y pulse **Guardar tercero**. Localícelo en la tabla **Terceros** y **selecciónelo**.
2. **Operación:** en *Operación y documento* elija la plantilla **Compra**.
3. Indique **Fecha** (dentro del período abierto) e **Importe (USD)**.
   - Si el monto **no** incluye IVA → deje desmarcado **IVA incluido**.
   - Si el monto **ya** trae IVA → márquelo: el sistema calcula `base = total ÷ 1.13` e `IVA = total − base`.
4. **Cuenta opcional** (texto libre): reemplaza la cuenta de gasto/activo parametrizada. Si la deja vacía usa `610102`. *Ej.: si la compra es de licencias de uso interno, puede indicar `120302` ( intangible adquirido) en vez de gasto.*
5. Pulse **Previsualizar asiento**: verifica las líneas Debe/Haber y que el total **(cuadra)**.
6. Pulse **Registrar y contabilizar**: se crea el documento interno y la partida en una sola transacción; el aviso muestra el **folio**.

### Asiento que genera (perfil `COMPRA`)

Con `610102` por defecto, compra de **$113.00 neto** (base $113.00 + IVA 13 % $13.00 = total $126.00):

| Cuenta | Nombre | Debe | Haber |
|---|---|---|---|
| `610102` | Alquiler y servicios administrativos (o la indicada) | 113.00 | |
| `110301` | IVA crédito fiscal | 13.00 | |
| `210101` | Proveedores de bienes y herramientas | | 126.00 |

> Con importe **$113.00 IVA incluido**: base = 113 ÷ 1.13 = **100.00**, IVA = **13.00**, total = 113.00 → Debe gasto 100.00 + Debe IVA crédito 13.00 / Haber proveedores 113.00.

### Qué NO hace la compra

- No crea existencias (ver §3.2).
- No genera DTE ni transmisión fiscal.
- El documento queda `REGISTRADO`→`CONTABILIZADO` y aparece en la tabla **Documentos**; si el evento es `COMPRA`, entra al **Libro de compras** del Libro de IVA.

### Pagos al proveedor

La compra queda como cuenta por pagar (`210101`). El pago de la obligación es una operación **separada**: plantilla **Pago** (perfil `PAGO`: Debe `210101` / Haber `110102` Bancos, documento interno `COMPROBANTE`). En el sentido contrario, el **Cobro** a cliente sí admite **retención de IVA sufrida** cuando el cliente nos retiene: Debe `110102` por lo efectivamente recibido + Debe cuenta de IVA retenido a favor por el retenido / Haber `110201` por el total.

---

## 5. Registro de una venta

Existen **dos caminos distintos**, según qué se venda:

| Tipo de venta | Dónde se registra | Efecto en inventario |
|---|---|---|
| **Licencia digital** (del catálogo de lotes) | Inventario → Digitales | **Sí**: sale una licencia por PEPS y se reconoce costo de ventas |
| **Venta genérica** (licencia sin lote, servicio, SaaS) | Registros → Documentos | **No**: solo ingreso + IVA + cuenta por cobrar |

### 5.A Venta genérica (Registros → Documentos)

Idéntico al flujo de compra:

1. Tercero marcado como **Cliente**, seleccionado en la tabla.
2. Plantilla **Venta licencia** (ingreso `410602`) o **Venta SaaS ingreso** (ingreso `410402`).
3. Fecha, importe; **IVA incluido** solo si el monto ya trae IVA.
4. **Cuenta opcional**: reemplaza la cuenta de ingreso parametrizada.
5. **Previsualizar asiento** → verificar cuadre → **Registrar y contabilizar**.

#### Asiento que genera (perfil `VENTA`)

Venta de **$113.00 neto** a cliente (base $113.00 + IVA $13.00 = total $126.00):

| Cuenta | Nombre | Debe | Haber |
|---|---|---|---|
| `110201` | Clientes por licencias descargables | 126.00 | |
| `410602` | Licencias Colibrí Inventarios (o la indicada) | | 113.00 |
| `210201` | IVA débito fiscal | | 13.00 |

> Con **$113.00 IVA incluido**: base = 100.00, IVA = 13.00 → Debe clientes 113.00 / Haber ingreso 100.00 + Haber IVA débito 13.00.

El cobro posterior es plantilla **Cobro** (perfil `COBRO`: Debe `110102` Bancos, Haber `110201` Clientes), con opción de **retención de IVA sufrida**.

### 5.B Venta de licencia digital (Inventario → Digitales)

Requisito previo: debe existir al menos un **lote liberado** con licencias disponibles (ver §6.1) y un producto con versión **Liberada** en Inventario → Productos.

1. En la tarjeta **Concesión de licencia**, seleccione el **Cliente** (debe estar activo y marcado cliente).
2. Escriba el **Precio neto (USD)** sin IVA — el IVA se calcula aparte al 13 %.
3. Pulse **Registrar venta y costo**. El sistema:
   - Reserva por **PEPS** la licencia disponible más antigua (la UI no permite elegir lote: el costo no se selecciona arbitrariamente).
   - Genera un documento interno `FACTURA` (`SIM-LIC-`/`DTE-LIC-`) y **un solo asiento `DI`** que combina ingreso y costo.
   - Marca la licencia como entregada, actualiza el **kárdex** y deja constancia en bitácora.

#### Asiento que genera (venta + costo en una partida)

Precio neto **$240.00** (IVA $31.20, total $271.20), costo PEPS del lote **$100.00**:

| Cuenta | Nombre | Debe | Haber |
|---|---|---|---|
| `110201` | Clientes por licencias descargables | 271.20 | |
| `410602` | Ingreso por licencia | | 240.00 |
| `210201` | IVA débito fiscal | | 31.20 |
| `510302` | Costo de Colibrí Inventarios distribuido | 100.00 | |
| `110702` | Licencias de versiones liberadas | | 100.00 |

> El IVA aquí es **siempre sobre el neto**: `240 × 0.13 = 31.20`; no hay opción "IVA incluido" en esta pantalla.

---

## 6. Inventario (solo digital)

Todo el inventario del sistema son **licencias de software** organizadas en **lotes** contra **versiones de producto**. El costo del lote se captura manualmente; la salida usa **PEPS** de forma exclusiva.

### 6.1 Inventario → Productos (catálogo y versiones)

1. **Producto:** código único, nombre, modalidad (Licencia / Suscripción SaaS / Proyecto a la medida) y marca de activo. Un producto inactivo conserva historial pero no admite versiones nuevas.
2. **Versión:** se crea en estado **En producción** y debe ser única por producto. Para habilitarla en lotes: selecciónela → Estado destino **Liberada** → **Cambiar estado**.
3. Ciclo: `EN_PRODUCCION → LIBERADA → DESCONTINUADA` (terminal). Descontinuar una versión **no** afecta los lotes ya liberados con ella.

### 6.2 Inventario → Digitales

#### a) Liberar un lote (entrada a inventario)

1. Complete **Fecha**, **Código del lote** (único), **Producto/versión** (solo versiones LIBERADA), **Unidades** y **Costo unitario**; el panel calcula el **Costo total**. **Cliente titular** es opcional.
2. Pulse **Liberar lote**. El sistema crea las N licencias en estado DISPONIBLE y genera el asiento de entrada.

**Asiento de liberación** (perfil `INVENTARIO`, costo total $500):

| Cuenta | Debe | Haber |
|---|---|---|
| `110702` Licencias de versiones liberadas | 500.00 | |
| `110701` Versiones genéricas en producción | | 500.00 |

> El costo **no viene de una compra**: se informa manualmente y se traslada desde "versiones en producción" (equivalente al WIP) hacia el inventario vendible.

#### b) Vender una licencia

Ver §5.B: un clic en **Registrar venta y costo** produce el asiento combinado ingreso+IVA+costo de ventas, todo en una transacción atómica.

#### c) Devolver o revocar una licencia entregada

1. Seleccione la licencia en **Licencia entregada**, escriba el **Motivo** (queda en kárdex).
2. Elija la operación — **no son equivalentes**:
   - **Devolver al inventario:** la unidad vuelve a estar disponible por PEPS. Si la venta tiene partida trazable, el sistema **revierte el asiento completo** (ingreso, IVA, costo de ventas e inventario) y muestra el folio de la reversa; si no, avisa que el ajuste del ingreso es manual.
   - **Revocar derecho:** el derecho queda revocado y la unidad **NO** regresa al inventario; el tratamiento del ingreso se hace por separado.

#### d) Deterioro de inventario (NIC 2 / valor recuperable)

1. Seleccione el **Lote**, escriba el **Valor recuperable** del lote completo (no puede exceder su costo bruto) y la **Fecha**.
2. Pulse **Aplicar deterioro**: genera la partida de ajuste **en borrador** (perfil `DETERIORO_INVENTARIO`: Debe `610302` gasto / Haber `110801` estimación); revísela y contabilícela en el Libro diario.
3. Es **idempotente por período** (repetir con el mismo valor no duplica) y si el valor recuperable sube después, revierte el deterioro acumulado.

### 6.3 Inventario → Kárdex

Consulta de solo lectura por lote: movimientos cronológicos (Liberación, Salida PEPS, Devolución, Revocación) con costo unitario, importe y saldos de unidades y valor. Filtros por fecha y tipo de movimiento.

### 6.4 Inventario → Servicios / Accesos

Planes de servicio (código, modalidad, facturación, tarifa, cuenta de ingreso) y acumulación **gerencial** de costos MOD/servicios/CIF por plan — **no genera asientos** por sí sola.

---

## 7. Ajustes, notas y correcciones

| Situación | Herramienta | Efecto |
|---|---|---|
| Error en un documento contabilizado (devolución comercial) | Registros → Documentos → **Emitir nota de crédito** | Revierte la partida asociada y registra montos negativos; queda vinculada al documento origen. |
| Debo más al cliente/proveedor | **Emitir nota de débito** | Duplica el asiento original por el total del documento. |
| Error en una partida manual | Libro diario → **Revertir** | Crea partida de ajuste `AJ` contabilizada y marca la original como Revertida. |
| Compra/venta con cuenta equivocada | No se edita: revertir y registrar de nuevo, o NC/ND según el caso. | La partida contabilizada es inmutable. |
| Anticipo de cliente aplicado a una venta | Plantilla **Aplicar anticipo a DTE** | Traslada saldo del anticipo al DTE del mismo cliente (Debe anticipo / Haber cuenta por cobrar de la venta). |

> Las NC/ND se emiten **por el total del documento** y solo sobre documentos `CONTABILIZADO`; el motivo es obligatorio y queda en bitácora.

---

## 8. Verificación y reportes

Después de registrar, compruebe en **Reportes**:

| Reporte | Qué muestra de estas operaciones |
|---|---|
| Obligatorios → Libro diario / Mayor | Las partidas generadas por cada operación. |
| Obligatorios → Libro de compras | Documentos `CCF`/`NC`/`ND` con evento `COMPRA`. |
| Obligatorios → Libro ventas CCF / consumidor final | Ventas CCF (`VENTA`/`ANTICIPO`) y `FACTURA`/`NC`/`ND`. |
| Auxiliares → Inventario | Movimientos de las cuentas `1107%` (licencias y versiones). |
| Auxiliares → Clientes / Proveedores | Saldos por tercero de las operaciones. |

---

## 9. Resumen de cuentas clave

| Concepto | Cuenta | Naturaleza |
|---|---|---|
| Clientes por licencias | `110201` | Activo — Debe en venta, Haber en cobro |
| Clientes SaaS | `110203` | Activo |
| Proveedores | `210101` | Pasivo — Haber en compra, Debe en pago |
| IVA débito fiscal | `210201` | Pasivo — Haber en ventas |
| IVA crédito fiscal | `110301` | Activo — Debe en compras |
| Ingreso licencias | `410602` | Ingreso — Haber |
| Ingreso SaaS | `410402` | Ingreso — Haber |
| Costo licencias distribuidas | `510302` | Costo — Debe en venta PEPS |
| Inventario licencias liberadas | `110702` | Activo — Debe al liberar, Haber al vender |
| Versiones en producción (WIP) | `110701` | Activo — Haber al liberar lote |
| Estimación deterioro inventario | `110801` | Valuación acreedora — Haber en deterioro |
| Gastos/administración (defecto compra) | `610102` | Gasto — Debe en compra |
| Bancos | `110102` | Activo — Haber en pago, Debe en cobro |

---

*Documento generado a partir de la implementación real del sistema (módulos `colibri-application`, `colibri-desktop` y migraciones de catálogo). Las cuentas citadas corresponden al catálogo semilla `V2__catalogo.sql` y a los perfiles de posting `V5`, `V7`, `V10` y corrección `V29`.*
