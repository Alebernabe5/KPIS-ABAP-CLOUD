# Estimador de ATC

Herramienta SAP (ABAP Cloud + RAP + Fiori Elements) que **estima cuántas horas cuesta corregir una exportación de la ATC** (ABAP Test Cockpit) en una migración a S/4HANA, y que **aprende** de cada proyecto mediante una base de conocimiento validada por expertos y un clasificador con IA.

> Con una ATC real de 21.972 filas: **6.351 hallazgos** agrupados, **16 decisiones funcionales** y una estimación desglosada por prioridad, categoría y paquete en unos segundos.

---

## Índice
- [Qué hace](#qué-hace)
- [Aplicaciones](#aplicaciones)
- [Arquitectura](#arquitectura)
- [Modelo de estimación](#modelo-de-estimación)
- [Clasificador con IA](#clasificador-con-ia)
- [Estructura de objetos](#estructura-de-objetos)
- [Instalación](#instalación)
- [Configuración](#configuración)
- [Uso](#uso)
- [Pruebas](#pruebas)
- [Dónde tocar](#dónde-tocar)
- [Decisiones de diseño](#decisiones-de-diseño)
- [Hoja de ruta](#hoja-de-ruta)

---

## Qué hace
1. **Sube** una exportación de la ATC (XLSX o CSV) desde Fiori.
2. **Lee** el archivo en segundo plano (bgPF): localiza la hoja `Data` aunque haya otras (p. ej. tablas dinámicas) y las columnas **por su nombre**, no por su posición.
3. **Agrupa** las filas repetidas: mismo error en el mismo objeto = un hallazgo con N ocurrencias (≈ 60 % menos filas).
4. **Clasifica** los errores y notas SAP que no conoce con un **clasificador intercambiable**: IA (Google Gemini, Claude…) o reglas por palabras clave.
5. **Estima** los minutos de cada hallazgo y crea una **tarea de decisión funcional** por cada nota SAP que la requiera.
6. **Muestra** KPIs, desglose por categoría y paquete y la tabla de hallazgos con el **origen de cada tiempo** (IA, reglas o manual).
7. Un experto **valida o corrige** los tiempos en la app de base de conocimiento; lo validado nunca se sobrescribe y la IA lo usa como ejemplo.

## Aplicaciones

### App de cargas
| Pantalla | Contenido |
|---|---|
| Lista de cargas | Archivos subidos, estado con semáforo, horas totales, hallazgos. Botones **Crear** y **Procesar** |
| Cabecera de la carga | KPIs: horas totales, horas P1 / P2 / P3, horas de decisiones, hallazgos, cobertura del catálogo |
| Horas por categoría | Corrección mecánica, longitud de campo, simplificación S/4, BD/SQL, sintaxis/código muerto, otros (con % del total) |
| Horas por paquete | Horas, % de las correcciones, horas P1, objetos, hallazgos |
| Hallazgos | Ordenados por prioridad y horas; filtros por prioridad, tipo de tarea, categoría, paquete, objeto y **origen del tiempo** |
| Ficha del hallazgo | Detalle del error, minutos estimados y **solución propuesta** |

### App de base de conocimiento
| Pantalla | Contenido |
|---|---|
| Catálogo de errores | Categoría (desplegable), minutos de la 1.ª aparición y por repetición, origen, **horas que suma en la última carga**. Acciones **Validar** y **Editar** |
| Notas SAP | *Requiere decisión* / *Informativa*, minutos de decisión, objetos afectados. Acciones **Validar** y **Editar** |

Todas las tablas incluyen de serie **Exportar a hoja de cálculo**.

## Arquitectura

```mermaid
flowchart TD
    A["App de cargas (Fiori)<br/>Subir Excel/CSV · Procesar"] --> B["Acción procesar<br/>ZBP_R_ABG_ATC_CARGA"]
    B --> C["bgPF · ZCL_ABG_ATC_PROCESO"]
    C --> D["ZCL_ABG_ATC_LECTOR<br/>hoja Data · columnas por mapeo"]
    D --> E["ZCL_ABG_ATC_ESTIMADOR<br/>agrupar · minutos · decisiones"]
    E --> F["ZCL_ABG_ATC_CLASIF_FACTORY"]
    F --> G["ZCL_ABG_ATC_CLASIF_IA"]
    F --> H["ZCL_ABG_ATC_CLASIF_REGLAS"]
    G --> I["ZIF_ABG_ATC_LLM<br/>Gemini · Claude · simulado"]
    G -. respaldo .-> H
    E --> J[("Tablas<br/>HALL · CATAL · NOTA")]
    J --> K["Vistas CDS<br/>KPIs · categoría · paquete · impacto"]
    K --> L["Ficha de la carga"]
    K --> M["App base de conocimiento"]
    M -- corrige y valida --> J
```

- **Dos capas RAP**: `ZR_` (negocio, con BDEF) y `ZC_` (proyección para Fiori, anotaciones en Metadata Extensions).
- **Totales calculados** en vistas CDS agregadas, nunca guardados.
- **Hallazgo** como BO propio asociado a la carga (no composición), para no copiar miles de filas a los borradores.

## Modelo de estimación

```
Hallazgo = minutos_base                          (1.ª aparición: entender y corregir)
         + minutos_adicional × (mín(N, 10) − 1)  (2.ª a 10.ª)
         + 2 × máx(N − 10, 0)                    (11.ª en adelante: mecánico, pero cuenta)

Decisión funcional = minutos de decisión de la nota, una vez por nota y carga
Total = Σ hallazgos + Σ decisiones
```

- `minutos_base` y `minutos_adicional` vienen del **catálogo** (check + mensaje).
- La **prioridad** de la ATC no estima: sirve para planificar oleadas (P1 → P2 → P3).

## Clasificador con IA
- **Sin BTP**: la llamada se hace directamente desde ABAP por HTTPS (`CL_WEB_HTTP_CLIENT_MANAGER`).
- **Intercambiable**: `ZIF_ABG_ATC_LLM` separa *cómo* se llega al modelo de *qué* se le pide.
  - `ZCL_ABG_ATC_LLM_OPENAI`: cualquier API compatible con OpenAI (Google Gemini, Mistral, Groq, OpenRouter, Ollama…).
  - `ZCL_ABG_ATC_LLM_CLAUDE`: API de Anthropic.
  - `ZCL_ABG_ATC_LLM_SIMULADO`: respuestas fijas para pruebas sin conexión.
- **Aprende del experto**: cada petición incluye hasta 30 errores **validados** como ejemplos.
- **Segura ante fallos**: la respuesta (JSON) se valida campo a campo; lo inválido, ausente o una caída de la IA lo cubren las **reglas**. La carga nunca falla por la IA.
- **Privacidad**: solo se envían textos genéricos de SAP (título del check, mensaje y nota). **Nunca código fuente ni nombres de objetos.**
- Lo que clasifica la IA entra con **origen I** y sin validar.

## Estructura de objetos
Paquete `ZABG_ATC`. Prefijos: `ZR_` vista de negocio · `ZC_` proyección · `ZI_` vista auxiliar/agregada.

| Área | Objetos |
|---|---|
| Diccionario | Dominios `ZD_ABG_ATC_*`, elementos `ZDE_ABG_ATC_*`; tablas `ZABG_ATC_CARGA`, `_HALL`, `_CATAL`, `_NOTA`, `_MAPEO`, `_CONFIG`; tablas de draft `_CARGA_D`, `_CATAL_D`, `_NOTA_D` |
| Carga (RAP) | `ZR_/ZC_ABG_ATC_CARGA` + BDEF con draft, acción `procesar` y *additional save*; `ZBP_R_ABG_ATC_CARGA` |
| Proceso | `ZCX_ABG_ATC_ERROR`, `ZCL_ABG_ATC_DATOS_INI`, `ZCL_ABG_ATC_LECTOR`, `ZCL_ABG_ATC_ESTIMADOR`, `ZCL_ABG_ATC_PROCESO` |
| Clasificación | `ZIF_ABG_ATC_CLASIFICADOR`, `ZCL_ABG_ATC_CLASIF_REGLAS`, `ZCL_ABG_ATC_CLASIF_IA`, `ZCL_ABG_ATC_CLASIF_FACTORY`, `ZIF_ABG_ATC_LLM`, `ZCL_ABG_ATC_LLM_OPENAI`, `ZCL_ABG_ATC_LLM_CLAUDE`, `ZCL_ABG_ATC_LLM_SIMULADO` |
| Resultados | `ZR_/ZC_ABG_ATC_HALL`, `ZI_ABG_ATC_CARGA_RES`, `ZI_/ZC_ABG_ATC_CARGA_CAT`, `ZI_/ZC_ABG_ATC_CARGA_PAQ` |
| Base de conocimiento | `ZR_/ZC_ABG_ATC_CATAL`, `ZR_/ZC_ABG_ATC_NOTA` (con draft y acción `validar`), `ZI_ABG_ATC_CATEG_VH`, `ZI_ABG_ATC_CARGA_ULT`, `ZI_ABG_ATC_CATAL_IMP`, `ZI_ABG_ATC_NOTA_IMP` |
| Servicios | `ZSD_ABG_ATC` + `ZUI_ABG_ATC_O4` (cargas); `ZSD_ABG_ATC_CATAL` + `ZUI_ABG_ATC_CATAL_O4` (base de conocimiento) — OData V4 UI |
| Utilidades (F9) | `ZCL_ABG_ATC_CONFIG_CLASIF` (elegir clasificador), `ZCL_ABG_ATC_RESET` (reiniciar base de conocimiento) |

## Instalación

### Requisitos
- SAP S/4HANA con **ABAP Cloud** (modelo de desarrollo *ABAP for Cloud Development*) y Eclipse ADT.
- APIs liberadas usadas: `XCO_CP_XLSX` (Excel), `CL_BGMC_PROCESS_FACTORY` (bgPF), `CL_HTTP_DESTINATION_PROVIDER` y `CL_WEB_HTTP_CLIENT_MANAGER` (HTTP), `/UI2/CL_JSON`, `DDCDS_CUSTOMER_DOMAIN_VALUE_T`.
- Para la IA: salida HTTPS del sistema al proveedor y su certificado en **STRUST**.

### Importar el código
El código se versiona con [abapGit](https://abapgit.org): clona el repositorio en un paquete nuevo y activa.

### Orden de activación (si se crea a mano)
1. Dominios → elementos de datos → tablas → `ZCX_ABG_ATC_ERROR`.
2. `ZI_ABG_ATC_CARGA_RES` → `ZR_/ZC_ABG_ATC_HALL` (+ MDE) → `ZI_/ZC_ABG_ATC_CARGA_CAT` y `_PAQ` (+ MDE) → `ZR_ABG_ATC_CARGA`.
3. Interfaces y clases: `ZIF_ABG_ATC_CLASIFICADOR` → reglas → `ZIF_ABG_ATC_LLM` → clasificador IA → conexiones → fábrica → lector → estimador → proceso.
4. BDEF `ZR_ABG_ATC_CARGA` + tabla de draft (Ctrl+1) + Behavior Pool **juntos** → proyección → BDEF de proyección → MDE → servicio → binding (*Publish*).
5. Base de conocimiento: `ZI_ABG_ATC_CATEG_VH`, `ZI_ABG_ATC_CARGA_ULT`, vistas de impacto → `ZR_` + BDEF + draft + BP de catálogo y notas → `ZC_` + BDEF + MDE → servicio y binding.
6. Ejecutar **F9** en `ZCL_ABG_ATC_DATOS_INI` (mapeo de cabeceras del Excel).

## Configuración
Tabla `ZABG_ATC_CONFIG` (clave / valor):

| Clave | Ejemplo | Uso |
|---|---|---|
| `CLASIFICADOR` | `GEMINI` · `CLAUDE` · `SIMULADO` · `REGLAS` | Clasificador del proceso (vacío = reglas) |
| `LLM_URL` | `https://generativelanguage.googleapis.com/v1beta/openai/chat/completions` | Endpoint compatible con OpenAI |
| `LLM_MODEL` | `gemini-3.5-flash-lite` | Modelo |
| `LLM_API_KEY` | *(secreto)* | Clave del proveedor |
| `CLAUDE_MODEL` / `CLAUDE_API_KEY` | `claude-sonnet-5-5` / *(secreto)* | Solo para `CLAUDE` |

> ⚠️ **Las claves de API nunca van en el código ni en este repositorio.** Se graban en la tabla con una clase temporal que se ejecuta y se **borra antes de liberar la orden de transporte**. `ZCL_ABG_ATC_CONFIG_CLASIF` muestra la configuración ocultando las claves.

Para cambiar de clasificador: constante `c_clasificador` en `ZCL_ABG_ATC_CONFIG_CLASIF` → F9.

## Uso
1. Binding `ZUI_ABG_ATC_O4` → *Carga* → **Preview**.
2. **Crear** → descripción + archivo de la ATC → **Guardar**.
3. **Procesar** → la carga pasa a *En proceso* y, al terminar, a *Procesada* con el mensaje resumen.
4. Abrir la carga: KPIs, desgloses y hallazgos.
5. Binding `ZUI_ABG_ATC_CATAL_O4` → *Catalogo* / *Nota*: revisar lo que más horas suma, **Validar** o **Editar**.
6. Reprocesar la carga para recalcular con los tiempos validados.

## Pruebas
Cada pieza se prueba sola con **F9** en Eclipse:

| Clase | Comprueba |
|---|---|
| `ZCL_ABG_ATC_LECTOR` | Lee la última carga: filas y combinaciones check + mensaje |
| `ZCL_ABG_ATC_ESTIMADOR` | Estima en seco (no graba): hallazgos, decisiones, minutos |
| `ZCL_ABG_ATC_PROCESO` | Procesa y graba sin bgPF |
| `ZCL_ABG_ATC_LLM_SIMULADO` | Clasificador IA de punta a punta con IA simulada y respaldo de reglas |
| `ZCL_ABG_ATC_LLM_OPENAI` / `_CLAUDE` | Conexión real con la IA + clasificación en seco de 5 errores |
| `ZCL_ABG_ATC_RESET` | Simula (por defecto) o borra la base de conocimiento |

## Dónde tocar
| Quiero… | Dónde |
|---|---|
| Aceptar otro nombre de columna del Excel | Tabla `ZABG_ATC_MAPEO` (vía `ZCL_ABG_ATC_DATOS_INI`) |
| Leer otra hoja | `ZCL_ABG_ATC_LECTOR` → `leer_xlsx` (lista `nombres`) |
| Cambiar el modelo de minutos | `ZCL_ABG_ATC_ESTIMADOR` → `c_tope_repeticiones`, `c_minutos_repeticion` |
| Cambiar las reglas | `ZCL_ABG_ATC_CLASIF_REGLAS` |
| Cambiar lo que se pide a la IA | `ZCL_ABG_ATC_CLASIF_IA` → `instrucciones_errores` / `instrucciones_notas` |
| Añadir otro proveedor de IA | Nueva clase con `ZIF_ABG_ATC_LLM` + un `WHEN` en `ZCL_ABG_ATC_CLASIF_FACTORY` |
| Añadir un KPI | `ZI_ABG_ATC_CARGA_RES` → `ZR_ABG_ATC_CARGA` (+ `readonly` en BDEF) → **regenerar tabla de draft** → `ZC_` → MDE |
| Columnas, filtros, secciones | Metadata Extension de la `ZC_` correspondiente |

## Decisiones de diseño
- Herramienta **genérica**: columnas por nombre, hoja `Data` por nombre.
- **Datos en tablas, lógica en código**: los tiempos no se programan.
- Procesamiento en **segundo plano** (bgPF) para no bloquear Fiori con miles de filas.
- **Draft** en todo lo editable (en OData V4, Fiori Elements sin draft es de solo lectura).
- Lo **validado por una persona nunca se sobrescribe**.
- La IA **propone**, una persona **valida**; si la IA falla, las reglas responden.
- **Secretos fuera del código**.

## Hoja de ruta
- [ ] Botón **Reclasificar con IA** en la app del catálogo.
- [ ] Envío a la IA **por bloques** cuando haya muchos errores.
- [ ] Comparar horas IA frente a reglas.
- [ ] Importar el catálogo desde Excel.
- [ ] **Tiempo real frente a estimado**: anotar minutos reales al cerrar hallazgos y recalibrar el catálogo.
- [ ] App Fiori definitiva en el Launchpad (`manifest.json`, tabla con *scroll*).

## Licencia
Pendiente de definir.
