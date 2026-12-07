require 'test_helper'

class RecipesAndPdfTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  VALID_1X1_PNG = [
    '89504E470D0A1A0A0000000D49484452000000010000000108060000001F15C489',
    '0000000A49444154789C63000100000500010D0A2DB40000000049454E44AE426082'
  ].join.scan(/../).map { |x| x.to_i(16) }.pack('C*')

  setup do
    @recipe = recipes(:one)
  end

  teardown do
    Rails.cache.clear
  end

  test 'GET /recipes renders RecipesHome HTML and JSON for owner and RecipesHomeBlank for user without recipes' do
    sign_in users(:one)

    get recipes_path
    assert_response :success
    assert_includes response.body, 'RecipesHome'
    assert_includes response.body, 'Good Cheese'

    get recipes_path(format: :json)
    assert_response :success
    json = JSON.parse(response.body)
    assert_kind_of Array, json
    assert_includes json.map { |r| r['title'] }, 'Good Cheese'

    sign_in users(:two)
    get recipes_path
    assert_response :success
    assert_includes response.body, 'RecipesHomeBlank'
  end

  test 'POST /recipes creates recipe and GET /recipes/:id returns HTML and JSON' do
    sign_in users(:one)

    assert_difference 'Recipe.count', 1 do
      post recipes_path, params: {
        recipe: {
          title: 'Cacio e Pepe',
          description: 'Classic Roman pasta',
          ingredients: "Spaghetti\nBlack pepper\nPecorino",
          instructions: '1. Boil pasta. 2. Emulsify cheese and pepper.'
        }
      }
    end
    created = Recipe.last
    assert_redirected_to recipe_path(created)
    assert_not_empty flash[:success]
    assert_equal users(:one).id, created.user_id

    get recipe_path(@recipe)
    assert_response :success
    assert_includes response.body, 'Good Cheese'

    get recipe_path(@recipe, format: :json)
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal @recipe.id, json['id']
    assert_equal 'Good Cheese', json['title']
    assert_equal 'goodcheese', json['shared_id']
  end

  test 'POST /recipes/:id member route and PATCH /recipes/:id options update recipe' do
    sign_in users(:one)

    post recipe_path(@recipe), params: { recipe: { title: 'Aged Cheese' } }
    assert_redirected_to recipe_path(@recipe.reload)
    assert_equal 'Aged Cheese', @recipe.title

    cook_target = cook_recipe_path(@recipe)
    patch recipe_path(@recipe, redirect_to: cook_target), params: {
      recipe: { title: 'Melted Cheese' }
    }
    assert_redirected_to cook_target
    assert_equal 'Melted Cheese', @recipe.reload.title
  end

  test 'PATCH /recipes/:id updates string collections param without setting flash' do
    sign_in users(:one)

    patch recipe_path(@recipe), params: {
      recipe: { collections: collections(:one).id.to_s }
    }
    assert_redirected_to recipe_path(@recipe)
    assert_equal [collections(:one).id.to_s], @recipe.reload.collections
    assert_nil flash[:success]
  end

  test 'GET /recipes/:id/pdf returns valid PDF document' do
    sign_in users(:one)

    get export_pdf_recipe_path(@recipe)
    assert_response :success
    assert_equal 'application/pdf', response.media_type
    assert response.body.start_with?('%PDF-')
    assert response.body.bytesize > 1000
  end

  test 'GET /embed/:shared_id returns embed JS containing shared_id container' do
    get embed_path(@recipe.shared_id)
    assert_response :success
    assert_includes response.body, "noodles-#{@recipe.shared_id}"

    get "#{embed_path(@recipe.shared_id)}.js"
    assert_response :success
    assert_includes response.body, "noodles-#{@recipe.shared_id}"
  end

  test 'POST /recipes/:id/cook records cook and GET /s/:shared_id/cook works signed out' do
    sign_in users(:one)
    previous_cooks_count = @recipe.cooks_count
    previous_last_cooked = @recipe.last_cooked_at

    post cook_recipe_path(@recipe)
    assert_response :success
    @recipe.reload
    assert_equal previous_cooks_count + 1, @recipe.cooks_count
    assert_not_nil @recipe.last_cooked_at
    assert_not_equal previous_last_cooked, @recipe.last_cooked_at

    sign_out users(:one)
    get public_cook_path(@recipe.shared_id)
    assert_response :success
    assert_includes response.body, 'Good Cheese'
  end

  test 'GET /recipes/:id/collections with xhr returns 200' do
    sign_in users(:one)

    get collections_recipe_path(@recipe), xhr: true
    assert_response :success
    assert_includes response.body, 'Desserts'
  end

  test 'Active Storage image upload, serving, remove_image, and invalid content type validation' do
    sign_in users(:one)

    png_file = Tempfile.new(['recipe_photo', '.png'])
    png_file.binmode
    png_file.write(VALID_1X1_PNG)
    png_file.rewind
    uploaded_png = Rack::Test::UploadedFile.new(png_file.path, 'image/png')

    patch recipe_path(@recipe), params: { recipe: { img: uploaded_png } }
    assert_redirected_to recipe_path(@recipe)
    assert @recipe.reload.img.attached?
    assert @recipe.imaged?

    image_path = @recipe.image_url
    assert image_path.start_with?('/rails/active_storage/blobs/redirect/')
    get image_path
    assert_response :redirect
    follow_redirect!
    assert_response :success
    assert_equal 'image/png', response.media_type
    assert_equal VALID_1X1_PNG, response.body

    get recipe_path(@recipe)
    assert_response :success
    assert_includes response.body, image_path

    get share_path(@recipe.shared_id)
    assert_response :success
    assert_includes response.body, @recipe.media_url

    get "#{embed_path(@recipe.shared_id)}.js"
    assert_response :success
    assert_includes response.body, @recipe.image_url(absolute: true)

    get remove_image_recipe_path(@recipe)
    assert_redirected_to edit_recipe_path(@recipe)
    assert_not @recipe.reload.imaged?
    assert_not @recipe.img.attached?

    txt_file = Tempfile.new(['not_image', '.txt'])
    txt_file.write('not an image payload')
    txt_file.rewind
    uploaded_txt = Rack::Test::UploadedFile.new(txt_file.path, 'text/plain')

    patch recipe_path(@recipe), params: { recipe: { img: uploaded_txt } }
    assert_response :success
    assert_includes response.body, 'not an image'
    assert_not @recipe.reload.imaged?
    assert_not @recipe.img.attached?

    collection = collections(:one)
    coll_png_file = Tempfile.new(['collection_photo', '.png'])
    coll_png_file.binmode
    coll_png_file.write(VALID_1X1_PNG)
    coll_png_file.rewind
    uploaded_coll_png = Rack::Test::UploadedFile.new(coll_png_file.path, 'image/png')

    patch collection_path(collection), params: { collection: { photo: uploaded_coll_png } }
    assert_redirected_to collection_path(collection)
    assert collection.reload.photo.attached?
    assert collection.imaged?

    get collection_path(collection)
    assert_response :success
    assert_includes response.body, collection.image_url

    get coll_share_path(collection.shared_id)
    assert_response :success
    assert_includes response.body, collection.media_url
  ensure
    png_file&.close!
    txt_file&.close!
    coll_png_file&.close!
  end

  test 'unauthorized user gets 403 on show and cook and redirect on update and destroy' do
    sign_in users(:two)

    get recipe_path(@recipe)
    assert_response :forbidden

    get cook_recipe_path(@recipe)
    assert_response :forbidden

    patch recipe_path(@recipe), params: { recipe: { title: 'Stolen' } }
    assert_redirected_to root_path
    assert_equal 'Good Cheese', @recipe.reload.title

    assert_no_difference 'Recipe.count' do
      delete recipe_path(@recipe)
    end
    assert_redirected_to root_path
  end
end
