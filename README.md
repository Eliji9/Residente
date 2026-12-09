# Residente – Envío de Reportes Residentes por correo

Aplicación Fiori Elements V4 (RAP / ABAP Cloud) que lista los reportes de la tabla `ZTFI_REPORTE_VH`. El usuario puede seleccionar uno o varios con un check y enviarlos por correo.

## Mockup

`mockup/index.html` es un prototipo navegable que muestra cómo se ve la aplicación. Se abre directamente en el navegador.

## Reglas de envío

| Correo en el diálogo | Destino |
|---|---|
| Diligenciado | Se envían los reportes seleccionados a ese correo |
| Vacío | Se envían a todos los correos del CBO `ZZ1_MAIL_REP_RESIDENTES_HN` (campo `MAIL`) |

Sociedad y Fecha son obligatorias (sin valores por defecto). El correo es opcional.

## Objetos (`src/`)

| Orden | Objeto | Tipo | Descripción |
|---|---|---|---|
| 1 | `ZI_FI_REP_RES_VH` | CDS View Entity | Ayuda de búsqueda de Reporte (datos de `ZTFI_REPORTE_VH`) |
| 2 | `ZR_FI_REP_RESIDENTE` | CDS Root View Entity | Lista de reportes (`ZTFI_REPORTE_VH`) |
| 3 | `ZA_FI_REP_RES_ENVIO` | CDS Root Abstract Entity | Parámetros de la acción: Sociedad (ayuda `I_CompanyCodeVH`), Fecha, Correo |
| 3.1 | `ZA_FI_REP_RES_ENVIO` | Behavior Definition (abstracta) | Sociedad y Fecha obligatorias en el diálogo (`mandatory : execute`) |
| 4 | `ZC_FI_REP_RESIDENTE` | CDS Projection View | Proyección para la UI |
| 5 | `ZC_FI_REP_RESIDENTE` | Metadata Extension | Columnas, filtro y botón **Enviar por correo** |
| 5.1 | `ZFI_REP_RESIDENTE` | Clase de mensajes | Mensajes de la app (`src/zfi_rep_residente.msag.txt`) |
| 6 | `ZCL_SEND_EXCEL_MAIL` | Clase existente del job (cambio menor) | Nuevo parámetro opcional `P_MAIL`: lleno = ese correo; vacío = correos del CBO (como hoy). Clase completa en `src/zcl_send_excel_mail.clas.abap` (cambios marcados con " NUEVO) |
| 7 | `ZR_FI_REP_RESIDENTE` | Behavior Definition | Unmanaged, acción `enviarCorreo` |
| 8 | `ZBP_R_FI_REP_RESIDENTE` | Behavior Pool | Validaciones de la acción; en el SAVE programa el job `ZJT_REP_RESIDENTES_JOB` (`S_IDREP`, `P_BURKS`, `P_DATE`, `P_MAIL`) |
| 9 | `ZC_FI_REP_RESIDENTE` | Behavior Definition (proyección) | `use action enviarCorreo` |
| 10 | `ZSD_FI_REP_RESIDENTE` | Service Definition | Expone la app y las ayudas de búsqueda |
| 11 | `ZSB_FI_REP_RESIDENTE_O4` | Service Binding | OData V4 – UI (se crea con el asistente de ADT) |

Activa primero el cambio de `ZCL_SEND_EXCEL_MAIL` (y confirma `P_MAIL` en el catálogo `ZCE_REP_RESIDENTES_JOB`) y luego el behavior pool.

## Pendiente

- Nada por ahora.
