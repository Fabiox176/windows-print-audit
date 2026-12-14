#requires -Version 7.2
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$scriptPath = Join-Path $root 'Invoke-PrintAudit.ps1'
Import-Module (Join-Path $root 'src/PrintAudit.psm1') -Force
function Assert-That([bool]$Condition, [string]$Message) {
    if (!$Condition) { throw $Message }
    Write-Host "OK: $Message"
}
$r = & $scriptPath -Demo -PassThru
Assert-That ($r.Leidos -eq 8 -and $r.Trabajos -eq 5 -and $r.Duplicados -eq 1 -and
    $r.Invalidos -eq 1 -and $r.Otros -eq 1) 'Clasifica sin perder trabajos con JobID reutilizado'
Assert-That ($r.PaginasInformadas -eq 17 -and $r.SinConteo -eq 1 -and
    $null -eq $r.Detalle[2].Paginas) 'Distingue cero de páginas conocidas'
$sample = [xml](Get-Content (Join-Path $root 'samples/events.xml') -Raw)
$one = $sample.Events.Event[0].OuterXml
$other = $one.Replace('LAB-A','LAB-C')
$pair = ConvertTo-PrintAudit -Events @($one,$other)
Assert-That ($pair.Trabajos -eq 2 -and $pair.Detalle[0].Cola -ne $pair.Detalle[1].Cola) 'Separa equipos con el mismo número de registro'
$missing = ConvertTo-PrintAudit -Events @($one.Replace('<Param8>5</Param8>',''))
Assert-That ($missing.SinConteo -eq 1 -and !$missing.PaginasInformadas) 'Tolera ausencia de Param8'
$bad = ConvertTo-PrintAudit -Events @('<Event>', '<!DOCTYPE x><Event/>')
Assert-That ($bad.Invalidos -eq 2) 'Descarta XML truncado y DTD'
$empty = ConvertTo-PrintAudit -Events @()
Assert-That ($empty.Trabajos -eq 0 -and $empty.Detalle.Count -eq 0) 'Admite períodos sin eventos'
& $scriptPath -Demo | Out-Null
$folder = Join-Path $root 'output/demo'
$csv = @(Import-Csv (Join-Path $folder 'trabajos.csv'))
$json = Get-Content (Join-Path $folder 'resumen.json') -Raw | ConvertFrom-Json
$html = Get-Content (Join-Path $folder 'informe.html') -Raw
Assert-That ($csv.Count -eq 5 -and $json.Trabajos -eq 5 -and $html -notmatch '\{\{' -and
    $html.Contains('<th>COLA-01</th><td>3</td><td>10</td>')) 'CSV, JSON y HTML coinciden'
$all = (Get-ChildItem $folder -File | Get-Content -Raw) -join ''
Assert-That ($all -notmatch 'Ejemplo.pdf|persona|CLIENTE-DEMO|LAB-A|LAB-B|USB001|IP_DEMO|>Red<') 'No filtra identificadores de la muestra'
