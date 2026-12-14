# Criterios técnicos

## Qué cuenta como trabajo

El módulo lee XML de PrintService en vez del mensaje traducido del visor. Solo interpreta el evento 307 con la estructura `UserData/DocumentPrinted`. La muestra representa dos orígenes ficticios: una cola de red y una local. El código no intenta adivinar el tipo de conexión por el nombre del puerto.

| Dato | Tratamiento |
| --- | --- |
| Proveedor e ID | Filtrar antes de contabilizar. |
| Equipo, EventRecordID y hora UTC | Clave en memoria para deduplicar dentro de la ejecución. |
| Param5 | Nombre de cola. Se combina con el equipo para generar un alias local. |
| Param8 | Solo un entero positivo aporta páginas al total conocido. |
| Documento, cuenta y equipo cliente | No se exportan. Una cuenta del spooler no prueba quién inició el trabajo. |

No se usa el ID del trabajo como clave porque puede reutilizarse. Si se repite la misma clave de evento, prevalece el primer registro válido. La deduplicación no vincula los eventos de un cliente y un servidor que hayan registrado el mismo trabajo con identidades distintas. No sumes informes de ambos extremos sin conciliarlos.

## Cómo leer el resultado

- **Leídos = trabajos + duplicados + inválidos + otros.** Los trabajos sin conteo son un subconjunto de los válidos.
- Una cola vacía o un registro sin identificadores necesarios pasa a inválidos. Un conteo vacío, negativo, cero o no numérico pasa a «Sin dato».
- Las páginas declaradas por el controlador no certifican la salida física. El dúplex, las copias y los errores del equipo requieren contraste con contadores físicos.
- Un informe sin registros puede deberse a falta de actividad, al período seleccionado o a la retención del canal. Los errores de acceso no se convierten en conteos de cero.
- Los alias se asignan por orden de aparición. No sirven para comparar la misma impresora entre ejecuciones. El programa carga el período en memoria; empezá con una hora para colas de mucho volumen.

## Prueba manual en Windows

Esta comprobación es independiente de la suite sintética y requiere PowerShell 7, permisos de lectura y un equipo de prueba autorizado.

1. Verificá que el canal Operational de PrintService esté habilitado en el equipo que procesa la cola.
2. Enviá un documento ficticio de dos páginas y una copia. Anotá la hora. Para USB, revisá la PC conectada; para una cola compartida, revisá el servidor.
3. Ejecutá `./Invoke-PrintAudit.ps1 -Local -Hours 1` desde PowerShell 7.
4. Contrastá el número de eventos 307 de esa hora en el visor con el informe. Si el controlador indica cero, verificá que el trabajo figure sin conteo. Si no hay evento, revisá el origen antes de sacar conclusiones.
5. Revisá localmente que el CSV incluya solo día UTC, alias, páginas y estado. Mantené los archivos de prueba fuera del repositorio.

Esta edición no incluye correlación con sesiones, capturas en vivo de la cola, reenvío centralizado ni estado persistente. Es un análisis por período, no un servicio permanente.
