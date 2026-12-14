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
Assert-That ($r.Leidos -eq 47 -and $r.Trabajos -eq 44 -and $r.Duplicados -eq 1 -and
    $r.Invalidos -eq 1 -and $r.Otros -eq 1) 'Clasifica sin perder trabajos con JobID reutilizado'
Assert-That ($r.PaginasInformadas -eq 423 -and $r.SinConteo -eq 5 -and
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
& $scriptPath -Demo -WarningAction Stop | Out-Null
$folder = Join-Path $root 'output/demo'
$header = Get-Content (Join-Path $folder 'trabajos.csv') -TotalCount 1
Assert-That ($header -ceq '"DiaUTC","Cola","Paginas","Estado"') 'El CSV comienza con las cuatro columnas públicas, sin metadatos de tipo'
$csv = @(Import-Csv (Join-Path $folder 'trabajos.csv'))
$json = Get-Content (Join-Path $folder 'resumen.json') -Raw | ConvertFrom-Json
$html = Get-Content (Join-Path $folder 'informe.html') -Raw
$payload = [regex]::Match($html, '<script type="application/json" id="dataset">(.+?)</script>').Groups[1].Value
$jobs = @($payload | ConvertFrom-Json)
Assert-That ($csv.Count -eq 44 -and $json.Trabajos -eq 44 -and $html -notmatch '\{\{' -and
    $jobs.Count -eq 44 -and ($jobs | Measure-Object Paginas -Sum).Sum -eq $json.PaginasInformadas -and
    @($jobs | Where-Object { $null -eq $_.Paginas }).Count -eq $json.SinConteo) 'CSV, JSON y HTML coinciden'
Assert-That (@($jobs | Group-Object DiaUTC).Count -eq 7 -and
    @($jobs | Group-Object Cola).Count -eq 4 -and
    @($jobs | Where-Object { $_.Cola -eq 'COLA-01' -and $_.DiaUTC -eq '2026-01-15' }).Count -eq 3) 'La demo incluye siete días y cuatro colas'
$all = (Get-ChildItem $folder -File | Get-Content -Raw) -join ''
Assert-That ($all -notmatch 'Ejemplo.pdf|persona|CLIENTE-DEMO|LAB-A|LAB-B|USB001|IP_DEMO|>Red<|Prueba-C|Prueba-D') 'No filtra identificadores de la muestra'
