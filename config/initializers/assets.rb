# Be sure to restart your server when you modify this file.

# Exclude raw SCSS sources and the turbolinks gem's Sprockets bundle from Propshaft;
# compiled JS and CSS live in app/assets/builds.
Rails.application.config.assets.excluded_paths << Rails.root.join('app/assets/stylesheets')
if defined?(Turbolinks::Source)
  Rails.application.config.assets.excluded_paths << Pathname.new(Turbolinks::Source.asset_path)
end
