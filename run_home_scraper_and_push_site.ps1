# run_home_scraper_and_push_site.ps1
param([switch]$UpgradeDeps)

$Host.UI.RawUI.WindowTitle = "home-scraper"
Set-Location $PSScriptRoot
New-Item -ItemType Directory -Force -Path "logs" | Out-Null

$pipStamp = "logs\last_pip_upgrade.txt"
if ($UpgradeDeps -or -not (Test-Path $pipStamp) -or ((Get-Date) - (Get-Item $pipStamp).LastWriteTime).TotalDays -ge 30) {
  Write-Host "Updating dependencies..." -ForegroundColor Cyan
  pip install --upgrade -r requirements.txt
  if ($LASTEXITCODE -eq 0) { Get-Date -Format "o" | Set-Content -Path $pipStamp -Encoding UTF8 }
}

# Run unit tests
Write-Host "Running unit tests..." -ForegroundColor Cyan
python -m pytest tests/ --basetemp="$PSScriptRoot\.pytest_tmp" | Tee-Object -FilePath "logs\unit_tests.log"
if ($LASTEXITCODE -ne 0) { throw "Unit tests failed with exit code $LASTEXITCODE" }

# Run pre-commit checks
Write-Host "Running pre-commit checks..." -ForegroundColor Cyan
pre-commit run --all-files

# Fetch latest emails
Write-Host "Fetching latest emails and generating HTML feed..." -ForegroundColor Cyan
python fetch_emails.py

# Parse dataset and generate report
Write-Host "Parsing full HTML dataset to structured TSV..." -ForegroundColor Cyan
python parse_html.py

# Git Operations
Write-Host "Committing and pushing changes..." -ForegroundColor Yellow
git add listings/*.html index.html housing_database.tsv *.md plots/*.png
git commit -m "update site"
git push

Write-Host "Done." -ForegroundColor Green

pause
