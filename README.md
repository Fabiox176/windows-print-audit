# Windows Print Audit

**Auditoría de impresión con PowerShell y eventos de Windows**  
[Ver el informe de ejemplo en HTML](docs/informe-demo.html) · [Decisiones técnicas y límites](docs/diseno.md) · [Pruebas](tests/Test-PrintAudit.ps1)

¿Cuántos trabajos registró Windows y para cuántos conocemos el número de páginas? Una cola puede devolver cero páginas y un registro puede aparecer dos veces al consolidar datos. Este proyecto separa esos casos para no confundir el volumen registrado con el consumo real de papel.

Versión de laboratorio basada en una necesidad de soporte e infraestructura IT. Procesa archivos de muestra o consulta el canal local de impresión en Windows. No requiere una impresora para probar la demo.

## Ejemplo con datos ficticios

| Cola | Trabajos válidos | Páginas informadas | Trabajos sin conteo |
| :--- | ---: | ---: | ---: |
| COLA-01 | 3 | 10 | 0 |
| COLA-02 | 2 | 7 | 1 |
| **Total** | **5** | **17** | **1** |

De los 8 registros de entrada, uno está duplicado, uno no tiene cola y otro corresponde a un evento distinto. **17 es la suma de los cuatro conteos conocidos**. El quinto trabajo no permite calcular un total exacto.

## Probar en un minuto

1. Descargá y descomprimí el repositorio. Abrí una terminal en la carpeta que contiene `Invoke-PrintAudit.ps1`.
2. Usá PowerShell 7.2 o superior (`pwsh`), sin módulos adicionales. La demo funciona sin permisos de administrador.
3. Ejecutá:

```powershell
pwsh -NoProfile -File ./Invoke-PrintAudit.ps1 -Demo
```

Abrí `output/demo/informe.html` en el navegador. En esa misma carpeta vas a encontrar `trabajos.csv` para analizar por día y cola, y `resumen.json` para integraciones. Los archivos se reemplazan al volver a ejecutar el mismo modo. También podés abrir directamente el archivo descargado `docs/informe-demo.html`.

## Consultar Windows en modo de lectura

En una PC de laboratorio o un servidor de impresión autorizado, con acceso de lectura al canal **Microsoft-Windows-PrintService/Operational**, ya habilitado:

```powershell
pwsh -NoProfile -File ./Invoke-PrintAudit.ps1 -Local -Hours 24
```

La ventana admite de 1 a 168 horas. Los resultados se guardan en `output/local/`. Si el canal está deshabilitado, el programa informa el problema y se detiene. No modifica servicios, permisos ni tareas programadas.

Sin parámetros se ejecuta la demo. Desde PowerShell 7, usá `./Invoke-PrintAudit.ps1 -Demo -PassThru` para obtener el resultado como objeto sin escribir informes.

## Flujo

```mermaid
flowchart LR
    A[XML sintético] --> C[Validar evento 307]
    B[Registro local] --> C
    C --> D[Deduplicar]
    D --> E[Asignar alias y evaluar páginas]
    E --> F[HTML · CSV · JSON]
```

## Verificación

```powershell
pwsh -NoProfile -File ./tests/Test-PrintAudit.ps1
```

La suite usa solo la muestra. Incluye registros repetidos, ID de trabajo reutilizado, registros de dos equipos, XML inválido, páginas ausentes, entrada vacía, consistencia de salidas y exclusión de identificadores. El flujo de GitHub Actions está preparado para Windows y Linux. La validación manual de la lectura nativa se describe en [la guía técnica](docs/diseno.md#prueba-manual-en-windows).

## Alcance y privacidad

- El análisis cubre eventos que Windows registró en el equipo consultado. No descubre impresoras ni consulta automáticamente otras máquinas.
- No atribuye trabajos a personas ni exporta nombres de documentos, usuarios, equipos o impresoras. Los alias se regeneran en cada ejecución.
- La demo no contiene registros operativos. No publiques registros reales ni salidas locales. El directorio `output/` está excluido de Git.
- No instala agentes. Para retirarlo, borrá la carpeta del proyecto cuando ya no necesites sus informes.

**Fabio Renee Romero** · [GitHub](https://github.com/Fabiox176) · [LinkedIn](https://www.linkedin.com/in/fabiox176/)
