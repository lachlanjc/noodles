# frozen_string_literal: true

require 'base64'
require 'json'
require 'open3'
require 'stringio'
require 'tempfile'
require 'zip'

module BulkImports
  # Imports recipes from Mela (.melarecipe JSON files and .melarecipes ZIP archives).
  class MelaImporter < BaseImporter
    APPLE_EPOCH_OFFSET = 978_307_200
    MAX_ENTRY_BYTES = 50.megabytes
    MIME_EXTENSIONS = {
      'image/jpeg' => 'jpg',
      'image/png' => 'png',
      'image/gif' => 'gif',
      'image/webp' => 'webp',
      'image/heic' => 'heic',
      'image/heif' => 'heif'
    }.freeze

    def self.key
      'mela'
    end

    def self.label
      'Mela'
    end

    def self.description
      'Import from a .melarecipe file or .melarecipes archive.'
    end

    def self.accepted_extensions
      %w[.melarecipe .melarecipes]
    end

    def each_recipe(&block)
      return enum_for(:each_recipe) unless block

      files.each do |file|
        ext = File.extname(file[:filename]).downcase
        ext = File.extname(file[:path]).downcase if ext.blank?

        case ext
        when '.melarecipe'
          import_single_file(file[:path], file[:filename], &block)
        when '.melarecipes'
          import_archive(file[:path], file[:filename], &block)
        else
          yield Entry.failure("Unsupported file type (#{file[:filename]}).", source_name: file[:filename])
        end
      end
    end

    private

    def import_single_file(path, filename)
      raw = File.read(path, encoding: 'UTF-8')
      yield parse_recipe_json(raw, source_name: filename)
    rescue StandardError => e
      yield Entry.failure("Could not read #{filename}: #{e.message}", source_name: filename)
    end

    def import_archive(path, filename)
      Zip::File.open(path) do |zip_file|
        zip_file.each do |entry|
          next unless entry.file?
          next if entry.name.start_with?('__MACOSX/') || File.basename(entry.name).start_with?('.')
          next unless File.extname(entry.name).downcase == '.melarecipe'

          entry_name = File.basename(entry.name)
          if entry.size > MAX_ENTRY_BYTES
            yield Entry.failure("Recipe file exceeds maximum size (#{entry_name}).", source_name: entry_name)
            next
          end

          raw = entry.get_input_stream.read.force_encoding('UTF-8')
          yield parse_recipe_json(raw, source_name: entry_name)
        end
      end
    rescue Zip::Error
      yield Entry.failure("Could not read Mela archive (#{filename}).", source_name: filename)
    end

    def parse_recipe_json(raw, source_name:)
      data = JSON.parse(raw)
      unless data.is_a?(Hash)
        return Entry.failure('Invalid Mela recipe format.', source_name: source_name)
      end

      title = extract_title(data['title'], source_name)
      recipe = NormalizedRecipe.build(
        title: title,
        description: data['text'].to_s.strip.presence,
        ingredients: format_ingredients(data['ingredients']),
        instructions: format_instructions(data['instructions']),
        notes: format_notes(data),
        source: data['link'].to_s.strip.presence,
        author: nil,
        serves: data['yield'].to_s.squish.presence,
        favorite: ActiveModel::Type::Boolean.new.cast(data['favorite']) == true,
        collections: extract_collections(data['categories']),
        image: extract_image(data['images'], title),
        created_at: extract_created_at(data['date'])
      )

      Entry.success(recipe, source_name: title)
    rescue JSON::ParserError
      Entry.failure('Invalid JSON in Mela recipe.', source_name: source_name)
    rescue StandardError => e
      Entry.failure(e.message, source_name: source_name)
    end

    def extract_title(raw_title, source_name)
      cleaned = raw_title.to_s.squish
      if cleaned.blank?
        stem = File.basename(source_name.to_s, File.extname(source_name.to_s))
        cleaned = stem.sub(/\A\d+-/, '').squish
      end
      (cleaned.presence || 'Untitled recipe').truncate(254)
    end

    def format_ingredients(raw_ingredients)
      return nil if raw_ingredients.blank?

      lines = raw_ingredients.to_s.gsub(/\r\n?/, "\n").split("\n").filter_map do |line|
        stripped = line.strip
        next if stripped.blank?

        if stripped.start_with?('#')
          heading = stripped.sub(/\A#+\s*/, '').squish
          heading.present? ? "# #{heading}" : nil
        else
          cleaned = stripped.sub(/\A[-•]\s+/, '').strip
          cleaned.presence
        end
      end

      lines.join("\n").presence
    end

    def format_instructions(raw_instructions)
      return nil if raw_instructions.blank?

      step_number = 0
      lines = raw_instructions.to_s.gsub(/\r\n?/, "\n").split("\n").filter_map do |line|
        stripped = line.strip
        next if stripped.blank?

        if stripped.start_with?('#')
          heading = stripped.sub(/\A#+\s*/, '').squish
          next if heading.blank?

          step_number = 0
          "# #{heading}"
        else
          cleaned = stripped.sub(/\A(?:step\s*)?\d+[.)]\s+/i, '').strip
          next if cleaned.blank?

          step_number += 1
          "#{step_number}. #{cleaned}"
        end
      end

      lines.join("\n").presence
    end

    def format_notes(data)
      parts = []
      notes_text = data['notes'].to_s.strip
      parts << notes_text if notes_text.present?

      timing = [
        ['Prep', data['prepTime']],
        ['Cook', data['cookTime']],
        ['Total', data['totalTime']]
      ].filter_map do |label, val|
        cleaned = val.to_s.squish
        "#{label}: #{cleaned}" if cleaned.present?
      end
      parts << timing.join(' · ') if timing.any?

      parts.join("\n\n").presence
    end

    def extract_collections(raw_categories)
      Array(raw_categories).filter_map { |cat| cat.to_s.squish.presence }.uniq
    end

    def extract_created_at(raw_date)
      return nil unless raw_date.is_a?(Numeric) && raw_date.positive?

      timestamp = Time.at(raw_date.to_f + APPLE_EPOCH_OFFSET).utc
      return nil if timestamp < Time.utc(2000, 1, 1) || timestamp > 1.day.from_now

      timestamp
    rescue RangeError
      nil
    end

    def extract_image(raw_images, title)
      Array(raw_images).each do |encoded|
        next unless encoded.is_a?(String) && encoded.present?

        payload = encoded.sub(/\Adata:image\/[a-z0-9.+-]+;base64,/i, '')
        bytes = Base64.decode64(payload)
        next if bytes.blank?

        content_type = Marcel::MimeType.for(StringIO.new(bytes))
        next unless content_type.to_s.start_with?('image/')

        bytes, content_type = convert_heif_to_jpeg(bytes, content_type)
        ext = MIME_EXTENSIONS[content_type] || content_type.split('/').last || 'jpg'
        stem = title.to_s.parameterize.presence || 'recipe'
        return NormalizedImage.new(bytes: bytes, content_type: content_type, filename: "#{stem}.#{ext}")
      end

      nil
    end

    def convert_heif_to_jpeg(bytes, content_type)
      return [bytes, content_type] unless %w[image/heic image/heif].include?(content_type)

      ext = MIME_EXTENSIONS[content_type] || 'heic'
      Tempfile.create(['mela-image', ".#{ext}"], binmode: true) do |in_file|
        in_file.write(bytes)
        in_file.flush

        Tempfile.create(['mela-image', '.jpg'], binmode: true) do |out_file|
          out_file.close
          _stdout, _stderr, status = Open3.capture3('convert', in_file.path, "jpeg:#{out_file.path}")
          if status.success? && File.size?(out_file.path)
            return [File.binread(out_file.path), 'image/jpeg']
          end
        end
      end

      [bytes, content_type]
    rescue StandardError
      [bytes, content_type]
    end
  end
end
