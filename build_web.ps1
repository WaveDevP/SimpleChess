# Exports the Web build to build\web and copies the Stockfish.js files next to index.html.
# Requires the Godot 4.7.2 web export templates (Editor > Manage Export Templates).
param(
	[string]$Godot = "D:\Downloads\Godot Projects\Godot_v4.7.2-stable_win64_console.exe"
)
$root = $PSScriptRoot
New-Item -ItemType Directory -Force "$root\build\web" | Out-Null
& $Godot --headless --path $root --export-release "Web" "$root\build\web\index.html"
if ($LASTEXITCODE -ne 0) { throw "Godot export failed" }
Copy-Item "$root\web\stockfish-19-lite-single.js", "$root\web\stockfish-19-lite-single.wasm" "$root\build\web\" -Force
Write-Host "Done. Serve it with: python -m http.server 8000 --directory build\web"
