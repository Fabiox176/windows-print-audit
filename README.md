<h1 align="center"><img src="docs/assets/cover.svg" alt="Windows Print Audit — Auditoría de impresión con PowerShell 7.2+" width="100%"></h1>

<p align="center">
  <a href="#probar-la-demo"><strong>Probar la demo</strong></a> ·
  <a href="#consultar-windows">Consultar Windows</a> ·
  <a href="docs/diseno.md">Diseño técnico</a> ·
  <a href="https://github.com/Fabiox176/windows-print-audit/actions/workflows/test.yml">Pruebas en GitHub Actions</a>
</p>

**¿Cuántos trabajos registró Windows y de cuántos conocemos el número de páginas?** Esta herramienta procesa el evento 307 de Windows PrintService, descarta registros repetidos y separa los trabajos cuyo controlador no informa un conteo válido.

[![Dashboard interactivo: volumen diario, ranking de colas y trabajos sin conteo.](docs/assets/informe-demo.png)](docs/assets/informe-demo.png)

## Probar la demo

**[Descargá el dashboard HTML](docs/informe-demo.html)** con el botón de descarga de GitHub y abrilo en tu navegador. Funciona sin conexión y sin instalar PowerShell. La captura de arriba es estática.

La [muestra](samples/events.xml) cubre **7 días, 4 colas y 47 eventos ficticios**. Hay 44 trabajos válidos: 39 informan 423 páginas en total y 5 carecen de conteo. Se excluyen un duplicado, un registro inválido y otro evento.

- **Filtrá por fecha UTC, cola o conteo.** Las dos fechas están incluidas. Los indicadores, los gráficos y la tabla cambian juntos.
- **Alterná Páginas y Trabajos** para comparar la actividad diaria y el ranking por cola. Un guion indica que el conteo se desconoce.
- **Exportá a CSV o imprimí en PDF.** Ambas opciones incluyen todos los trabajos filtrados, no solo la página visible. Para PDF elegí «Guardar como PDF» en el diálogo de impresión.
- **Restablecé los filtros** para volver a la muestra completa. La sección de calidad conserva siempre los totales de la lectura original.

**Prueba rápida:** seleccioná el 15/01/2026 en ambas fechas y elegí `COLA-02`. Vas a ver dos trabajos y siete páginas informadas. Elegí «Sin dato»: queda un trabajo válido sin páginas conocidas.

## Generar un informe con PowerShell

Necesitás **PowerShell 7.2 o posterior** en Windows o Linux. La demo usa datos ficticios: no requiere impresoras, módulos adicionales ni permisos de administrador.

1. [Descargá el proyecto](https://github.com/Fabiox176/windows-print-audit/archive/refs/heads/main.zip) y descomprimilo.
2. Abrí una terminal en la carpeta que contiene `Invoke-PrintAudit.ps1`.
3. Ejecutá este comando y abrí `output/demo/informe.html` en el navegador.

```powershell
pwsh -NoProfile -File ./Invoke-PrintAudit.ps1 -Demo
```

| Archivo generado | Para qué sirve |
| --- | --- |
| `informe.html` | Filtrar trabajos, comparar colas y exportar la selección. |
| `trabajos.csv` | Analizar trabajos por día UTC y alias de cola en una planilla. |
| `resumen.json` | Integrar los totales en otro proceso. |

Cada ejecución reemplaza los informes del mismo modo. Para obtener un objeto en PowerShell sin escribir archivos, ejecutá `./Invoke-PrintAudit.ps1 -Demo -PassThru`.

## Consultar Windows

En el equipo que procesa la cola, verificá que el canal `Microsoft-Windows-PrintService/Operational` esté habilitado y que tengas permiso de lectura. Para una impresora USB suele ser la PC conectada; para una cola compartida, el servidor de impresión.

```powershell
pwsh -NoProfile -File ./Invoke-PrintAudit.ps1 -Local -Hours 24
```

El modo local admite entre **1 y 168 horas** y guarda los resultados en `output/local/`. Si el canal está deshabilitado, se detiene sin modificarlo. Sin parámetros se ejecuta la demo.

> [!NOTE]
> El análisis cubre un equipo y un período por ejecución. No instala agentes ni consulta otros equipos. Para retirarlo, eliminá la carpeta del proyecto cuando ya no necesites sus informes.

## Cómo se procesan los eventos

```mermaid
flowchart TD
    A[XML de muestra] --> C{¿Evento 307 válido?}
    B[Registro local de Windows] --> C
    C -->|Sí| D{¿Registro repetido?}
    C -->|No| E[Inválidos y otros eventos]
    D -->|Sí| F[Duplicados]
    D -->|No| G[Trabajos por cola con y sin conteo]
    E --> H[Informe HTML · CSV · JSON]
    F --> H
    G --> H
```

- **Duplicados.** Se compara equipo, ID de registro y hora UTC. El ID del trabajo puede reutilizarse. La deduplicación se limita a la ejecución actual.
- **Privacidad.** Los informes omiten usuarios, documentos y nombres de equipos e impresoras. Los alias se generan en cada ejecución. El HTML contiene el detalle completo aunque filtres la vista; compartí el CSV filtrado si querés entregar solo una selección. El directorio `output/` está excluido de Git.
- **Límites.** El evento no identifica de forma concluyente a una persona. Tampoco permite sumar datos de cliente y servidor sin riesgo de duplicar trabajos. [Ver criterios técnicos](docs/diseno.md).

## Pruebas

```powershell
pwsh -NoProfile -File ./tests/Test-PrintAudit.ps1
```

[GitHub Actions](.github/workflows/test.yml) ejecuta [nueve comprobaciones](tests/Test-PrintAudit.ps1) en Windows y Ubuntu con datos sintéticos. Entre ellas: registros duplicados, XML inválido, conteos ausentes, resultados vacíos y consistencia de los tres formatos.

La lectura del registro nativo se comprueba por separado con [una impresión de prueba en Windows](docs/diseno.md#prueba-manual-en-windows).

---

**Fabio Renee Romero** · Infraestructura IT y automatización · [GitHub](https://github.com/Fabiox176) · [LinkedIn](https://www.linkedin.com/in/fabiox176/)
