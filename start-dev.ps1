# GlassFlow MES - Iniciar entorno de desarrollo
$Root = $PSScriptRoot

Write-Host "=== GlassFlow MES ===" -ForegroundColor Cyan

# Backend
$Backend = Join-Path $Root "backend"
Set-Location $Backend
if (-not (Test-Path "venv")) {
    Write-Host "Creando venv..." -ForegroundColor Yellow
    py -3 -m venv venv
}
& .\venv\Scripts\pip install -r requirements.txt -q
Write-Host "Iniciando API en http://127.0.0.1:8000 (Swagger: /docs)" -ForegroundColor Green
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$Backend'; .\venv\Scripts\activate; uvicorn main:app --reload --host 127.0.0.1 --port 8000"

# Frontend
$Frontend = Join-Path $Root "frontend"
Set-Location $Frontend
if (-not (Test-Path "node_modules")) {
    Write-Host "Instalando dependencias npm..." -ForegroundColor Yellow
    npm install
}
Write-Host "Iniciando Angular en http://localhost:4200" -ForegroundColor Green
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$Frontend'; npx ng serve --port 4201 --host 127.0.0.1"

Write-Host "`nListo. Abre:" -ForegroundColor Cyan
Write-Host "  Frontend: http://localhost:4201"
Write-Host "  API Docs: http://127.0.0.1:8000/docs"
Write-Host "  Login: admin / Admin123!"
