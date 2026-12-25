param(
    [switch]$Chrome
)

# Inicia o preview Flutter Web local usando dart_defines.local.json (fora do Git)
$ErrorActionPreference = 'Stop'

$flutter = 'C:\Users\ext_wpereira\flutter\bin\flutter.bat'
$defines = Join-Path $PSScriptRoot 'dart_defines.local.json'

if (-not (Test-Path $defines)) {
    Write-Host 'ERRO: dart_defines.local.json nao encontrado.' -ForegroundColor Red
    Write-Host 'Copie dart_defines.example.json para dart_defines.local.json e preencha SUPABASE_ANON_KEY.' -ForegroundColor Yellow
    exit 1
}

try {
    $definesJson = Get-Content -LiteralPath $defines -Raw -Encoding UTF8 | ConvertFrom-Json
    $anonKey = [string]$definesJson.SUPABASE_ANON_KEY
} catch {
    Write-Host 'ERRO: dart_defines.local.json nao e um JSON valido.' -ForegroundColor Red
    exit 1
}
if ([string]::IsNullOrWhiteSpace($anonKey) -or $anonKey.Length -lt 20) {
    Write-Host 'ERRO: SUPABASE_ANON_KEY vazia ou curta demais em dart_defines.local.json.' -ForegroundColor Red
    Write-Host 'Preencha a chave publica do Supabase Estudos nesse arquivo local, fora do Git.' -ForegroundColor Yellow
    exit 1
}
$anonKey = $null
$definesJson = $null
Write-Host 'Chave publica do Supabase Estudos carregada de dart_defines.local.json. Login liberado no preview.'

if ($Chrome) {
    & $flutter run -d chrome --web-port 8080 --web-hostname 127.0.0.1 --dart-define-from-file=$defines
} else {
    & $flutter run -d web-server --web-port 8080 --web-hostname 127.0.0.1 --dart-define-from-file=$defines
}
