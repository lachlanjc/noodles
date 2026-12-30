# frozen_string_literal: true

require 'stringio'

module BulkImports
  # In-memory IO wrapper carrying filename and content type metadata for Paperclip.
  class AttachmentIo < StringIO
    attr_reader :original_filename, :content_type

    def initialize(bytes, filename:, content_type:)
      super(bytes)
      @original_filename = filename
      @content_type = content_type
    end
  end
end
