# frozen_string_literal: true

module BulkImports
  # Streams normalized recipes from an importer and persists them for a user.
  class Runner
    IMAGE_ERROR_KEYS = %i[img img_file_size img_content_type img_file_name].freeze
    MAX_FAILED_ITEMS = 25

    def initialize(user:, importer_key:, files:)
      @user = user
      @importer_class = Registry.fetch(importer_key)
      @files = files
    end

    def call
      importer = @importer_class.new(files: @files)
      collections_by_key = preload_collections
      imported_count = 0
      failed_count = 0
      failed_items = []
      collections_created = []
      import_collection_holder = { collection: nil }

      importer.each_recipe do |entry|
        if entry.ok?
          saved, error = persist_recipe(
            entry.recipe,
            collections_by_key,
            collections_created,
            import_collection_holder
          )
          if saved
            imported_count += 1
          else
            failed_count += 1
            record_failure(failed_items, entry.recipe.title, error)
          end
        else
          failed_count += 1
          record_failure(failed_items, entry.source_name, entry.error)
        end
      end

      if imported_count.zero? && import_collection_holder[:collection].present?
        import_collection_holder[:collection].destroy
        import_collection_holder[:collection] = nil
      end

      Result.new(
        importer_key: @importer_class.key,
        importer_label: @importer_class.label,
        imported_count: imported_count,
        failed_count: failed_count,
        failed_items: failed_items,
        collections_created: collections_created,
        import_collection: import_collection_holder[:collection],
        error: nil
      )
    end

    private

    def preload_collections
      @user.collections.each_with_object({}) do |collection, map|
        key = collection.name.to_s.squish.downcase
        map[key] = collection if key.present?
      end
    end

    def ensure_import_collection(collections_by_key, holder)
      return holder[:collection] if holder[:collection].present?

      now = Time.current
      base_name = "#{@importer_class.label} import (#{now.strftime('%b %-d, %Y')})"
      name = base_name
      suffix = 2
      while collections_by_key.key?(name.downcase)
        name = "#{base_name} #{suffix}"
        suffix += 1
      end

      description = "Imported from #{@importer_class.label} on #{now.strftime('%B %-d, %Y')}."
      collection = @user.collections.create!(name: name, description: description)
      collections_by_key[name.downcase] = collection
      holder[:collection] = collection
    end

    def persist_recipe(normalized, collections_by_key, collections_created, import_collection_holder)
      batch_collection = ensure_import_collection(collections_by_key, import_collection_holder)
      category_collection_ids = resolve_collection_ids(
        normalized.collections,
        collections_by_key,
        collections_created
      )
      collection_ids = ([batch_collection.id.to_s] + category_collection_ids).uniq

      attributes = {
        title: normalized.title,
        description: normalized.description,
        ingredients: normalized.ingredients,
        instructions: normalized.instructions,
        notes: normalized.notes,
        source: normalized.source,
        author: normalized.author,
        serves: normalized.serves,
        favorite: normalized.favorite,
        collections: collection_ids
      }
      attributes[:created_at] = normalized.created_at if normalized.created_at.present?
      attributes[:img] = normalized.image.to_attachment_io if normalized.image.present?

      recipe = @user.recipes.new(attributes)
      return [true, nil] if recipe.save

      if image_only_errors?(recipe)
        Rails.logger.warn("[BulkImports::Runner] Skipping invalid image for '#{normalized.title}': #{recipe.errors.full_messages.to_sentence}")
        fallback_recipe = @user.recipes.new(attributes.except(:img))
        return [true, nil] if fallback_recipe.save

        return [false, fallback_recipe.errors.full_messages.to_sentence]
      end

      [false, recipe.errors.full_messages.to_sentence]
    rescue StandardError => e
      Rails.logger.warn("[BulkImports::Runner] Failed to import '#{normalized.title}': #{e.class} #{e.message}")
      [false, e.message]
    end

    def resolve_collection_ids(names, collections_by_key, collections_created)
      Array(names).filter_map do |raw_name|
        cleaned = raw_name.to_s.squish
        next if cleaned.blank?

        key = cleaned.downcase
        collection = collections_by_key[key]
        unless collection
          collection = @user.collections.create!(name: cleaned)
          collections_by_key[key] = collection
          collections_created << collection.name
        end
        collection.id.to_s
      end.uniq
    end

    def image_only_errors?(recipe)
      recipe.errors.attribute_names.present? &&
        (recipe.errors.attribute_names - IMAGE_ERROR_KEYS).empty?
    end

    def record_failure(failed_items, title, error)
      return if failed_items.size >= MAX_FAILED_ITEMS

      failed_items << {
        title: title.presence || 'Untitled recipe',
        error: error.presence || 'Could not import recipe.'
      }
    end
  end
end
