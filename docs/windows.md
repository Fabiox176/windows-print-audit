# Primera ejecución en Windows

Si solo querés explorar el panel, abrí [informe-demo.html](informe-demo.html) desde tu copia extraída. Para **generar** el informe, hacé doble clic en [Demo-Windows.cmd](../Demo-Windows.cmd). Usa datos ficticios y no consulta el registro local de impresión.

## PowerShell 7

Desde Windows PowerShell o una terminal, ejecutá:

```powershell
pwsh --version
```

Necesitás 7.2 o posterior. `$PSVersionTable.PSVersion` indica la versión de la consola actual: puede mostrar 5.1 aunque ya tengas PowerShell 7.

Si `pwsh` no se reconoce, comprobá si PowerShell 7 ya está instalado y abrí una terminal nueva. Si falta, podés instalarlo con WinGet:

```powershell
winget install --id Microsoft.PowerShell --source winget
```

Si no contás con WinGet, usá la [guía de instalación de Microsoft](https://learn.microsoft.com/es-es/powershell/scripting/install/install-powershell-on-windows). Cerrá y volvé a abrir la terminal y repetí `pwsh --version`. El iniciador busca `pwsh.exe` en PATH.

## Carpeta del proyecto

Extraé **todo** el ZIP. La carpeta correcta tiene `Invoke-PrintAudit.ps1`, `Demo-Windows.cmd`, `src` y `samples` al mismo nivel. GitHub incluye una carpeta adicional llamada `windows-print-audit-main` al descargar la rama principal.

Por ejemplo, si elegiste `C:\WindowsPrintAudit` como destino:

```powershell
Set-Location -LiteralPath 'C:\WindowsPrintAudit\windows-print-audit-main'
Test-Path -LiteralPath .\Invoke-PrintAudit.ps1
```

Si no aparece `True`, buscá el archivo en la carpeta de extracción. Ajustá la ruta al destino que elegiste:

```powershell
Get-ChildItem 'C:\WindowsPrintAudit' -Recurse -File -Filter Invoke-PrintAudit.ps1 |
    Select-Object -ExpandProperty DirectoryName
```

Entrá en el directorio de la copia que querés probar. Si falta un archivo, volvé a extraer el ZIP completo en una carpeta nueva.

## Firma digital

Si PowerShell muestra `SecurityError` o «no está firmado digitalmente», el script puede estar bloqueado antes de iniciar. Desde la carpeta del proyecto comprobá la política de **PowerShell 7** y la marca de descarga:

```powershell
pwsh -NoProfile -Command "Get-ExecutionPolicy -List; Get-ExecutionPolicy"
Get-Item -LiteralPath .\Invoke-PrintAudit.ps1, .\src\PrintAudit.psm1 -Stream Zone.Identifier -ErrorAction SilentlyContinue
```

- **RemoteSigned con marca de Internet:** revisá el origen y el contenido de los archivos. Si tu entorno lo permite, comprobá sus huellas antes de quitar la marca solo a esos archivos.
- **AllSigned, Restricted o una directiva administrada:** respetá la política del equipo. Consultá al administrador para obtener una versión firmada o una vía de ejecución autorizada.
- **Sin marca de descarga:** quitársela no resolverá el problema. Revisá el nombre del archivo bloqueado y el primer error.

### Comprobar la copia descargada

Estas huellas SHA-256 corresponden al [script y módulo revisados en la versión 692b778](https://github.com/Fabiox176/windows-print-audit/tree/692b77813b4a193af20d4f85d98e3d794e3a0576). Compará con esta página en GitHub. Si los archivos cambiaron de versión o de finales de línea, las huellas pueden variar. Una coincidencia confirma el contenido de esos dos archivos, no sustituye una firma digital.

Solo para **RemoteSigned** y una descarga que revisaste y en la que confiás, pegá el bloque completo en PowerShell. Primero valida los dos archivos. Si alguno difiere se detiene y no desbloquea ninguno. Si coinciden, pide confirmación únicamente para los que tienen marca de descarga.

```powershell
& {
    $ErrorActionPreference = 'Stop'
    $expected = @{
        '.\Invoke-PrintAudit.ps1' = 'C048AF89B3D1C65377ADA42C855D495A613FA3F125CF0BB20C1D1035C2CDF439'
        '.\src\PrintAudit.psm1' = 'F43D4943BB9D2BB93226A188C203EF1EA9253BC1AA7471A0217CFBAE05171034'
    }
    foreach ($path in $expected.Keys) {
        if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $expected[$path]) {
            throw "La huella no coincide: $path. Revisá la versión y el origen."
        }
    }
    foreach ($path in $expected.Keys) {
        if (Get-Item -LiteralPath $path -Stream Zone.Identifier -ErrorAction SilentlyContinue) {
            Unblock-File -LiteralPath $path -Confirm
        }
    }
}
```

Volvé a iniciar la demo. No hace falta cambiar la política de ejecución. Referencias: [Unblock-File](https://learn.microsoft.com/es-es/powershell/module/microsoft.powershell.utility/unblock-file) y [directivas de PowerShell](https://learn.microsoft.com/es-es/powershell/module/microsoft.powershell.core/about/about_execution_policies).

## Informe ausente

Si la ejecución falla, el mensaje de `Start-Process` sobre un archivo inexistente es un efecto secundario. Corregí el **primer error**. Si ya había una salida de una prueba anterior, no la tomes como resultado de la nueva ejecución.

Para repetir desde la raíz del proyecto en Windows, usá `.\Demo-Windows.cmd` o este bloque en PowerShell:

```powershell
pwsh -NoProfile -File .\Invoke-PrintAudit.ps1 -Demo
if ($? -and $LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath .\output\demo\informe.html -PathType Leaf)) {
    Start-Process .\output\demo\informe.html
}
```

Para una prueba en consola sin abrir el navegador ejecutá `.\Demo-Windows.cmd --no-open`. El resultado esperado es **47 registros, 44 trabajos, 423 páginas informadas y 5 trabajos sin conteo**. Esta prueba no valida la lectura de [impresiones reales](diseno.md#prueba-manual-en-windows).
