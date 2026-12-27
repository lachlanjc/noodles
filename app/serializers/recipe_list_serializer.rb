class RecipeListSerializer < BaseSerializer
  cache_key_prefix 'recipe_list_v3'

  attributes :id, :title, :description, :path, :public_path,
             :favorite, :notes, :photo, :source, :author,
             :collections, :collection_ids,
             :created_at, :last_cooked_at

  def notes
    object.notes.present?
  end

  def photo
    object.imaged?
  end

  def collections
    object.collections.present?
  end

  def collection_ids
    Array(object.collections).reject(&:blank?).map(&:to_s)
  end

  def path
    recipe_path object
  end

  def public_path
    share_path object.shared_id
  end
end
