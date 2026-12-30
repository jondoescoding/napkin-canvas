#Requires -Version 5.1
$ErrorActionPreference = 'Stop'

# Load just the helper so the installer never touches the real Start Menu or PATH.
$installer = Get-Command (Join-Path $PSScriptRoot '..\install.ps1')
$helper = $installer.ScriptBlock.Ast.Find({
    param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'New-StartMenuShortcut'
}, $true).Body.GetScriptBlock()

$dir = Join-Path ([IO.Path]::GetTempPath()) ("napkin-shortcut-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir | Out-Null
try {
    $shell = New-Object -ComObject WScript.Shell
    $legacy = Join-Path $dir 'Napkin.lnk'
    $other = Join-Path $env:SystemRoot 'System32\notepad.exe'
    $link = $shell.CreateShortcut($legacy)
    $link.TargetPath = $other
    $link.Save()
    $target = Join-Path $dir 'Napkin Canvas.exe'
    $path = & $helper $target $dir
    if ($shell.CreateShortcut($legacy).TargetPath -ne $other) { throw 'Changed Napkin.lnk' }
    if ($shell.CreateShortcut($path).TargetPath -ne $target) { throw 'Missing Napkin Canvas shortcut' }
    $link = $shell.CreateShortcut($path)
    $link.TargetPath = $other
    $link.Save()
    $null = & $helper $target $dir
    if ($shell.CreateShortcut($path).TargetPath -ne $other) { throw 'Replaced another application shortcut' }
} finally {
    Remove-Item -LiteralPath $dir -Force -Recurse
}
