# Be sure to restart your server when you modify this file.

# Exclude raw SCSS sources from Propshaft;
# compiled JS and CSS live in app/assets/builds.
Rails.application.config.assets.excluded_paths << Rails.root.join('app/assets/stylesheets')
