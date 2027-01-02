# ──────────────────────────────────────────────────────────────────────────────
# ATENÇÃO PARA IAs E DESENVOLVEDORES / CODING AGENTS & DEVELOPERS NOTE:
#
# CODIFICAÇÃO DO ARQUIVO: UTF-8 com BOM (UTF-8-SIG / UTF-8 with BOM) e fim de linha CRLF.
#
# ESTE ARQUIVO DEVE SER SALVO OBRIGATORIAMENTE EM UTF-8 COM BOM.
# Caso seja salvo em UTF-8 sem BOM, o Windows PowerShell 5.1 irá ler o script em ANSI,
# corrompendo acentuações e emojis/ícones (como ⚠️, 🚀, 📁, 📂, 🔗, 💡, ✅),
# o que gera erros de exibição e sintaxe (ex: "A cadeia de caracteres não tem o terminador").
# TODAS AS IAs DEVEM PRESERVAR O ENCODING UTF-8 COM BOM AO EDITAR ESTE ARQUIVO.
#
# Baseado no montar-projeto.ps1 do adianti-starter:
# https://github.com/bjverde/adianti-starter
# A versão Bash equivalente é o montar-projeto.sh.
# ──────────────────────────────────────────────────────────────────────────────

<#
.SYNOPSIS
    Monta o ambiente do cnpjrfb + CNPJ-full.

.DESCRIPTION
    Sem parâmetro o script não faz nada.
    -Adianti   : baixa o adianti-fork-framework na versão de ADIANTI_VERSAO (montar-projeto.conf)
                 para www\cnpjrfb e acrescenta o DATABASE_SCHEMA no fim do init.php.
    -updateFD5 : baixa a última versão do FormDin5.
    -CnpjFull  : clona ou atualiza o CNPJ-full em www\CNPJ-full, cria o .env e o .htaccess.
    -Tudo      : tudo acima.
    -Url       : opcional, URL do sistema (ex.: http://localhost/cnpjrfb) para conferir
                 HTTP 200 e o .env bloqueado (403 ou 404).

.EXAMPLE
    .\montar-projeto.ps1 -Tudo

.EXAMPLE
    .\montar-projeto.ps1 -Modo zip -Tudo
#>

[CmdletBinding()]
param(
    [ValidateSet('auto', 'clone', 'zip')]
    [Alias('Method')]
    [string]$Modo = 'auto',

    [switch]$Adianti,

    [switch]$updateFD5,

    [switch]$CnpjFull,

    [switch]$Tudo,

    [string]$Url = ''
)

# Força o console a utilizar UTF-8 para exibir acentuação e ícones corretamente
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$ErrorActionPreference = 'Stop'

if ($Tudo) {
    $Adianti = [switch]$true
    $updateFD5 = [switch]$true
    $CnpjFull = [switch]$true
}

# ──────────────────────────────────────────────
# CONFIGURAÇÕES E CONSTANTES
# ──────────────────────────────────────────────
$ProjectRoot = $PSScriptRoot
$WebDir = Join-Path -Path $ProjectRoot -ChildPath 'www\cnpjrfb'
$CnpjFullDir = Join-Path -Path $ProjectRoot -ChildPath 'www\CNPJ-full'
$OldCnpjFullDir = Join-Path -Path $WebDir -ChildPath 'app\CNPJ-full'
$GrafosDir = Join-Path -Path $WebDir -ChildPath 'app\output\grafos'
$TmpDir = Join-Path -Path $ProjectRoot -ChildPath 'tmp'
$ConfFile = Join-Path -Path $ProjectRoot -ChildPath 'montar-projeto.conf'
$MSG_EXEMPLO = ' Uso: .\montar-projeto.ps1 [-Modo auto|clone|zip] [-Adianti] [-updateFD5] [-CnpjFull] [-Tudo] [-Url <url do sistema>]'
$DatabaseSchemaPrefix = "define('DATABASE_SCHEMA'"
# CNPJ de demonstração do banco de teste do CNPJ-full (dados fictícios)
$CnpjTeste = '10000001000190'
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# Ícones via codepoint Unicode (evita erro de parser no PowerShell 5.1 mesmo se o editor remover o BOM)
$IconRocket = [char]::ConvertFromUtf32(0x1F680)
$IconWarn   = "$([char]0x26A0)$([char]0xFE0F)"
$IconCheck  = [char]0x2705
$IconCross  = [char]0x274C
$IconInfo   = "$([char]0x2139)$([char]0xFE0F)"
$IconFolder = [char]::ConvertFromUtf32(0x1F4C1)
$IconOpen   = [char]::ConvertFromUtf32(0x1F4C2)
$IconLink   = [char]::ConvertFromUtf32(0x1F517)
$IconBox    = [char]::ConvertFromUtf32(0x1F4E6)
$IconGear   = "$([char]0x2699)$([char]0xFE0F)"
$IconPage   = [char]::ConvertFromUtf32(0x1F4C4)
$IconSnake  = [char]::ConvertFromUtf32(0x1F40D)
$IconSearch = [char]::ConvertFromUtf32(0x1F50E)
$IconChart  = [char]::ConvertFromUtf32(0x1F4CA)
$IconSync   = [char]::ConvertFromUtf32(0x1F504)
$IconTimer  = "$([char]0x23F1)$([char]0xFE0F)"

# ──────────────────────────────────────────────
# FUNÇÕES AUXILIARES
# ──────────────────────────────────────────────
function Write-Red    { param([string]$msg) Write-Host $msg -ForegroundColor Red }
function Write-Green  { param([string]$msg) Write-Host $msg -ForegroundColor Green }
function Write-Yellow { param([string]$msg) Write-Host $msg -ForegroundColor Yellow }
function Write-Cyan   { param([string]$msg) Write-Host $msg -ForegroundColor Cyan }

function Show-Help {
    Write-Host ''
    Write-Host $MSG_EXEMPLO
    Write-Host ''
    Write-Host ' Sem parâmetro o script não faz nada.'
    Write-Host ''
    Write-Host ' Opções:'
    Write-Host '   -Modo <auto|clone|zip>  Define o modo de obtenção (padrão: auto)'
    Write-Host '   -Adianti                Baixa o adianti-fork-framework na versão de ADIANTI_VERSAO'
    Write-Host '                           (montar-projeto.conf) para www\cnpjrfb'
    Write-Host '   -updateFD5              Baixa a última versão do FormDin5'
    Write-Host '   -CnpjFull               Clona ou atualiza o CNPJ-full em www\CNPJ-full,'
    Write-Host '                           cria o .env e o .htaccess'
    Write-Host '   -Tudo                   Tudo acima (-Adianti -updateFD5 -CnpjFull)'
    Write-Host '   -Url <url>              Opcional: URL do sistema (ex.: http://localhost/cnpjrfb)'
    Write-Host '                           para conferir HTTP 200 e o .env bloqueado (403 ou 404)'
    Write-Host '   Get-Help .\montar-projeto.ps1   Ajuda completa'
}

# No Windows PowerShell 5.1, com $ErrorActionPreference = 'Stop', qualquer texto que um programa
# externo (git, python) escreva no stderr vira erro e encerra o script. Esta função roda o comando
# com 'Continue' e devolve só o código de saída. -Quiet descarta toda a saída do comando.
function Invoke-Native {
    param(
        [Parameter(Mandatory)]
        [scriptblock]$Command,

        [switch]$Quiet
    )

    $PreviousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        if ($Quiet) {
            & $Command *> $null
        } else {
            & $Command | Out-Host
        }
        return $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $PreviousPreference
    }
}

function Read-ConfFile {
    param([Parameter(Mandatory)][string]$Path)

    if (-not [System.IO.File]::Exists($Path)) {
        Write-Red " $IconCross Arquivo de configuração não encontrado: '$Path'."
        exit 1
    }

    $Conf = @{ ADIANTI_VERSAO = ''; DATABASE_SCHEMA = '' }
    foreach ($RawLine in [System.IO.File]::ReadAllLines($Path, [System.Text.Encoding]::UTF8)) {
        $Line = $RawLine.Trim()
        if ([string]::IsNullOrWhiteSpace($Line) -or $Line.StartsWith('#') -or -not $Line.Contains('=')) {
            continue
        }
        $Pos = $Line.IndexOf('=')
        $Key = $Line.Substring(0, $Pos).Trim()
        $Value = $Line.Substring($Pos + 1).Trim()
        if ($Conf.ContainsKey($Key)) {
            $Conf[$Key] = $Value
        }
    }
    return $Conf
}

function Resolve-ExecutionMode {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('auto', 'clone', 'zip')]
        [string]$RequestedMode
    )

    $HasGit = [bool](Get-Command git -ErrorAction SilentlyContinue)

    if ($RequestedMode -eq 'auto') {
        if ($HasGit) {
            return 'clone'
        }
        return 'zip'
    }

    if ($RequestedMode -eq 'clone' -and -not $HasGit) {
        Write-Red " $IconCross Git não encontrado no PATH. Instale o Git ou execute com `"-Modo zip`" (ou `"-Modo auto`")."
        Write-Host $MSG_EXEMPLO
        exit 1
    }

    return $RequestedMode
}

function Convert-GitIgnorePatternToRegex {
    param([string]$Pattern)

    $Anchored = $false
    if ($Pattern.StartsWith('/')) {
        $Anchored = $true
        $Pattern = $Pattern.Substring(1)
    } elseif ($Pattern.Contains('/')) {
        $Anchored = $true
    }

    $DirOnly = $Pattern.EndsWith('/')
    if ($DirOnly) {
        $Pattern = $Pattern.TrimEnd('/')
    }

    $Escaped = [regex]::Escape($Pattern)
    $Escaped = $Escaped -replace '\\\*\\\*\\/', '(.*/)?'
    $Escaped = $Escaped -replace '\\\*\\\*', '.*'
    $Escaped = $Escaped -replace '\\\*', '[^/]*'
    $Escaped = $Escaped -replace '\\\?', '[^/]'

    $Prefix = if ($Anchored) { '^' } else { '(^|.*/)' }
    $Suffix = '(/.*)?$'

    return "$Prefix$Escaped$Suffix"
}

function Get-IgnoredRelativePathsFallback {
    param(
        [Parameter(Mandatory)]
        [string]$TargetDir,

        [Parameter(Mandatory)]
        [string[]]$RelativePaths
    )

    $IgnoredSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $GitIgnorePath = Join-Path -Path $TargetDir -ChildPath '.gitignore'
    if (-not (Test-Path -LiteralPath $GitIgnorePath)) {
        return $IgnoredSet
    }

    $Rules = @()
    foreach ($RawLine in (Get-Content -LiteralPath $GitIgnorePath -Encoding UTF8)) {
        $Line = $RawLine.Trim()
        if ([string]::IsNullOrWhiteSpace($Line) -or $Line.StartsWith('#')) {
            continue
        }
        $Negated = $false
        if ($Line.StartsWith('!')) {
            $Negated = $true
            $Line = $Line.Substring(1)
        }
        $Rules += @{
            Negated = $Negated
            Regex   = (Convert-GitIgnorePatternToRegex -Pattern $Line)
        }
    }

    foreach ($RelPath in $RelativePaths) {
        $IsIgnored = $false
        foreach ($Rule in $Rules) {
            if ($RelPath -match $Rule.Regex) {
                $IsIgnored = -not $Rule.Negated
            }
        }
        if ($IsIgnored) {
            [void]$IgnoredSet.Add($RelPath)
        }
    }

    return $IgnoredSet
}

function Get-IgnoredRelativePaths {
    param(
        [Parameter(Mandatory)]
        [string]$TargetDir,

        [Parameter(Mandatory)]
        [string[]]$RelativePaths
    )

    $IgnoredSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    if ($RelativePaths.Count -eq 0) {
        return $IgnoredSet
    }

    $GitIgnorePath = Join-Path -Path $TargetDir -ChildPath '.gitignore'
    if (-not (Test-Path -LiteralPath $GitIgnorePath)) {
        return $IgnoredSet
    }

    # Sem git, ou fora de um clone do git (projeto baixado em ZIP): leitura própria do .gitignore
    $GitCmd = Get-Command git -ErrorAction SilentlyContinue
    if (-not $GitCmd) {
        return (Get-IgnoredRelativePathsFallback -TargetDir $TargetDir -RelativePaths $RelativePaths)
    }
    $CodigoGit = Invoke-Native -Quiet { git -C $TargetDir rev-parse --is-inside-work-tree }
    if ($CodigoGit -ne 0) {
        return (Get-IgnoredRelativePathsFallback -TargetDir $TargetDir -RelativePaths $RelativePaths)
    }

    $Psi = New-Object System.Diagnostics.ProcessStartInfo
    $Psi.FileName = $GitCmd.Source
    $Psi.Arguments = "-C `"$TargetDir`" check-ignore --no-index --stdin -z"
    $Psi.UseShellExecute = $false
    $Psi.RedirectStandardInput = $true
    $Psi.RedirectStandardOutput = $true
    $Psi.RedirectStandardError = $true
    $Psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $Psi.CreateNoWindow = $true

    $Proc = [System.Diagnostics.Process]::Start($Psi)
    try {
        # Lê stdout e stderr de forma assíncrona antes de escrever no stdin para evitar deadlock no buffer do pipe
        $OutTask = $Proc.StandardOutput.ReadToEndAsync()
        $ErrTask = $Proc.StandardError.ReadToEndAsync()

        $Writer = New-Object System.IO.StreamWriter($Proc.StandardInput.BaseStream, $Utf8NoBom)
        foreach ($RelPath in $RelativePaths) {
            $Writer.Write($RelPath)
            $Writer.Write([char]0)
        }
        $Writer.Flush()
        $Writer.Close()

        $Stdout = $OutTask.GetAwaiter().GetResult()
        $null = $ErrTask.GetAwaiter().GetResult()
        $Proc.WaitForExit()

        # exit 0 = algum caminho ignorado; exit 1 = nenhum caminho ignorado
        if ($Proc.ExitCode -ne 0 -and $Proc.ExitCode -ne 1) {
            return (Get-IgnoredRelativePathsFallback -TargetDir $TargetDir -RelativePaths $RelativePaths)
        }

        foreach ($Entry in ($Stdout -split [char]0)) {
            if (-not [string]::IsNullOrEmpty($Entry)) {
                [void]$IgnoredSet.Add($Entry)
            }
        }
    } finally {
        $Proc.Dispose()
    }

    return $IgnoredSet
}

# Políticas:
#   GitIgnore - atualiza o que está no .gitignore do destino, preserva o resto, copia o que é novo
#   Replace   - apaga o destino e copia tudo
#   Update    - sobrescreve todos os arquivos, sem apagar nada do destino
function Copy-DirectoryContent {
    param(
        [Parameter(Mandatory)]
        [string]$SourceDir,

        [Parameter(Mandatory)]
        [string]$TargetDir,

        [Parameter(Mandatory)]
        [ValidateSet('Replace', 'GitIgnore', 'Update')]
        [string]$UpdatePolicy
    )

    if (-not [System.IO.Directory]::Exists($SourceDir)) {
        throw "Diretório de origem não encontrado: '$SourceDir'."
    }

    if ($UpdatePolicy -eq 'Replace' -and [System.IO.Directory]::Exists($TargetDir)) {
        Write-Yellow "   $IconSync Removendo versão anterior em '$TargetDir'..."
        Remove-Item -LiteralPath $TargetDir -Recurse -Force
    }

    [void][System.IO.Directory]::CreateDirectory($TargetDir)

    $SourceRootNorm = (Resolve-Path -LiteralPath $SourceDir).Path.TrimEnd('\', '/')
    $TargetRootNorm = (Resolve-Path -LiteralPath $TargetDir).Path.TrimEnd('\', '/')
    $PrefixLen = $SourceRootNorm.Length + 1

    # Enumeração rápida via .NET + List (evita concatenação O(N^2) de arrays no PowerShell)
    $AllFiles = New-Object 'System.Collections.Generic.List[string]'
    $RelUnixList = New-Object 'System.Collections.Generic.List[string]'

    foreach ($FullPath in [System.IO.Directory]::EnumerateFiles($SourceRootNorm, '*', [System.IO.SearchOption]::AllDirectories)) {
        $RelWin = $FullPath.Substring($PrefixLen)
        if ($RelWin -eq '.git' -or $RelWin.StartsWith('.git\') -or $RelWin.StartsWith('.git/') -or $RelWin.Contains('\.git\') -or $RelWin.Contains('/.git/')) {
            continue
        }
        [void]$AllFiles.Add($RelWin)
        [void]$RelUnixList.Add(($RelWin -replace '\\', '/'))
    }

    $IgnoredSet = $null
    if ($UpdatePolicy -eq 'GitIgnore') {
        $IgnoredSet = Get-IgnoredRelativePaths -TargetDir $TargetRootNorm -RelativePaths $RelUnixList.ToArray()
    }

    $CreatedDirs = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $CopiedNew = 0
    $UpdatedIgnored = 0
    $Preserved = 0

    for ($i = 0; $i -lt $AllFiles.Count; $i++) {
        $RelWin = $AllFiles[$i]
        $SrcPath = [System.IO.Path]::Combine($SourceRootNorm, $RelWin)
        $DestPath = [System.IO.Path]::Combine($TargetRootNorm, $RelWin)
        $DestDir = [System.IO.Path]::GetDirectoryName($DestPath)

        if ($CreatedDirs.Add($DestDir)) {
            if (-not [System.IO.Directory]::Exists($DestDir)) {
                [void][System.IO.Directory]::CreateDirectory($DestDir)
            }
        }

        $Exists = [System.IO.File]::Exists($DestPath)
        if ($UpdatePolicy -eq 'Replace' -or $UpdatePolicy -eq 'Update') {
            [System.IO.File]::Copy($SrcPath, $DestPath, $true)
            $CopiedNew++
        } elseif (-not $Exists) {
            [System.IO.File]::Copy($SrcPath, $DestPath, $false)
            $CopiedNew++
        } elseif ($IgnoredSet.Contains($RelUnixList[$i])) {
            [System.IO.File]::Copy($SrcPath, $DestPath, $true)
            $UpdatedIgnored++
        } else {
            $Preserved++
        }
    }

    if ($UpdatePolicy -eq 'GitIgnore') {
        Write-Cyan "   $IconChart Novos: $CopiedNew | Atualizados (.gitignore): $UpdatedIgnored | Preservados: $Preserved"
    } else {
        Write-Cyan "   $IconChart Arquivos instalados: $CopiedNew"
    }
}

function Expand-ZipFast {
    param(
        [Parameter(Mandatory)]
        [string]$ZipPath,

        [Parameter(Mandatory)]
        [string]$DestinationPath
    )

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($ZipPath, $DestinationPath)
}

function Remove-PathQuietly {
    param([string]$Path)
    if (-not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)) {
        Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# Baixa um repositório (clone ou ZIP) para uma pasta temporária.
# Retorna @{ Source = pasta de origem (já com o SubPath); Cleanup = pasta a apagar no fim }.
function Get-Repository {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [string]$RepoUrl = '',

        [Parameter(Mandatory)]
        [string]$ZipUrl,

        [string]$SubPath = '',

        [string]$GitRef = '',

        [Parameter(Mandatory)]
        [ValidateSet('clone', 'zip')]
        [string]$ModoEfetivo
    )

    if (-not (Test-Path -LiteralPath $TmpDir)) {
        New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null
    }

    if ($ModoEfetivo -eq 'clone') {
        $TempCloneDir = Join-Path -Path $TmpDir -ChildPath "$Name-clone"
        Remove-PathQuietly -Path $TempCloneDir
        if ([string]::IsNullOrWhiteSpace($GitRef)) {
            Write-Cyan "   $IconLink Clonando '$RepoUrl' (--depth 1) em área temporária..."
            $CodigoClone = Invoke-Native { git clone --quiet --depth 1 --single-branch $RepoUrl $TempCloneDir }
        } else {
            Write-Cyan "   $IconLink Clonando '$RepoUrl' (tag $GitRef, --depth 1) em área temporária..."
            $CodigoClone = Invoke-Native { git -c advice.detachedHead=false clone --quiet --depth 1 --branch $GitRef $RepoUrl $TempCloneDir }
        }
        if ($CodigoClone -ne 0) {
            throw "Falha ao clonar o repositório '$RepoUrl' (código $CodigoClone)."
        }
        $RepoRootDir = $TempCloneDir
        $Cleanup = $TempCloneDir
    } else {
        $ZipPath = Join-Path -Path $TmpDir -ChildPath "$Name.zip"
        $ExtractDir = Join-Path -Path $TmpDir -ChildPath "$Name-extract"
        Remove-PathQuietly -Path $ExtractDir
        Remove-PathQuietly -Path $ZipPath

        # Desativa barra de progresso do PowerShell 5.1 para evitar lentidão no Invoke-WebRequest
        $PreviousProgressPreference = $ProgressPreference
        try {
            $ProgressPreference = 'SilentlyContinue'
            Write-Cyan "   $IconLink Baixando ZIP de '$ZipUrl'..."
            Invoke-WebRequest -Uri $ZipUrl -OutFile $ZipPath -UseBasicParsing
        } finally {
            $ProgressPreference = $PreviousProgressPreference
        }

        Write-Cyan "   $IconBox Descompactando '$ZipPath'..."
        Expand-ZipFast -ZipPath $ZipPath -DestinationPath $ExtractDir
        Remove-PathQuietly -Path $ZipPath

        $ExtractedItems = @(Get-ChildItem -LiteralPath $ExtractDir -Force)
        if ($ExtractedItems.Count -eq 1 -and $ExtractedItems[0].PSIsContainer) {
            $RepoRootDir = $ExtractedItems[0].FullName
        } else {
            $RepoRootDir = $ExtractDir
        }
        $Cleanup = $ExtractDir
    }

    $Source = $RepoRootDir
    if (-not [string]::IsNullOrWhiteSpace($SubPath)) {
        $Source = Join-Path -Path $RepoRootDir -ChildPath $SubPath
    }
    return @{ Source = $Source; Cleanup = $Cleanup }
}

function Get-FirstLineText {
    param([string]$Path)
    if (-not [System.IO.File]::Exists($Path)) {
        return ''
    }
    return [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8).Trim()
}

# ──────────────────────────────────────────────
# ETAPAS
# ──────────────────────────────────────────────
function Invoke-StepAdianti {
    param([string]$ModoEfetivo)

    $Tag = "v$AdiantiVersao"
    $Repo = Get-Repository `
        -Name 'adianti-fork-framework' `
        -RepoUrl 'https://github.com/bjverde/adianti-fork-framework.git' `
        -ZipUrl "https://github.com/bjverde/adianti-fork-framework/archive/refs/tags/$Tag.zip" `
        -SubPath 'framework' `
        -GitRef $Tag `
        -ModoEfetivo $ModoEfetivo
    try {
        Write-Cyan "   $IconOpen Aplicando arquivos em '$WebDir' (política: GitIgnore)..."
        Copy-DirectoryContent -SourceDir $Repo.Source -TargetDir $WebDir -UpdatePolicy 'GitIgnore'
    } finally {
        Remove-PathQuietly -Path $Repo.Cleanup
    }

    $VersionFile = Join-Path -Path $WebDir -ChildPath 'lib\VERSION'
    $VersaoInstalada = Get-FirstLineText -Path $VersionFile
    if ($VersaoInstalada -ne $AdiantiVersao) {
        Write-Red "   $IconCross Versão instalada ('$VersaoInstalada') diferente de ADIANTI_VERSAO ('$AdiantiVersao'). Confira '$VersionFile'."
        exit 1
    }
    Write-Green "   $IconCheck Adianti atualizado para a versão $VersaoInstalada"

    # O init.php vem do framework; o DATABASE_SCHEMA do cnpjrfb é acrescentado no fim.
    $InitFile = Join-Path -Path $WebDir -ChildPath 'init.php'
    $Content = [System.IO.File]::ReadAllText($InitFile, [System.Text.Encoding]::UTF8)
    if ($Content.Contains($DatabaseSchemaPrefix)) {
        Write-Cyan "   $IconInfo  init.php já tem o DATABASE_SCHEMA (mantido como está)."
    } else {
        $Line = "$DatabaseSchemaPrefix,'$DatabaseSchema'); //Informe o nome do esquema com PONTO no final. Exemplo: RFB.`n"
        if ($Content.Length -gt 0 -and -not $Content.EndsWith("`n")) {
            $Line = "`n" + $Line
        }
        [System.IO.File]::AppendAllText($InitFile, $Line, $Utf8NoBom)
        Write-Green "   $IconCheck DATABASE_SCHEMA ('$DatabaseSchema') acrescentado no fim do init.php"
    }
}

function Invoke-StepFormDin5 {
    param([string]$ModoEfetivo)

    $Target = Join-Path -Path $WebDir -ChildPath 'app\lib\widget\FormDin5'
    $Repo = Get-Repository `
        -Name 'formDin5' `
        -RepoUrl 'https://github.com/bjverde/formDin5.git' `
        -ZipUrl 'https://github.com/bjverde/formDin5/archive/HEAD.zip' `
        -SubPath 'FormDin5\lib\widget\FormDin5' `
        -ModoEfetivo $ModoEfetivo
    try {
        Write-Cyan "   $IconOpen Aplicando arquivos em '$Target' (política: Replace)..."
        Copy-DirectoryContent -SourceDir $Repo.Source -TargetDir $Target -UpdatePolicy 'Replace'
    } finally {
        Remove-PathQuietly -Path $Repo.Cleanup
    }

    $HelperFile = Join-Path -Path $Target -ChildPath 'helpers\FormDinHelper.class.php'
    if ([System.IO.File]::Exists($HelperFile)) {
        $Content = [System.IO.File]::ReadAllText($HelperFile, [System.Text.Encoding]::UTF8)
        if ($Content -match "const\s+FORMDIN_VERSION\s*=\s*['""]([^'""]+)['""]") {
            Write-Green "   $IconCheck FormDin5 atualizado para a versão $($Matches[1])"
        }
    }
}

function Invoke-StepCnpjFull {
    param([string]$ModoEfetivo)

    $HasGit = [bool](Get-Command git -ErrorAction SilentlyContinue)
    $ZipUrl = 'https://github.com/bjverde/CNPJ-full/archive/HEAD.zip'

    # Migração do caminho antigo (www\cnpjrfb\app\CNPJ-full -> www\CNPJ-full)
    if ((Test-Path -LiteralPath $OldCnpjFullDir) -and -not (Test-Path -LiteralPath $CnpjFullDir)) {
        Write-Yellow "   $IconSync Migrando CNPJ-full de '$OldCnpjFullDir' para '$CnpjFullDir'..."
        Move-Item -LiteralPath $OldCnpjFullDir -Destination $CnpjFullDir
        Write-Green "   $IconCheck CNPJ-full movido com .env e dados preservados."
        $MigratedEnv = Join-Path -Path $CnpjFullDir -ChildPath '.env'
        if ([System.IO.File]::Exists($MigratedEnv)) {
            $EnvDbMigrado = Get-EnvValue -Path $MigratedEnv -Key 'CNPJ_DB_ARQUIVO'
            if ($EnvDbMigrado.StartsWith('../') -or $EnvDbMigrado.StartsWith('..\')) {
                Write-Yellow "   $IconWarn  CNPJ_DB_ARQUIVO='$EnvDbMigrado' no .env é um caminho relativo que começa com ../."
                Write-Yellow "      Revise-o em '$MigratedEnv' (ex.: ../cnpjrfb/app/database/cnpjrfb.db)."
            }
        }
    } elseif ((Test-Path -LiteralPath $OldCnpjFullDir) -and (Test-Path -LiteralPath $CnpjFullDir)) {
        Write-Yellow "   $IconWarn  A pasta antiga '$OldCnpjFullDir' e a nova '$CnpjFullDir' existem."
        Write-Yellow "      Nada foi movido nem apagado; o script usará a nova ('$CnpjFullDir')."
    }

    if (Test-Path -LiteralPath (Join-Path -Path $CnpjFullDir -ChildPath '.git')) {
        if ($HasGit) {
            Write-Cyan "   $IconSync Atualizando o CNPJ-full (git pull --ff-only)..."
            $CodigoPull = Invoke-Native { git -C $CnpjFullDir pull --ff-only --quiet }
            if ($CodigoPull -ne 0) {
                Write-Yellow "   $IconWarn  Não foi possível atualizar o CNPJ-full (alterações locais?). Seguindo com a versão atual."
            }
        } else {
            Write-Yellow "   $IconWarn  Git não encontrado: o CNPJ-full não foi atualizado."
        }
    } elseif ((Test-Path -LiteralPath $CnpjFullDir) -and $ModoEfetivo -ne 'zip') {
        Write-Yellow "   $IconWarn  '$CnpjFullDir' existe e não é um clone do git: não foi atualizado."
        Write-Yellow "      Para atualizar, rode com '-Modo zip' ou troque a pasta por um 'git clone'."
    } elseif ($ModoEfetivo -eq 'clone') {
        Write-Cyan "   $IconLink Clonando 'https://github.com/bjverde/CNPJ-full.git' em '$CnpjFullDir'..."
        $CodigoClone = Invoke-Native { git clone --quiet https://github.com/bjverde/CNPJ-full.git $CnpjFullDir }
        if ($CodigoClone -ne 0) {
            throw "Falha ao clonar o CNPJ-full (código $CodigoClone)."
        }
    } else {
        $Repo = Get-Repository -Name 'CNPJ-full' -ZipUrl $ZipUrl -ModoEfetivo 'zip'
        try {
            Write-Cyan "   $IconOpen Copiando o CNPJ-full para '$CnpjFullDir' (o .env e os dados são mantidos)..."
            Copy-DirectoryContent -SourceDir $Repo.Source -TargetDir $CnpjFullDir -UpdatePolicy 'Update'
        } finally {
            Remove-PathQuietly -Path $Repo.Cleanup
        }
    }

    $EnvFile = Join-Path -Path $CnpjFullDir -ChildPath '.env'
    if ([System.IO.File]::Exists($EnvFile)) {
        Write-Cyan "   $IconInfo  .env do CNPJ-full já existe (mantido como está)."
    } else {
        # Cópia byte a byte: mantém UTF-8 sem BOM e LF, para funcionar também em Linux
        [System.IO.File]::Copy((Join-Path -Path $CnpjFullDir -ChildPath '.env.example'), $EnvFile)
        Write-Green "   $IconCheck .env criado a partir do .env.example (banco de teste, dados fictícios)."
    }

    $HtaccessFile = Join-Path -Path $CnpjFullDir -ChildPath '.htaccess'
    if (-not [System.IO.File]::Exists($HtaccessFile)) {
        [System.IO.File]::WriteAllText($HtaccessFile, "Require all denied`n", $Utf8NoBom)
        Write-Green "   $IconCheck .htaccess criado: o Apache não serve nada da pasta do CNPJ-full."
    }

    [void][System.IO.Directory]::CreateDirectory($GrafosDir)
    Write-Green "   $IconCheck CNPJ-full pronto em '$CnpjFullDir'"
}

# ──────────────────────────────────────────────
# VALIDAÇÃO FINAL
# ──────────────────────────────────────────────
$script:ValidOk = 0
$script:ValidFail = 0
$script:ValidWarn = 0
function Set-CheckOk   { param([string]$msg) Write-Green  "   $IconCheck $msg"; $script:ValidOk++ }
function Set-CheckFail { param([string]$msg) Write-Red    "   $IconCross $msg"; $script:ValidFail++ }
function Set-CheckWarn { param([string]$msg) Write-Yellow "   $IconWarn  $msg"; $script:ValidWarn++ }

function Find-Python {
    foreach ($Candidate in @('python', 'python3', 'py')) {
        $Cmd = Get-Command $Candidate -ErrorAction SilentlyContinue
        if (-not $Cmd) {
            continue
        }
        $CodigoPython = Invoke-Native -Quiet { & $Candidate -c 'import sys; sys.exit(0 if sys.version_info >= (3, 13) else 1)' }
        if ($CodigoPython -eq 0) {
            return $Candidate
        }
    }
    return $null
}

function Get-EnvValue {
    param([string]$Path, [string]$Key)
    $Value = ''
    if (-not [System.IO.File]::Exists($Path)) {
        return $Value
    }
    foreach ($RawLine in [System.IO.File]::ReadAllLines($Path, [System.Text.Encoding]::UTF8)) {
        $Line = $RawLine.Trim()
        if ($Line.StartsWith("$Key=")) {
            $Value = $Line.Substring($Key.Length + 1).Trim().Trim('"').Trim("'")
        }
    }
    return $Value
}

function Get-HttpStatus {
    param([string]$Address)
    try {
        $Response = Invoke-WebRequest -Uri $Address -UseBasicParsing -Method Get -MaximumRedirection 5
        return [int]$Response.StatusCode
    } catch {
        if ($_.Exception.Response) {
            return [int]$_.Exception.Response.StatusCode
        }
        return 0
    }
}

function Invoke-Validation {
    if ($Adianti) {
        $VersaoInstalada = Get-FirstLineText -Path (Join-Path -Path $WebDir -ChildPath 'lib\VERSION')
        if ($VersaoInstalada -eq $AdiantiVersao) {
            Set-CheckOk "Adianti $VersaoInstalada (lib\VERSION igual a ADIANTI_VERSAO)"
        } else {
            Set-CheckFail "lib\VERSION ('$VersaoInstalada') diferente de ADIANTI_VERSAO ('$AdiantiVersao')"
        }

        $InitContent = [System.IO.File]::ReadAllText((Join-Path -Path $WebDir -ChildPath 'init.php'), [System.Text.Encoding]::UTF8)
        $TotalSchema = ([regex]::Matches($InitContent, [regex]::Escape($DatabaseSchemaPrefix))).Count
        if ($TotalSchema -eq 1) {
            Set-CheckOk 'init.php com uma linha de DATABASE_SCHEMA'
        } else {
            Set-CheckFail "init.php com $TotalSchema linhas de DATABASE_SCHEMA (esperado: 1)"
        }
    }

    if ($CnpjFull) {
        if ([System.IO.File]::Exists((Join-Path -Path $CnpjFullDir -ChildPath 'cnpj_full\consulta.py'))) { Set-CheckOk 'CNPJ-full em www\CNPJ-full' } else { Set-CheckFail "CNPJ-full não encontrado em '$CnpjFullDir'" }
        $EnvFile = Join-Path -Path $CnpjFullDir -ChildPath '.env'
        if ([System.IO.File]::Exists($EnvFile)) { Set-CheckOk '.env do CNPJ-full' } else { Set-CheckFail ".env não encontrado em '$CnpjFullDir'" }
        if ([System.IO.File]::Exists((Join-Path -Path $CnpjFullDir -ChildPath '.htaccess'))) { Set-CheckOk '.htaccess do CNPJ-full' } else { Set-CheckFail ".htaccess não encontrado em '$CnpjFullDir'" }

        # Banco SQLite das consultas e do grafo (padrão: banco de teste)
        $ArquivoDb = Get-EnvValue -Path $EnvFile -Key 'CNPJ_DB_ARQUIVO'
        if ([string]::IsNullOrWhiteSpace($ArquivoDb)) {
            $ArquivoDb = 'dados/teste/cnpj_teste.db'
        }
        $CaminhoDb = $ArquivoDb
        if (-not [System.IO.Path]::IsPathRooted($ArquivoDb)) {
            $CaminhoDb = Join-Path -Path $CnpjFullDir -ChildPath $ArquivoDb
        }
        if ([System.IO.File]::Exists($CaminhoDb)) {
            Set-CheckOk "Banco SQLite do .env encontrado ($ArquivoDb)"
        } else {
            Set-CheckFail "Banco SQLite do .env não encontrado: '$CaminhoDb' (CNPJ_DB_ARQUIVO)"
        }

        $PythonCmd = Find-Python
        if ($PythonCmd) {
            $PyVersion = & $PythonCmd -c 'import platform; print(platform.python_version())'
            Set-CheckOk "Python $PyVersion ($PythonCmd)"
            $CodigoImport = Invoke-Native -Quiet { & $PythonCmd -c 'import pandas, numpy, numexpr, networkx, dotenv, psycopg' }
            if ($CodigoImport -eq 0) {
                Set-CheckOk 'Bibliotecas do requirements.txt do CNPJ-full'
                $SaidaTeste = Join-Path -Path $TmpDir -ChildPath 'validacao-grafo'
                Remove-PathQuietly -Path $SaidaTeste
                [void][System.IO.Directory]::CreateDirectory($TmpDir)
                Push-Location -LiteralPath $CnpjFullDir
                try {
                    $CodigoGrafo = Invoke-Native -Quiet { & $PythonCmd 'cnpj_full/consulta.py' 'cnpj' $CnpjTeste $SaidaTeste '--nivel' '1' '--viz' }
                } finally {
                    Pop-Location
                }
                if ($CodigoGrafo -eq 0 -and [System.IO.File]::Exists((Join-Path -Path $SaidaTeste -ChildPath 'grafo.html'))) {
                    Set-CheckOk "Grafo do CNPJ de teste $CnpjTeste gerado"
                } else {
                    Set-CheckWarn "Não foi possível gerar o grafo do CNPJ de teste $CnpjTeste (o .env aponta para outro banco?)"
                }
                Remove-PathQuietly -Path $SaidaTeste
            } else {
                Set-CheckFail "Faltam bibliotecas do CNPJ-full. Instale com: $PythonCmd -m pip install -r www\CNPJ-full\requirements.txt"
            }
        } else {
            Set-CheckFail 'Python 3.13 ou superior não encontrado (python, python3 ou py no PATH)'
        }
    }

    if (-not [string]::IsNullOrWhiteSpace($Url)) {
        $Base = $Url.TrimEnd('/')
        $Code = Get-HttpStatus -Address "$Base/"
        if ($Code -eq 200) { Set-CheckOk "Sistema responde HTTP 200 em $Base/" } else { Set-CheckFail "Sistema respondeu HTTP $Code em $Base/ (esperado: 200)" }
        $SepIdx = $Base.IndexOf('://')
        $LastSlash = $Base.LastIndexOf('/')
        if ($SepIdx -ge 0 -and $LastSlash -gt ($SepIdx + 2)) {
            $BasePai = $Base.Substring(0, $LastSlash)
            $UrlEnv = "$BasePai/CNPJ-full/.env"
        } else {
            $UrlEnv = "$Base/CNPJ-full/.env"
        }
        $Code = Get-HttpStatus -Address $UrlEnv
        if ($Code -eq 403 -or $Code -eq 404) {
            Set-CheckOk ".env do CNPJ-full protegido (HTTP $Code em $UrlEnv)"
        } else {
            Set-CheckFail ".env do CNPJ-full respondeu HTTP $Code em $UrlEnv (esperado: 403 ou 404)"
        }
    }
}

# ──────────────────────────────────────────────
# CONFIGURAÇÃO (montar-projeto.conf)
# ──────────────────────────────────────────────
$Conf = Read-ConfFile -Path $ConfFile
$AdiantiVersao = $Conf['ADIANTI_VERSAO']
$DatabaseSchema = $Conf['DATABASE_SCHEMA']

if ($Adianti -and [string]::IsNullOrWhiteSpace($AdiantiVersao)) {
    Write-Red " $IconCross ADIANTI_VERSAO não informada em '$ConfFile'."
    exit 1
}
if ($DatabaseSchema -notmatch '^[A-Za-z0-9_.]*$') {
    Write-Red " $IconCross DATABASE_SCHEMA inválido em '$ConfFile': use só letras, números, _ e o ponto final."
    exit 1
}

# ──────────────────────────────────────────────
# INÍCIO / APRESENTAÇÃO
# ──────────────────────────────────────────────
$Etapas = @()
if ($Adianti) { $Etapas += 'adianti' }
if ($updateFD5) { $Etapas += 'formdin5' }
if ($CnpjFull) { $Etapas += 'cnpjfull' }

$TIME_INICIO = Get-Date

Write-Host ''
Write-Green " $IconRocket Monta o ambiente do cnpjrfb + CNPJ-full"
Write-Host ''
if ($Etapas.Count -eq 0) {
    Write-Yellow " $IconWarn  Nenhuma ação selecionada. Informe ao menos um parâmetro (ou -Tudo)."
    Show-Help
    Write-Host ''
    exit 0
}

$ModoEfetivo = Resolve-ExecutionMode -RequestedMode $Modo

Write-Yellow " $IconWarn  Aviso Inicial:"
if ($Adianti) {
    Write-Yellow '    • Em www\cnpjrfb, arquivos listados no www\cnpjrfb\.gitignore (framework) serão atualizados;'
    Write-Yellow '      arquivos fora do .gitignore (código do cnpjrfb) serão preservados.'
}
if ($updateFD5) {
    Write-Yellow '    • A pasta www\cnpjrfb\app\lib\widget\FormDin5\ será apagada e atualizada com a versão mais recente.'
}
if ($CnpjFull) {
    Write-Yellow '    • O CNPJ-full em www\CNPJ-full será clonado ou atualizado; o .env e os dados são mantidos.'
}
Write-Host ''
Write-Yellow " $IconFolder Pasta Raiz                  : $ProjectRoot"
Write-Yellow " $IconGear  Modo (-Modo)                : $Modo (efetivo: $ModoEfetivo)"
Write-Yellow " $IconPage Configuração                : $ConfFile"
if ($Adianti) {
    Write-Yellow " $IconBox Adianti (-Adianti)          : adianti-fork-framework $AdiantiVersao"
    Write-Yellow " $IconBox DATABASE_SCHEMA             : '$DatabaseSchema'"
} else {
    Write-Yellow " $IconBox Adianti (-Adianti)          : Não"
}
if ($updateFD5) {
    Write-Yellow " $IconBox FormDin5 (-updateFD5)       : Sim (última versão)"
} else {
    Write-Yellow " $IconBox FormDin5 (-updateFD5)       : Não"
}
if ($CnpjFull) {
    Write-Yellow " $IconSnake CNPJ-full (-CnpjFull)       : Sim"
} else {
    Write-Yellow " $IconSnake CNPJ-full (-CnpjFull)       : Não"
}
Write-Yellow " $IconBox Etapas a executar           : $($Etapas.Count)"
Write-Host ''

# ──────────────────────────────────────────────
# EXECUÇÃO DAS ETAPAS
# ──────────────────────────────────────────────
$TotalSteps = $Etapas.Count
for ($i = 0; $i -lt $TotalSteps; $i++) {
    $Step = $i + 1
    switch ($Etapas[$i]) {
        'adianti' {
            Write-Green " Etapa $Step/$TotalSteps - Montando: adianti-fork-framework $AdiantiVersao"
            Invoke-StepAdianti -ModoEfetivo $ModoEfetivo
        }
        'formdin5' {
            Write-Green " Etapa $Step/$TotalSteps - Montando: FormDin5"
            Invoke-StepFormDin5 -ModoEfetivo $ModoEfetivo
        }
        'cnpjfull' {
            Write-Green " Etapa $Step/$TotalSteps - Montando: CNPJ-full"
            Invoke-StepCnpjFull -ModoEfetivo $ModoEfetivo
        }
    }
    Write-Host ''
}

Write-Green " $IconSearch Validação"
Invoke-Validation
Write-Host ''
Write-Cyan " $IconChart Validação: $($script:ValidOk) ok | $($script:ValidWarn) aviso(s) | $($script:ValidFail) falha(s)"

# ──────────────────────────────────────────────
# FIM
# ──────────────────────────────────────────────
$TIME_FIM = Get-Date
$TEMPO = [int]($TIME_FIM - $TIME_INICIO).TotalSeconds
Write-Yellow " $IconTimer  O script levou $TEMPO segundos para executar."
if ($script:ValidFail -gt 0) {
    Write-Red " $IconCross Finalizado com falhas. Veja os itens acima."
    Write-Host ''
    exit 1
}
Write-Green " $IconCheck Finalizado !!"
Write-Host ''
