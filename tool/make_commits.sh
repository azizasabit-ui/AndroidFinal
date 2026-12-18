#!/bin/sh
# Creates a clean, layered commit history from the current files.
# Run from the project root AFTER:  flutter create .   and   dart tool/setup_permissions.dart
#
#   git config user.name  "Your Name"
#   git config user.email "you@example.com"
#   sh tool/make_commits.sh
#
# Commits use YOUR identity and the real current date.
# From now on, commit as you keep working (one commit per feature/fix).
set -e
[ -d .git ] || git init -b main
commit() {
  msg="$1"; shift
  git add -- "$@" 2>/dev/null || true
  if ! git diff --cached --quiet; then git commit -q -m "$msg"; echo "committed: $msg"; fi
}
commit "chore: initialize Flutter project (pubspec, lints, gitignore)" pubspec.yaml analysis_options.yaml .gitignore
commit "feat(models): product, category and garment models with catalog data" lib/models/product.dart lib/data
commit "feat(widgets): vector garment painter, product image, cards and badges" lib/widgets
commit "feat(utils): style scorer, image compression and deep-link parser" lib/utils
commit "feat(bloc): AuthCubit and CartBloc with Equatable states" lib/blocs
commit "feat(providers): settings, favorites and cart facade providers" lib/providers
commit "feat(storage): SharedPreferences local store with JSON (theme, notes, cart, favorites)" lib/storage lib/models/note_item.dart lib/models/diary_entry.dart
commit "feat(services): REST client, camera, gallery and GPS gateways" lib/services
commit "feat(cloud): REST client, models, loading/success/error screens, Hero carousel" lib/cloud
commit "feat(screens): feed, catalog, favorites, profile, builder, vault, diary" lib/screens lib/bloc_shop
commit "feat(app): wire providers, themes and deep-link routes in main.dart" lib/main.dart
commit "test: unit, widget, persistence and overflow tests" test
commit "docs: README with screenshots, setup scripts and platform config" README.md docs tool platform_config run_web.bat run_web.sh
commit "chore(branding): app icon and splash assets" assets
commit "chore(platform): android and ios configuration" android ios web
git log --oneline | cat
