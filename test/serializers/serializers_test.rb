require 'test_helper'

class SerializersTest < ActiveSupport::TestCase
  setup do
    Rails.cache.clear
  end

  teardown do
    Rails.cache.clear
  end

  test 'RecipeListSerializer returns exact keys, types, and values' do
    recipe = recipes(:one)
    json = ActiveModelSerializers::SerializableResource.new(
      recipe,
      serializer: RecipeListSerializer
    ).as_json

    expected_keys = %i[
      id title description path public_path
      favorite notes photo web collections last_cooked_at
    ]
    assert_equal expected_keys, json.keys

    assert_kind_of Integer, json[:id]
    assert_equal recipe.id, json[:id]
    assert_kind_of String, json[:title]
    assert_equal 'Good Cheese', json[:title]
    assert_kind_of String, json[:description]
    assert_equal 'This is the description.', json[:description]
    assert_kind_of String, json[:path]
    assert_equal "/recipes/#{recipe.to_param}", json[:path]
    assert_kind_of String, json[:public_path]
    assert_equal '/s/goodcheese', json[:public_path]
    assert_instance_of FalseClass, json[:favorite]
    assert_instance_of TrueClass, json[:notes]
    assert_instance_of FalseClass, json[:photo]
    assert_instance_of FalseClass, json[:web]
    assert_instance_of FalseClass, json[:collections]
    assert_respond_to json[:last_cooked_at], :iso8601
    assert_equal recipe.last_cooked_at, json[:last_cooked_at]

    two_json = ActiveModelSerializers::SerializableResource.new(
      recipes(:two),
      serializer: RecipeListSerializer
    ).as_json
    assert_instance_of TrueClass, two_json[:favorite]
    assert_instance_of TrueClass, two_json[:notes]
    assert_instance_of TrueClass, two_json[:web]
    assert_instance_of TrueClass, two_json[:collections]
    assert_nil two_json[:last_cooked_at]

    no_details_json = ActiveModelSerializers::SerializableResource.new(
      recipes(:no_details),
      serializer: RecipeListSerializer
    ).as_json
    assert_instance_of FalseClass, no_details_json[:notes]

    wire_json = JSON.parse(
      ActiveModelSerializers::SerializableResource.new(
        recipe,
        serializer: RecipeListSerializer
      ).to_json
    )
    assert_equal expected_keys.map(&:to_s), wire_json.keys
    assert_kind_of String, wire_json['last_cooked_at']
  end

  test 'RecipeSerializer returns exact keys, types, and values' do
    recipe = recipes(:one)
    json = ActiveModelSerializers::SerializableResource.new(
      recipe,
      serializer: RecipeSerializer
    ).as_json

    expected_keys = %i[
      id title description photo favorite user_id
      ingredients instructions source author serves
      shared_id path public_path
    ]
    assert_equal expected_keys, json.keys

    assert_kind_of Integer, json[:id]
    assert_equal recipe.id, json[:id]
    assert_kind_of String, json[:title]
    assert_equal 'Good Cheese', json[:title]
    assert_kind_of String, json[:description]
    assert_equal 'This is the description.', json[:description]
    assert_kind_of String, json[:photo]
    assert_equal '', json[:photo]
    assert_instance_of FalseClass, json[:favorite]
    assert_kind_of Integer, json[:user_id]
    assert_equal 1, json[:user_id]
    assert_kind_of String, json[:ingredients]
    assert_equal 'Cheese', json[:ingredients]
    assert_kind_of String, json[:instructions]
    assert_equal '1. Eat the cheese.', json[:instructions]
    assert_nil json[:source]
    assert_nil json[:author]
    assert_kind_of String, json[:serves]
    assert_equal 'As many people as possible.', json[:serves]
    assert_kind_of String, json[:shared_id]
    assert_equal 'goodcheese', json[:shared_id]
    assert_kind_of String, json[:path]
    assert_equal "/recipes/#{recipe.to_param}", json[:path]
    assert_kind_of String, json[:public_path]
    assert_equal '/s/goodcheese', json[:public_path]

    two_json = ActiveModelSerializers::SerializableResource.new(
      recipes(:two),
      serializer: RecipeSerializer
    ).as_json
    assert_equal 'http://goodtoast.getnoodl.es/', two_json[:source]
    assert_instance_of TrueClass, two_json[:favorite]
  end

  test 'CollectionListSerializer returns exact keys, types, and values' do
    collection = collections(:one)
    json = ActiveModelSerializers::SerializableResource.new(
      collection,
      serializer: CollectionListSerializer
    ).as_json

    expected_keys = %i[
      id name description photo user_id shared_id path public_path
    ]
    assert_equal expected_keys, json.keys

    assert_kind_of Integer, json[:id]
    assert_equal 1, json[:id]
    assert_kind_of String, json[:name]
    assert_equal 'Desserts', json[:name]
    assert_kind_of String, json[:description]
    assert_equal 'The sweeter the better.', json[:description]
    assert_kind_of String, json[:photo]
    assert_equal collection.photo_url, json[:photo]
    assert_kind_of Integer, json[:user_id]
    assert_equal 1, json[:user_id]
    assert_kind_of String, json[:shared_id]
    assert_equal 'desserts', json[:shared_id]
    assert_kind_of String, json[:path]
    assert_equal "/collections/#{collection.to_param}", json[:path]
    # Note: CollectionListSerializer#public_path currently calls share_path(object.shared_id)
    assert_kind_of String, json[:public_path]
    assert_equal '/s/desserts', json[:public_path]
  end

  test 'CollectionSerializer returns exact keys, types, and values' do
    collection = collections(:one)
    recipes(:one).update!(collections: [collection.id.to_s])

    json = ActiveModelSerializers::SerializableResource.new(
      collection,
      serializer: CollectionSerializer
    ).as_json

    expected_keys = %i[
      id created_at updated_at name description photo publisher recipes
      user_id shared_id path public_path
    ]
    assert_equal expected_keys, json.keys

    assert_kind_of Integer, json[:id]
    assert_equal 1, json[:id]
    assert_respond_to json[:created_at], :iso8601
    assert_equal collection.created_at, json[:created_at]
    assert_respond_to json[:updated_at], :iso8601
    assert_equal collection.updated_at, json[:updated_at]
    assert_kind_of String, json[:name]
    assert_equal 'Desserts', json[:name]
    assert_kind_of String, json[:description]
    assert_equal 'The sweeter the better.', json[:description]
    assert_kind_of String, json[:photo]
    assert_equal collection.photo_url, json[:photo]
    assert_kind_of String, json[:publisher]
    assert_equal 'Lachlan', json[:publisher]
    assert_kind_of Array, json[:recipes]
    assert_equal 1, json[:recipes].size

    recipe_json = json[:recipes].first
    assert_equal %i[
      id title description path public_path
      favorite notes photo web collections last_cooked_at
    ], recipe_json.keys
    assert_equal recipes(:one).id, recipe_json[:id]
    assert_instance_of TrueClass, recipe_json[:collections]

    assert_kind_of Integer, json[:user_id]
    assert_equal 1, json[:user_id]
    assert_kind_of String, json[:shared_id]
    assert_equal 'desserts', json[:shared_id]
    assert_kind_of String, json[:path]
    assert_equal "/collections/#{collection.to_param}", json[:path]
    assert_kind_of String, json[:public_path]
    assert_equal '/c/desserts', json[:public_path]
  end

  test 'GrocerySerializer returns exact keys, types, and values' do
    active = groceries(:one)
    active_json = ActiveModelSerializers::SerializableResource.new(
      active,
      serializer: GrocerySerializer
    ).as_json

    assert_equal %i[id name completed_at], active_json.keys
    assert_kind_of Integer, active_json[:id]
    assert_equal active.id, active_json[:id]
    assert_kind_of String, active_json[:name]
    assert_equal 'Carrots', active_json[:name]
    assert_nil active_json[:completed_at]

    past = groceries(:two)
    past_json = ActiveModelSerializers::SerializableResource.new(
      past,
      serializer: GrocerySerializer
    ).as_json

    assert_equal %i[id name completed_at], past_json.keys
    assert_kind_of Integer, past_json[:id]
    assert_equal past.id, past_json[:id]
    assert_kind_of String, past_json[:name]
    assert_equal 'Mangoes', past_json[:name]
    assert_respond_to past_json[:completed_at], :iso8601
    assert_equal past.completed_at, past_json[:completed_at]
  end
end
