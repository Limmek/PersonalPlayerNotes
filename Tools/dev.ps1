<#
.SYNOPSIS
    Runs the full local dev pipeline: format, lint, unit tests, TOC/changelog
    validation and a local packager dry-run build.

.PARAMETER UpdateLibs
    Force the packager to re-fetch every external (Ace3, LibStub, ...) into
    .release/ even if they were already fetched by a previous run. By default,
    once .release/<addon>/Libs/LibStub/LibStub.lua exists from a prior run,
    the external checkout step is skipped since it's the slowest part of the
    pipeline (an svn checkout per library) and the externals rarely change.
#>
[CmdletBinding()]
param(
    [switch] $UpdateLibs
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $RepoRoot

$CurrentBranch = git branch --show-current
if ($LASTEXITCODE -ne 0) {
    throw 'Unable to determine the current Git branch.'
}
if ($CurrentBranch -ne 'master') {
    throw "Tools/dev.ps1 may only run on 'master'. The 'release' branch is reserved for publishing (current branch: '$CurrentBranch')."
}

# ChangelogManifest.lua is auto-generated (see
# Tools/generate-changelog-manifest.lua) and deliberately excluded here:
# StyLua's AutoPreferDouble quote style can flip to single quotes depending
# on the generated string's contents, which would then fail the generator's
# own --check (it always emits double-quoted output) on the very next run.
$LuaFiles = @(
    'PersonalPlayerNotes.lua'
    'PersonalPlayerNotesConfig.lua'
    'PersonalPlayerNotesUtils.lua'
    'Tests/test_utils.lua'
    'Tests/test_config.lua'
    'Tests/test_main.lua'
    'Tests/support/bootstrap.lua'
    'Locales/enUS.lua'
    'Locales/zhCN.lua'
    'Tools/validate-toc.lua'
    'Tools/generate-changelog-manifest.lua'
)

$TestFiles = @(
    'Tests/test_utils.lua'
    'Tests/test_config.lua'
    'Tests/test_main.lua'
)

function Resolve-CommandPath {
    param(
        [Parameter(Mandatory = $true)]
        [string[]] $Names,

        [string[]] $CandidatePaths = @(),

        [Parameter(Mandatory = $true)]
        [string] $MissingMessage
    )

    foreach ($candidate in $CandidatePaths) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) {
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }

    foreach ($name in $Names) {
        $command = Get-Command $name -ErrorAction SilentlyContinue
        if ($command) {
            if ($command.Path) {
                return $command.Path
            }

            if ($command.Source) {
                return $command.Source
            }

            return $command.Name
        }
    }

    throw $MissingMessage
}

function Invoke-Step {
    param(
        [Parameter(Mandatory = $true)]
        [string] $Name,

        [Parameter(Mandatory = $true)]
        [scriptblock] $Action
    )

    Write-Host ''
    Write-Host "==> $Name"
    & $Action
}

function Invoke-CheckedCommand {
    param(
        [Parameter(Mandatory = $true)]
        [string] $ToolPath,

        [Parameter(Mandatory = $true)]
        [string[]] $Arguments
    )

    & $ToolPath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$ToolPath failed with exit code $LASTEXITCODE."
    }
}

$StyLua = Resolve-CommandPath `
    -Names @('stylua.exe', 'stylua') `
    -CandidatePaths @(
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages\JohnnyMorganz.StyLua_Microsoft.Winget.Source_8wekyb3d8bbwe\stylua.exe')
    ) `
    -MissingMessage @'
StyLua was not found.
Install it with:
  winget install --id JohnnyMorganz.StyLua --version 2.5.2 -e
Or set STYLUA to the full path of the executable.
'@

$Luacheck = Resolve-CommandPath `
    -Names @('luacheck.exe', 'luacheck') `
    -CandidatePaths @(
        (Join-Path $RepoRoot 'Tools\luacheck.exe')
    ) `
    -MissingMessage @'
Luacheck was not found.
Install it or place luacheck.exe on PATH.
If you already have a local luacheck binary, point LUACHECK at it.
'@

$Lua = Resolve-CommandPath `
    -Names @('lua5.1.exe', 'lua5.1', 'lua.exe', 'lua') `
    -CandidatePaths @(
        'C:\Program Files (x86)\Lua\5.1\lua.exe',
        'C:\Program Files\Lua\5.1\lua.exe'
    ) `
    -MissingMessage @'
Lua 5.1 was not found.
Install Lua 5.1 or expose lua5.1/lua on PATH.
'@

Invoke-Step -Name 'Formatting with StyLua' -Action {
    Invoke-CheckedCommand -ToolPath $StyLua -Arguments $LuaFiles
}

Invoke-Step -Name 'Linting with Luacheck' -Action {
    Invoke-CheckedCommand -ToolPath $Luacheck -Arguments @('--no-color', '-q', '.')
}

Invoke-Step -Name 'Running unit tests' -Action {
    foreach ($testFile in $TestFiles) {
        Write-Host "-- $testFile --"
        Invoke-CheckedCommand -ToolPath $Lua -Arguments @($testFile)
    }
}

Invoke-Step -Name 'Validating addon metadata' -Action {
    Invoke-CheckedCommand -ToolPath $Lua -Arguments @('Tools/validate-toc.lua')
}

Invoke-Step -Name 'Checking ChangelogManifest.lua' -Action {
    Invoke-CheckedCommand -ToolPath $Lua -Arguments @('Tools/generate-changelog-manifest.lua', '--check')
}

Invoke-Step -Name 'Building local package' -Action {
    $ReleaseDir = Join-Path $RepoRoot '.release'
    $ReleaseScript = Join-Path $ReleaseDir 'release.sh'

    if (-not (Test-Path -LiteralPath $ReleaseScript)) {
        New-Item -ItemType Directory -Path $ReleaseDir -Force | Out-Null
        $ReleaseUri = 'https://raw.githubusercontent.com/BigWigsMods/packager/v2.5.1/release.sh'
        Write-Host "Fetching release script from $ReleaseUri"
        Invoke-WebRequest -UseBasicParsing -Uri $ReleaseUri -OutFile $ReleaseScript
    }

    $Bash = Resolve-CommandPath `
        -Names @('bash.exe', 'bash') `
        -CandidatePaths @(
            'C:\Program Files\Git\bin\bash.exe',
            'C:\Program Files\Git\usr\bin\bash.exe'
        ) `
        -MissingMessage @'
Bash was not found.
Install Git for Windows or make bash.exe available on PATH.
The local package build uses the BigWigsMods packager release script.
'@

    # A real zip in Git Bash is preferred; 7-Zip is only the fallback when zip is missing.
    & $Bash -c 'command -v zip >/dev/null 2>&1'
    if ($LASTEXITCODE -ne 0) {
        $SevenZip = Resolve-CommandPath `
            -Names @('7z.exe', '7z') `
            -CandidatePaths @(
                'C:\Program Files\7-Zip\7z.exe',
                'C:\Program Files (x86)\7-Zip\7z.exe'
            ) `
            -MissingMessage @'
Neither zip (in Git Bash) nor 7-Zip was found.
Install one of them so the local package build can create zip archives.
'@

        $TempShimDir = Join-Path ([System.IO.Path]::GetTempPath()) 'PersonalPlayerNotes-dev-shims'
        New-Item -ItemType Directory -Path $TempShimDir -Force | Out-Null

        $ZipShimScript = Join-Path $TempShimDir 'zip-shim.sh'
        $zipShimContent = @'
zip() {
    local archive=""
    local -a inputs=()
    local -a excludes=()
    local exclude_mode=0

    while [ $# -gt 0 ]; do
        case "$1" in
            -X|-r|-q)
                ;;
            -x)
                exclude_mode=1
                ;;
            *)
                if [ -z "$archive" ]; then
                    archive="$1"
                elif [ "$exclude_mode" -eq 1 ]; then
                    excludes+=("-x!$1")
                else
                    inputs+=("$1")
                fi
                ;;
        esac
        shift
    done

    if [ -z "$archive" ] || [ ${#inputs[@]} -eq 0 ]; then
        echo 'zip shim expected an archive path and at least one input path.' >&2
        return 1
    fi

    '__SEVENZIP__' a -tzip -mx=9 -r "$archive" "${inputs[@]}" "${excludes[@]}"
}
'@.Replace('__SEVENZIP__', $SevenZip)

        Set-Content -LiteralPath $ZipShimScript -Value $zipShimContent -Encoding ASCII

        $ZipShimBashPath = (Resolve-Path -LiteralPath $ZipShimScript).Path -replace '\\', '/'
        if ($ZipShimBashPath -match '^([A-Za-z]):/(.*)$') {
            $ZipShimBashPath = '/' + $matches[1].ToLower() + '/' + $matches[2]
        }

        $env:BASH_ENV = $ZipShimBashPath
    }

    $Svn = Resolve-CommandPath `
        -Names @('svn.exe', 'svn') `
        -CandidatePaths @(
            'C:\Program Files\SlikSvn\bin\svn.exe',
            'C:\Program Files\Subversion\bin\svn.exe',
            'C:\Program Files (x86)\SlikSvn\bin\svn.exe'
        ) `
        -MissingMessage @'
svn was not found.
Install a Subversion CLI (for example Slik Subversion) so the packager can fetch svn externals.
'@

    $SvnDir = Split-Path -Parent $Svn
    if ($env:PATH -notlike "*$SvnDir*") {
        $env:PATH = "$SvnDir;$env:PATH"
    }

    $GitVersion = git describe --tags --long --always --abbrev=7
    if ($LASTEXITCODE -ne 0) {
        throw 'Unable to determine the local development version.'
    }
    $DevVersion = $GitVersion
    $PackageDir = Join-Path $ReleaseDir 'PersonalPlayerNotes'
    $PackageFileName = "PersonalPlayerNotes-$DevVersion"
    $PackageZip = Join-Path $ReleaseDir "$PackageFileName.zip"
    $LibStubMarker = Join-Path $PackageDir 'Libs\LibStub\LibStub.lua'
    $ReleaseArgs = @($ReleaseScript, '-d', '-p', '0', '-w', '0', '-a', '0', '-m', '.pkgmeta', '-n', $PackageFileName)
    if ((Test-Path -LiteralPath $LibStubMarker) -and -not $UpdateLibs) {
        Write-Host 'Rebuilding package files while preserving cached libraries (use -UpdateLibs to force a re-fetch).'
        Get-ChildItem -LiteralPath $PackageDir -Force |
            Where-Object { $_.Name -ne 'Libs' } |
            Remove-Item -Recurse -Force
        $ReleaseArgs += @('-e', '-o')
    }

    Invoke-CheckedCommand -ToolPath $Bash -Arguments $ReleaseArgs

    if (-not (Test-Path -LiteralPath $PackageZip -PathType Leaf)) {
        throw "The packager did not create the expected development archive: $PackageZip"
    }
    # Windows PowerShell 5.1 needs both: ZipArchiveMode is in the first, ZipFile in the second.
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $Utf8 = New-Object System.Text.UTF8Encoding($false)
    $Archive = [System.IO.Compression.ZipFile]::Open($PackageZip, [System.IO.Compression.ZipArchiveMode]::Update)
    try {
        foreach ($TocFile in Get-ChildItem -LiteralPath $PackageDir -Filter '*.toc' -File) {
            $TocContent = [System.IO.File]::ReadAllText($TocFile.FullName)
            $TocContent = [regex]::Replace($TocContent, '(?m)^## Version:[^\r\n]*', "## Version: $DevVersion")
            $Entry = $Archive.GetEntry("PersonalPlayerNotes/$($TocFile.Name)")
            if (-not $Entry) {
                throw "Generated TOC is missing from the development package: $($TocFile.Name)"
            }
            $Writer = New-Object System.IO.StreamWriter($Entry.Open(), $Utf8)
            try {
                $Writer.BaseStream.SetLength(0)
                $Writer.Write($TocContent)
            } finally {
                $Writer.Dispose()
            }
            [System.IO.File]::WriteAllText($TocFile.FullName, $TocContent, $Utf8)
        }
    } finally {
        $Archive.Dispose()
    }
    Write-Host "Local development version: $DevVersion"
    Write-Host "Local test package: $PackageZip"
}

Write-Host ''
Write-Host 'All local checks completed successfully.'