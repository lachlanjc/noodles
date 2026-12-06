require 'test_helper'

class CollectionsFlowTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @collection = collections(:one)
  end

  teardown do
    Rails.cache.clear
  end

  test 'GET /collections redirects when signed out' do
    get collections_path
    assert_redirected_to new_user_registration_path
  end

  test 'GET /collections returns HTML and JSON for owner' do
    sign_in users(:one)

    get collections_path
    assert_response :success
    assert_includes response.body, 'CollectionsHome'
    assert_includes response.body, 'Desserts'

    get collections_path(format: :json)
    assert_response :success
    body = JSON.parse(response.body)
    assert_kind_of Array, body
    assert_equal 'Desserts', body.first['name']
  end

  test 'GET /collections renders CollectionsHomeBlankSlate for user with no collections' do
    sign_in users(:two)

    get collections_path
    assert_response :success
    assert_includes response.body, 'CollectionsHomeBlankSlate'

    get collections_path(format: :json)
    assert_response :success
    assert_equal [], JSON.parse(response.body)
  end

  test 'POST /collections creates collection via HTML and JSON' do
    sign_in users(:one)

    assert_difference 'Collection.count', 1 do
      post collections_path, params: {
        collection: { name: 'Pasta', description: 'Noodle dishes' }
      }
    end
    created = Collection.last
    assert_redirected_to collection_path(created)
    assert_equal users(:one).id, created.user_id

    assert_difference 'Collection.count', 1 do
      post collections_path(format: :json), params: {
        collection: { name: 'Soups', description: 'Warm bowls' }
      }
    end
    assert_response :created
    json = JSON.parse(response.body)
    assert_equal 'Soups', json['name']
  end

  test 'GET /collections/:id returns HTML and JSON for owner' do
    sign_in users(:one)

    get collection_path(@collection)
    assert_response :success
    assert_includes response.body, 'CollectionPage'
    assert_includes response.body, 'Desserts'

    get collection_path(@collection, format: :json)
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal @collection.id, json['id']
    assert_equal 'Desserts', json['name']
    assert_equal '/c/desserts', json['public_path']
  end

  test 'PATCH /collections/:id updates collection' do
    sign_in users(:one)

    patch collection_path(@collection), params: {
      collection: { name: 'Sweet Treats' }
    }
    assert_redirected_to collection_path(@collection.reload)
    assert_equal 'Sweet Treats', @collection.name
  end

  test 'DELETE /collections/:id destroys collection' do
    sign_in users(:one)

    assert_difference 'Collection.count', -1 do
      delete collection_path(@collection)
    end
    assert_redirected_to collections_path
    assert_not_empty flash[:success]
  end

  test 'GET /c/:shared_id works signed out for HTML and JSON' do
    get coll_share_path(@collection.shared_id, format: :json)
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal 'Desserts', json['name']

    get coll_share_path(@collection.shared_id)
    assert_response :success
    assert_includes response.body, 'CollectionPage'
    assert_includes response.body, '<meta name="description" content="The sweeter the better.">'

    blank_desc_collection = Collection.create!(
      name: 'Weeknight Dinners',
      description: '',
      user: users(:one)
    )
    get coll_share_path(blank_desc_collection.shared_id)
    assert_response :success
    assert_includes response.body, 'CollectionPage'
    assert_includes response.body, 'Weeknight Dinners'
    assert_includes response.body, '<meta name="description" content="This collection was published on Noodles by'
  end

  test 'unauthorized user gets 403 on show and redirect on update and destroy' do
    sign_in users(:two)

    get collection_path(@collection)
    assert_response :forbidden

    patch collection_path(@collection), params: {
      collection: { name: 'Hacked' }
    }
    assert_redirected_to root_path
    assert_equal 'Desserts', @collection.reload.name

    assert_no_difference 'Collection.count' do
      delete collection_path(@collection)
    end
    assert_redirected_to root_path
  end
end
