require 'test_helper'

class GroceriesControllerTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  setup do
    sign_in users(:one)
    @grocery = groceries(:one)
  end

  test 'should get index' do
    get :index
    assert_response :success
  end

  test 'should get new' do
    get :new
    assert_response :success
  end

  test 'should create grocery' do
    assert_difference('Grocery.count') do
      post :create, params: { grocery: { name: @grocery.name, user_id: @grocery.user_id } }
    end
    assert_equal @grocery.name, Grocery.last.name

    assert_response :redirect
  end

  test 'should update grocery' do
    @name = groceries(:two).name
    patch :update, params: { id: @grocery.id, grocery: { name: @name } }
    assert_equal @name, @grocery.reload.name
    assert_response :redirect
  end

  test 'should complete grocery via json when signed in' do
    patch :update, params: { id: @grocery.id, grocery: { completed_at: Time.zone.now.iso8601 } }, as: :json
    assert_redirected_to groceries_url
    assert_nil flash[:success]
    assert_not_nil @grocery.reload.completed_at
  end

  test 'should uncomplete grocery via json when signed out' do
    sign_out users(:one)
    completed = groceries(:two)
    patch :update, params: { id: completed.id, grocery: { completed_at: nil } }, as: :json
    assert_redirected_to groceries_url
    assert_nil flash[:success]
    assert_nil completed.reload.completed_at
  end

  test 'should complete grocery via json when signed out' do
    sign_out users(:one)
    patch :update, params: { id: @grocery.id, grocery: { completed_at: Time.zone.now.iso8601 } }, as: :json
    assert_redirected_to groceries_url
    assert_nil flash[:success]
    assert_not_nil @grocery.reload.completed_at
  end

  test 'should destroy grocery' do
    assert_difference('Grocery.count', -1) do
      delete :destroy, params: { id: @grocery.id }
    end
    assert_response :no_content
  end

  test 'should not allow another user to destroy grocery' do
    sign_out users(:one)
    sign_in users(:two)
    assert_no_difference('Grocery.count') do
      delete :destroy, params: { id: @grocery.id }
    end
    assert_redirected_to root_url
    assert_equal "That's not yours.", flash[:danger]
  end

  test 'should get past' do
    get :past
    assert_response :success
  end
end

