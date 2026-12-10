param([string]$Src, [string]$Out)
$ErrorActionPreference = 'Stop'
function Num($s) {
  if ($null -eq $s) { return $null }
  $s = $s.Trim()
  if ($s -match '^-?[\d\.]+(,\d+)?$') { return [double]::Parse(($s -replace '\.','' -replace ',','.'), [Globalization.CultureInfo]::InvariantCulture) }
  return $null
}
function Parse-Report($path) {
  $lines = [IO.File]::ReadAllLines($path, [Text.Encoding]::UTF8)
  $d = [ordered]@{ meta=[ordered]@{}; google=[ordered]@{}; youtube=[ordered]@{}; meta_ads=[ordered]@{}; terms=@(); ads=@() }
  $sec=$null; $tbl=$null
  foreach ($ln0 in $lines) {
    $ln = $ln0.TrimStart([char]0xFEFF)
    if (-not $ln.Trim()) { continue }
    $p = $ln.Split(';')
    if (@('Relatório','Marca','Período','Período de comparação') -contains $p[0]) { $d.meta[$p[0]] = $p[1]; continue }
    if ($ln.StartsWith('Campanha') -and $ln.Contains('Google')) { $sec='google'; $tbl='kpi'; continue }
    if ($ln.Contains('[Youtube]')) { $sec='youtube'; $tbl='kpi'; continue }
    if ($ln.StartsWith('Campanha') -and $ln.Contains('Facebook')) { $sec='meta_ads'; $tbl='kpi'; continue }
    if ($ln.StartsWith('Termos de Pesquisa')) { $tbl='terms'; continue }
    if ($ln.StartsWith('Anúncios com Melhor')) { $tbl='ads'; continue }
    if ($ln -like 'VISÃO GERAL*' -or $ln -like 'Métrica;*' -or $ln -like 'Termos de pesquisa;*' -or $ln -like 'Anúncios;*') { continue }
    if ($tbl -eq 'kpi') {
      $d[$sec][$p[0]] = [ordered]@{ v = (Num $p[1]); chg = $(if ($p.Count -gt 2) { Num $p[2] } else { $null }) }
    } elseif ($tbl -eq 'terms') {
      $d.terms += ,([ordered]@{ t=$p[0]; imp=(Num $p[1]); cli=(Num $p[2]); ctr=(Num $p[3]); conv=(Num $p[4]) })
    } elseif ($tbl -eq 'ads') {
      $n = $p.Count
      $text = ($p[0..($n-4)] -join ';').Trim('"') -replace '""','"'
      $d.ads += ,([ordered]@{ t=$text; imp=(Num $p[$n-3]); reach=(Num $p[$n-2]); cli=(Num $p[$n-1]) })
    }
  }
  return $d
}
$files = [ordered]@{ '2024'='HO_2024_ano.csv'; '2025'='HO_2025_ano.csv'; '2026'='HO_2026_jan-nov.csv' }
$months = 'jan','fev','mar','abr','mai','jun','jul','ago','set','out','nov'
for ($i=0; $i -lt 11; $i++) { $k = '2026-{0:D2}' -f ($i+1); $files[$k] = 'HO_{0}_{1}.csv' -f $k, $months[$i] }
$data = [ordered]@{}
foreach ($k in $files.Keys) { $data[$k] = Parse-Report (Join-Path $Src $files[$k]) }
$json = $data | ConvertTo-Json -Depth 8 -Compress
[IO.File]::WriteAllText($Out, $json, (New-Object Text.UTF8Encoding $false))
foreach ($k in $data.Keys) {
  $d=$data[$k]
  "{0} {1} | cmp {2} | G {3} {4} {5} | Y {6} {7} {8} | M {9} {10} {11} | terms {12} ads {13}" -f $k, $d.meta['Período'], $d.meta['Período de comparação'], $d.google['Impressões'].v, $d.google['Custo (R$)'].v, $d.google['Conversões'].v, $d.youtube['Impressões'].v, $d.youtube['Custo (R$)'].v, $d.youtube['Conversões'].v, $d.meta_ads['Impressões'].v, $d.meta_ads['Valor gasto (R$)'].v, $d.meta_ads['Cliques (todos)'].v, $d.terms.Count, $d.ads.Count
}
$mk = 1..11 | ForEach-Object { '2026-{0:D2}' -f $_ }
foreach ($pair in @(@('google','Impressões'),@('google','Cliques'),@('google','Custo (R$)'),@('google','Conversões'),@('youtube','Impressões'),@('youtube','Cliques'),@('youtube','Custo (R$)'),@('youtube','Conversões'),@('meta_ads','Impressões'),@('meta_ads','Cliques (todos)'),@('meta_ads','Alcance'),@('meta_ads','Valor gasto (R$)'))) {
  $s = 0; foreach ($k in $mk) { $s += $data[$k][$pair[0]][$pair[1]].v }
  "SUM {0} {1}: {2:N2} vs consolidado {3}" -f $pair[0], $pair[1], $s, $data['2026'][$pair[0]][$pair[1]].v
}
