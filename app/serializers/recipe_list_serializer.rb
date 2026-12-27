class RecipeListSerializer < BaseSerializer
  cache_key_prefix 'recipe_list_v2'

  attributes :id, :title, :description, :path, :public_path,
             :favorite, :notes, :photo, :source, :collections,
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

  def path
    recipe_path object
  end

  def public_path
    share_path object.shared_id
  end
end
