namespace :active_storage do
  desc 'Idempotently backfill Active Storage blobs/attachments from legacy Paperclip S3 keys (DRY_RUN=1, SKIP_S3_HEAD=1 supported)'
  task backfill_from_paperclip: :environment do
    dry_run = ActiveModel::Type::Boolean.new.cast(ENV['DRY_RUN'])
    skip_s3_head = ActiveModel::Type::Boolean.new.cast(ENV['SKIP_S3_HEAD'])

    stats = ActiveStoragePaperclipBackfill.new(
      dry_run: dry_run,
      skip_s3_head: skip_s3_head
    ).call

    puts "Backfill complete (dry_run=#{dry_run}): #{stats.inspect}"
  end
end
