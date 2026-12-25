# Cria a chave que assina o APK do Frames. Rode uma única vez:
#   pwsh -File tool\criar-chave.ps1
# A chave fica fora do projeto e android\key.properties fica fora do git.
# Guarde uma cópia da chave e da senha: sem elas, quem já instalou o app
# não consegue mais atualizar.
$ErrorActionPreference = 'Stop'

$pasta = Join-Path $env:USERPROFILE 'FramesChave'
$chave = Join-Path $pasta 'frames.jks'
$propriedades = Join-Path $PSScriptRoot '..\android\key.properties'
if (Test-Path $chave) { throw "Já existe uma chave em $chave. Não vou substituir." }

$keytool = 'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe'
if (-not (Test-Path $keytool)) { $keytool = 'keytool' }

$senha = Read-Host 'Escolha uma senha (6 ou mais caracteres, sem acentos)' -MaskInput
if ($senha -cne (Read-Host 'Repita a senha' -MaskInput)) { throw 'As senhas não são iguais.' }
if ($senha.Length -lt 6 -or $senha -notmatch '^[\x21-\x7E]+$') {
    throw 'Use 6 ou mais caracteres, sem acentos nem espaços.'
}

New-Item -ItemType Directory -Force $pasta | Out-Null
$env:FRAMES_SENHA = $senha
try {
    & $keytool -genkeypair -keystore $chave -storetype PKCS12 -alias frames `
        -keyalg RSA -keysize 4096 -validity 10000 -dname 'CN=Frames' `
        -storepass:env FRAMES_SENHA -keypass:env FRAMES_SENHA
    if ($LASTEXITCODE -ne 0) { throw 'O keytool falhou.' }
}
finally { Remove-Item Env:FRAMES_SENHA }

$escrita = $senha.Replace('\', '\\')
@(
    "storeFile=$($chave.Replace('\', '/'))"
    "storePassword=$escrita"
    'keyAlias=frames'
    "keyPassword=$escrita"
) | Set-Content -Path $propriedades -Encoding ascii

Write-Host "Chave criada em $chave. Faça uma cópia dela e guarde a senha."
