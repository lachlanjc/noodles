class Recipe < ApplicationRecord
  belongs_to :user, touch: true

  include Shareable
  include AttachableImage

  validates :title,
            presence: true,
            length: { maximum: 254 }
  validates :user_id,
            presence: true

  has_one_attached_image :img,
                         legacy_column_prefix: :img,
                         legacy_key: ->(record, ext) { "recipes/#{record.id}/img/original.#{ext}" }

  before_update :collection_cleanup!

  def to_param
    "#{id} #{title}".parameterize
  end

  def name
    title
  end

  def description_truncated
    description.to_s.truncate(164)
  end

  def sample?
    shared_id == 'sample'
  end

  def find_collections
    list = user.collections.pluck(:id)
    list.delete_if { |item| !collections.include?(item.to_s) }
    Collection.find(list)
  end

  def photo_url
    imaged? ? image_url : "#{ENV['SPLATTERED_URL']}/#{name}"
  end

  def public_url
    share_url(shared_id, protocol: 'https')
  end

  def from_web?
    source.to_s.match(/https?/).present?
  end

  def duplicate_for(user)
    @new = dup
    @new.user_id = user.id
    @new.source = public_url
    @new.favorite = false
    @new.shared_id = nil
    %w[img_file_name img_content_type img_file_size img_updated_at].each do |col|
      @new[col] = nil if @new.has_attribute?(col)
    end
    @new.save
    recipe_path @new
  end

  private

  def collection_cleanup!
    collections.reject!(&:blank?)
  end
end
