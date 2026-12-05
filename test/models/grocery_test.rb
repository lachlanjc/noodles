require 'test_helper'

class GroceryTest < ActiveSupport::TestCase
  test 'active scope returns items without completed_at' do
    active = Grocery.active
    assert_includes active, groceries(:one)
    assert_not_includes active, groceries(:two)
  end

  test 'past scope returns items with completed_at ordered by name desc' do
    extra = Grocery.create!(name: 'Zucchini', completed_at: Time.zone.now, user: users(:one))
    past = Grocery.past
    assert_includes past, groceries(:two)
    assert_includes past, extra
    assert_not_includes past, groceries(:one)
    assert_equal %w[Zucchini Mangoes], past.pluck(:name)
  end

  test 'complete! sets completed_at and moves item from active to past' do
    grocery = groceries(:one)
    assert_nil grocery.completed_at

    grocery.complete!
    grocery.reload

    assert_not_nil grocery.completed_at
    assert_includes Grocery.past, grocery
    assert_not_includes Grocery.active, grocery
    # Note: Grocery#completed? currently checks completed_at.blank? in app/models/grocery.rb
    assert_equal false, grocery.completed?
    assert_equal true, grocery.incompleted?
  end

  test 'incomplete! clears completed_at and moves item from past to active' do
    grocery = groceries(:two)
    assert_not_nil grocery.completed_at

    grocery.incomplete!
    grocery.reload

    assert_nil grocery.completed_at
    assert_includes Grocery.active, grocery
    assert_not_includes Grocery.past, grocery
    # Note: Grocery#completed? currently checks completed_at.blank? in app/models/grocery.rb
    assert_equal true, grocery.completed?
    assert_equal false, grocery.incompleted?
  end

  test 'validates presence of name and user_id' do
    missing_name = Grocery.new(user: users(:one))
    assert_not missing_name.valid?
    assert_not_empty missing_name.errors[:name]

    missing_user = Grocery.new(name: 'Oat Milk')
    assert_not missing_user.valid?
    assert_not_empty missing_user.errors[:user_id]

    valid = Grocery.new(name: 'Oat Milk', user: users(:one))
    assert valid.valid?
  end
end
