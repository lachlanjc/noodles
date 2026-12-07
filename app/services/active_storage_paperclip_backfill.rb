# Idempotently creates Active Storage blobs and attachments pointing directly
# at existing Paperclip S3 object keys without copying or re-uploading files.
class ActiveStoragePaperclipBackfill
  CATEGORIES = [
    { key: :recipes, klass: Recipe, attachment: :img, prefix: :img },
    { key: :collections, klass: Collection, attachment: :photo, prefix: :photo }
  ].freeze

  def initialize(dry_run: false, skip_s3_head: false, service_name: nil, logger: $stdout)
    @dry_run = dry_run
    @skip_s3_head = skip_s3_head
    @service_name = service_name&.to_s
    @logger = logger
  end

  def call
    CATEGORIES.each_with_object({}) do |category, results|
      results[category[:key]] = backfill_model(**category)
    end
  end

  private

  attr_reader :dry_run, :skip_s3_head, :service_name, :logger

  def backfill_model(key:, klass:, attachment:, prefix:)
    stats = { backfilled: 0, skipped_attached: 0, missing_in_s3: 0, errors: 0 }
    file_name_col = "#{prefix}_file_name"
    return stats unless klass.column_names.include?(file_name_col)

    scope = klass.where.not(file_name_col => [nil, '']).includes(:"#{attachment}_attachment")
    scope.find_each do |record|
      if record.public_send(attachment).attached?
        stats[:skipped_attached] += 1
        next
      end

      outcome = backfill_record(record, attachment: attachment, prefix: prefix)
      stats[outcome] += 1
    end

    stats
  end

  def backfill_record(record, attachment:, prefix:)
    storage_key = record.legacy_image_key
    file_name = record.legacy_image_file_name
    return :errors if storage_key.blank? || file_name.blank?

    if (existing_blob = ActiveStorage::Blob.find_by(key: storage_key))
      unless dry_run
        ActiveStorage::Attachment.create!(
          name: attachment.to_s,
          record: record,
          blob: existing_blob
        )
      end
      return :backfilled
    end

    metadata = resolve_blob_metadata(record, storage_key: storage_key, file_name: file_name, prefix: prefix)
    return :missing_in_s3 if metadata == :missing_in_s3

    unless dry_run
      ActiveRecord::Base.transaction do
        blob = ActiveStorage::Blob.new(
          key: storage_key,
          filename: file_name,
          content_type: metadata[:content_type],
          byte_size: metadata[:byte_size],
          checksum: metadata[:checksum],
          service_name: resolved_service_name
        )
        blob.identified = true
        blob.analyzed = true
        blob.composed = true if metadata[:composed]
        blob.save!

        ActiveStorage::Attachment.create!(
          name: attachment.to_s,
          record: record,
          blob: blob
        )
      end
    end

    :backfilled
  rescue StandardError => e
    log "ERROR #{record.class.name}##{record.id} (#{storage_key}): #{e.class}: #{e.message}"
    :errors
  end

  def resolve_blob_metadata(record, storage_key:, file_name:, prefix:)
    legacy_content_type = column_value(record, "#{prefix}_content_type").presence
    legacy_byte_size = column_value(record, "#{prefix}_file_size")

    if defined?(ActiveStorage::Service::S3Service) && target_service.is_a?(ActiveStorage::Service::S3Service) && !skip_s3_head
      head = target_service.bucket.object(storage_key).head
      etag = head.etag.to_s.delete('"')
      single_part_md5 = etag.match?(/\A[0-9a-f]{32}\z/i)

      {
        checksum: single_part_md5 ? Base64.strict_encode64([etag].pack('H*')) : nil,
        composed: !single_part_md5,
        byte_size: head.content_length || legacy_byte_size.to_i,
        content_type: legacy_content_type || head.content_type.presence || fallback_content_type(file_name)
      }
    elsif target_service.is_a?(ActiveStorage::Service::DiskService) && target_service.exist?(storage_key)
      disk_path = target_service.send(:path_for, storage_key)
      {
        checksum: OpenSSL::Digest::MD5.file(disk_path).base64digest,
        composed: false,
        byte_size: File.size(disk_path),
        content_type: legacy_content_type || fallback_content_type(file_name)
      }
    else
      {
        checksum: nil,
        composed: true,
        byte_size: legacy_byte_size.to_i,
        content_type: legacy_content_type || fallback_content_type(file_name)
      }
    end
  rescue Aws::S3::Errors::NotFound, Aws::S3::Errors::Forbidden => e
    log "MISSING #{record.class.name}##{record.id} (#{storage_key}): #{e.class}"
    :missing_in_s3
  end

  def resolved_service_name
    service_name || ActiveStorage::Blob.service.name.to_s
  end

  def target_service
    @target_service ||= ActiveStorage::Blob.services.fetch(resolved_service_name)
  end

  def column_value(record, col)
    record[col] if record.has_attribute?(col)
  end

  def fallback_content_type(file_name)
    Marcel::MimeType.for(name: file_name)
  end

  def log(message)
    return unless logger

    logger.puts(message) if logger.respond_to?(:puts)
  end
end
