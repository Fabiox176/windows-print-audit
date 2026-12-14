# Historial de cambios de Windows Print Audit

## [Sin publicar]

- Se incorporó la [licencia MIT](LICENSE) y se enlazó este historial desde el [README](README.md).

## [1.0.0] — 2026-12-14

Primera versión pública. Permite analizar los trabajos de impresión de un equipo durante un período determinado.

### Funciones

- Lectura local del evento 307 de Windows PrintService para las últimas 1 a 168 horas.
- Detección de registros duplicados en cada ejecución. Los trabajos sin un conteo válido de páginas se informan por separado.
- Panel HTML con filtros por fecha UTC, cola y disponibilidad del conteo. Permite exportar la selección a CSV e imprimirla en PDF.
- Generación de informes HTML, CSV y JSON con alias de cola y sin nombres de usuarios, documentos ni equipos.
- Demo con datos ficticios, disponible en el navegador y desde PowerShell. En Windows también se puede iniciar con `Demo-Windows.cmd`.

### Validación

- GitHub Actions ejecuta pruebas con datos sintéticos en Windows y Ubuntu.
- En la [prueba local en Windows](docs/diseno.md#prueba-manual-en-windows), la consola y el panel mostraron un trabajo y dos páginas informadas por el controlador.

[Sin publicar]: https://github.com/Fabiox176/windows-print-audit/compare/v1.0.0...main
[1.0.0]: https://github.com/Fabiox176/windows-print-audit/releases/tag/v1.0.0
