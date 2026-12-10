param([string]$Dir, [string]$Out, [string]$Pass)
$ErrorActionPreference = 'Stop'
$iter = 150000
$plain = [IO.File]::ReadAllBytes((Join-Path $Dir 'data.json'))
$rng = New-Object Security.Cryptography.RNGCryptoServiceProvider
$salt = New-Object byte[] 16; $rng.GetBytes($salt)
$iv = New-Object byte[] 16; $rng.GetBytes($iv)
$kdf = New-Object Security.Cryptography.Rfc2898DeriveBytes($Pass, $salt, $iter, [Security.Cryptography.HashAlgorithmName]::SHA256)
$key = $kdf.GetBytes(32)
$aes = [Security.Cryptography.Aes]::Create()
$aes.Mode = 'CBC'; $aes.Padding = 'PKCS7'; $aes.Key = $key; $aes.IV = $iv
$ct = $aes.CreateEncryptor().TransformFinalBlock($plain, 0, $plain.Length)
$enc = '{"s":"' + [Convert]::ToBase64String($salt) + '","i":"' + [Convert]::ToBase64String($iv) + '","n":' + $iter + ',"c":"' + [Convert]::ToBase64String($ct) + '"}'
$img = @()
foreach ($k in '2024','2025','2026','login') {
  $b = [IO.File]::ReadAllBytes((Join-Path $Dir "capa-$k.jpg"))
  $img += '"' + $k + '":"data:image/jpeg;base64,' + [Convert]::ToBase64String($b) + '"'
}
$imgJs = '{' + ($img -join ',') + '}'
$tpl = [IO.File]::ReadAllText((Join-Path $Dir 'template.html'), [Text.Encoding]::UTF8)
$html = $tpl.Replace('/*__ENC__*/null', $enc).Replace('/*__IMG__*/null', $imgJs)
$utf8 = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText($Out, $html, $utf8)
[IO.File]::WriteAllText((Join-Path $Dir 'index.html'), $html, $utf8)
"OK {0:N0} KB" -f ((Get-Item -LiteralPath $Out).Length / 1KB)
