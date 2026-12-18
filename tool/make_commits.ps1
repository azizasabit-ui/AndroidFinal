# Creates a clean, layered commit history from the current files (Windows PowerShell).
# Run from the project root AFTER:  flutter create .   and   dart tool/setup_permissions.dart
#
#   git config user.name  "Your Name"
#   git config user.email "you@example.com"
#   powershell -ExecutionPolicy Bypass -File tool/make_commits.ps1
#
# Commits use YOUR identity and the real current date.
# From now on, commit as you keep working (one commit per feature/fix).
$ErrorActionPreference = "Continue"
if (-not (Test-Path .git)) { git init -b main }

function Commit-Step([string]$msg, [string[]]$paths) {
  $existing = $paths | Where-Object { Test-Path $_ }
  if ($existing) { git add -- $existing 2>$null }
  git diff --cached --quiet
  if ($LASTEXITCODE -ne 0) { git commit -q -m $msg; Write-Host "committed: $msg" }
}

Commit-Step "chore: initialize Flutter project (pubspec, lints, gitignore)" @("pubspec.yaml","analysis_options.yaml",".gitignore")
Commit-Step "feat(models): product, category and garment models with catalog data" @("lib/models/product.dart","lib/data")
Commit-Step "feat(widgets): vector garment painter, product image, cards and badges" @("lib/widgets")
Commit-Step "feat(utils): style scorer, image compression and deep-link parser" @("lib/utils")
Commit-Step "feat(bloc): AuthCubit and CartBloc with Equatable states" @("lib/blocs")
Commit-Step "feat(providers): settings, favorites and cart facade providers" @("lib/providers")
Commit-Step "feat(storage): SharedPreferences local store with JSON (theme, notes, cart, favorites)" @("lib/storage","lib/models/note_item.dart","lib/models/diary_entry.dart")
Commit-Step "feat(services): REST client, camera, gallery and GPS gateways" @("lib/services")
Commit-Step "feat(cloud): REST client, models, loading/success/error screens, Hero carousel" @("lib/cloud")
Commit-Step "feat(screens): feed, catalog, favorites, profile, builder, vault, diary" @("lib/screens","lib/bloc_shop")
Commit-Step "feat(app): wire providers, themes and deep-link routes in main.dart" @("lib/main.dart")
Commit-Step "test: unit, widget, persistence and overflow tests" @("test")
Commit-Step "docs: README with screenshots, setup scripts and platform config" @("README.md","docs","tool","platform_config","run_web.bat","run_web.sh")
Commit-Step "chore(branding): app icon and splash assets" @("assets")
Commit-Step "chore(platform): android and ios configuration" @("android","ios","web")
git log --oneline
