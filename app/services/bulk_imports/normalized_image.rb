# frozen_string_literal: true

module BulkImports
  NormalizedImage = Data.define(:bytes, :content_type, :filename) do
    def to_attachment_io
      AttachmentIo.new(bytes, filename: filename, content_type: content_type)
    end
  end
end
