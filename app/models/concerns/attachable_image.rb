# Shared Active Storage image support with read fallback to legacy Paperclip S3 URLs.
module AttachableImage
  extend ActiveSupport::Concern
  include Rails.application.routes.url_helpers

  included do
    class_attribute :image_attachment_name,
                    :legacy_image_column_prefix,
                    :legacy_image_key_builder,
                    instance_writer: false
  end

  class_methods do
    def has_one_attached_image(name, legacy_column_prefix:, legacy_key:)
      has_one_attached name
      self.image_attachment_name = name.to_sym
      self.legacy_image_column_prefix = legacy_column_prefix.to_sym
      self.legacy_image_key_builder = legacy_key

      validate :validate_attached_image
    end
  end

  def persisted_image_blob
    name = self.class.image_attachment_name
    change = attachment_changes[name.to_s]
    return nil if change.is_a?(ActiveStorage::Attached::Changes::DeleteOne)

    existing = public_send("#{name}_attachment")
    existing.blob if existing&.persisted? && existing.blob&.persisted?
  end

  def legacy_image_file_name
    col = "#{self.class.legacy_image_column_prefix}_file_name"
    self[col] if has_attribute?(col)
  end

  def legacy_image_key
    file_name = legacy_image_file_name
    return nil if file_name.blank? || id.blank?

    ext = File.extname(file_name.to_s).sub(/\A\.+/, '')
    self.class.legacy_image_key_builder.call(self, ext)
  end

  def legacy_image_url
    key = legacy_image_key
    return nil if key.blank?

    bucket = ENV['AWS_S3_BUCKET'].presence || (Rails.env.development? ? 'noodles-assets-dev' : 'noodles-assets')
    "https://s3.amazonaws.com/#{bucket}/#{key}"
  end

  def imaged?
    persisted_image_blob.present? || legacy_image_url.present?
  end

  def unimaged?
    !imaged?
  end

  def image_url(absolute: false)
    if (blob = persisted_image_blob)
      if absolute
        options = Rails.env.production? ? { protocol: 'https' } : {}
        rails_blob_url(blob, **options)
      else
        rails_blob_path(blob, only_path: true)
      end
    elsif (legacy_url = legacy_image_url)
      legacy_url
    else
      ''
    end
  end

  def remove_attached_image!
    name = self.class.image_attachment_name
    attachment = public_send(name)
    if attachment.attached?
      attachment.purge_later
      association("#{name}_attachment").reset
      association("#{name}_blob").reset
    end
    clear_legacy_image_columns!
  end

  def clear_legacy_image_columns!
    prefix = self.class.legacy_image_column_prefix
    cols = %w[file_name content_type file_size updated_at]
             .map { |suffix| "#{prefix}_#{suffix}" }
             .select { |col| has_attribute?(col) }
    return if cols.empty? || cols.all? { |col| self[col].nil? }

    update_columns(cols.index_with(nil).merge('updated_at' => Time.current))
  end

  private

  def validate_attached_image
    name = self.class.image_attachment_name
    change = attachment_changes[name.to_s]
    return unless change.is_a?(ActiveStorage::Attached::Changes::CreateOne)

    blob = change.blob
    return unless blob

    unless blob.content_type.to_s.match?(/\Aimage\/.*\z/)
      errors.add(name, 'must be an image')
    end

    max_mb = publisher_is_subscriber? ? 25 : 5
    if blob.byte_size.to_i >= max_mb.megabytes
      errors.add(name, "must be less than #{max_mb} MB")
    end
  end
end
