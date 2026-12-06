# Be sure to restart your server when you modify this file.
# Rails 5.2 framework defaults enabled incrementally for Phase 1.

# Make Active Record use stable #cache_key alongside new #cache_version method.
Rails.application.config.active_record.cache_versioning = true

# Use AES-256-GCM authenticated encryption for encrypted cookies.
# Rails 5.2 EncryptedKeyRotatingCookieJar automatically reads legacy Rails 5.1
# AES-256-CBC + HMAC-SHA1 cookies and transparently upgrades them on write.
Rails.application.config.action_dispatch.use_authenticated_cookie_encryption = true

# Use AES-256-GCM authenticated encryption as default cipher for encrypting messages.
Rails.application.config.active_support.use_authenticated_message_encryption = true

# Add default protection from forgery to ActionController::Base instead of in ApplicationController.
Rails.application.config.action_controller.default_protect_from_forgery = true

# Use SHA-1 instead of MD5 to generate non-sensitive digests, such as the ETag header.
Rails.application.config.active_support.use_sha1_digests = true

# Make `form_with` generate id attributes for any generated HTML tags.
Rails.application.config.action_view.form_with_generates_ids = true
