[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$repositoryUrl = 'https://github.com/opencv/opencv.git'
$expectedTag = '4.14.0'
$expectedCommit = '0654a42e19215ef25b1d367d822f3c630447e7c7'
$projectDirectory = Split-Path -Parent $PSScriptRoot
$openCvDirectory = Join-Path $projectDirectory 'scanlibrary\third_party\opencv'
$openCvParentDirectory = Split-Path -Parent $openCvDirectory

function Assert-OpenCvCommit {
    $actualCommit = (& git -C $openCvDirectory rev-parse HEAD).Trim()
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to read the OpenCV checkout at $openCvDirectory."
    }

    if ($actualCommit -eq $expectedCommit) {
        Write-Host "OpenCV $expectedTag is ready at $openCvDirectory ($actualCommit)."
    }
    else {
        throw "OpenCV at $openCvDirectory is $actualCommit; expected $expectedCommit. Move or remove that checkout, then run this script again."
    }
}

if (Test-Path (Join-Path $openCvDirectory '.git')) {
    Assert-OpenCvCommit
}
else {
    if (Test-Path $openCvDirectory) {
        throw "The destination exists but is not a Git checkout: $openCvDirectory. Move or remove it, then run this script again."
    }

    New-Item -ItemType Directory -Force -Path $openCvParentDirectory | Out-Null
    & git clone --branch $expectedTag --depth 1 $repositoryUrl $openCvDirectory
    if ($LASTEXITCODE -ne 0) {
        throw 'Cloning OpenCV failed.'
    }

    Assert-OpenCvCommit
}
