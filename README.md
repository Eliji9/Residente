# Residente – Envío de Reportes Residentes por correo

Aplicación Fiori Elements V4 (RAP / ABAP Cloud) que lista los reportes de la tabla `ZTFI_REPORTE_VH`. El usuario puede seleccionar uno o varios y enviarlos por correo.

## Mockup

`mockup/index.html` es un prototipo navegable que muestra cómo se verá la aplicación. Se abre directamente en el navegador.

- Lista de reportes (código + descripción) con buscador y selección múltiple con check.
- El botón **Enviar por correo** se habilita cuando hay al menos un reporte seleccionado.
- Diálogo con los parámetros **Sociedad** (obligatoria), **Fecha** (obligatoria) y **Correo electrónico**. El correo viene precargado con el del usuario en sesión.

## Reglas de envío

| Correo en el diálogo | Destino |
|---|---|
| Diligenciado | Se envían los reportes seleccionados a ese correo |
| Vacío | Se envían a los destinatarios de la tabla de correos (requerimiento aparte) |

## Objetos

| Objeto | Tipo | Descripción |
|---|---|---|
| `ZTFI_REP_EMA_DES` | Tabla | Correos destinatarios por sociedad (llave: sociedad + correo). Se usan cuando el correo del diálogo queda vacío. |

## Pendiente para la construcción

- Ayuda de búsqueda de **Reporte** con los mismos datos de `ZTFI_REPORTE_VH`.
- Ayuda de búsqueda de **Sociedad** (`I_CompanyCodeVH`).
- Clase de envío que se invocará desde la acción **Enviar** (detalle por definir).
