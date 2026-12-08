class Collection < ApplicationRecord
  belongs_to :user, touch: true
  has_many :recipes

  include Shareable
  include AttachableImage

  validates :user_id, presence: true

  has_one_attached_image :photo,
                         legacy_column_prefix: :photo,
                         legacy_key: ->(record, ext) { "collections/#{record.id}/photo.#{ext}" }

  def recipes
    results = user.recipes.pluck(:id, :collections)
    results.delete_if { |item| !item[1].include?(id.to_s) }
    ids = results.transpose[0] || []
    return [] if ids.empty?

    Recipe.with_attached_img.where(id: ids).to_a
  end

  def to_param
    "#{id} #{name}".parameterize
  end

  def photo_url
    imaged? ? image_url : "#{ENV['SPLATTERED_URL']}/#{name.parameterize}"
  end

  def public_url
    coll_share_url shared_id
  end
end
