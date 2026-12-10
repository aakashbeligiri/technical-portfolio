$ErrorActionPreference = 'Stop'
$node = Get-Command node -ErrorAction SilentlyContinue
if ($node) { & $node.Source (Join-Path $PSScriptRoot 'serve.js'); exit }
$python = Get-Command py -ErrorAction SilentlyContinue
if ($python) { & $python.Source -m http.server 8000 --bind 127.0.0.1 --directory $PSScriptRoot; exit }
throw 'Install Node.js or Python, or serve this folder with a static HTTP server.'
