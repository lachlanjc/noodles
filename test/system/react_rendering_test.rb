require 'application_system_test_case'

class ReactRenderingTest < ApplicationSystemTestCase
  test 'recipes home renders React components, live search, and slash shortcut' do
    sign_in users(:one)
    visit recipes_path

    assert_selector 'nav[data-behavior="nav"]', count: 1
    assert_selector 'h1', text: 'Recipes'
    assert_text 'Good Cheese'
    assert_text 'Desserts'
    assert_text 'Carrots'
    assert_text 'ProTip!'

    search_input = find('input[inputmode="search"]')
    search_input.set('Cheese')
    assert_text 'Good Cheese'

    search_input.set('notfoundxyz')
    assert_text 'No search results'
    assert_selector 'a', text: 'New recipe with this title'

    find('h1', text: 'Recipes').click
    refute_equal 'search', evaluate_script('document.activeElement.getAttribute("inputmode")')

    find('body').send_keys('/')
    assert_selector 'input[inputmode="search"]:focus'
    assert_equal 'search', evaluate_script('document.activeElement.getAttribute("inputmode")')
  end

  test 'recipes home blank slate renders for user with no recipes' do
    sign_in users(:two)
    visit recipes_path

    assert_selector 'h1', text: 'Recipes'
    assert_selector 'h2', text: 'Let’s get cooking!'
  end

  test 'recipe edit mounts Draft.js composers and saves updates' do
    recipe = Recipe.create!(
      title: 'Draft Cheese',
      description: 'Draft desc',
      ingredients: 'Cheese',
      instructions: '1. Eat the cheese.',
      user: users(:one)
    )
    sign_in users(:one)
    visit edit_recipe_path(recipe)

    assert_selector '.DraftEditor-root', count: 4
    assert_selector '.DraftEditor-root', text: 'Eat the cheese.'
    assert_selector '.DraftEditor-root', text: 'Cheese'

    fill_in 'recipe_title', with: 'Even Better Cheese'
    click_button 'Save'

    assert_selector 'h1', text: 'Even Better Cheese'
    assert_selector '[data-react-class="FlashContainer"] [data-behavior="flash"]', text: 'Saved!', visible: :all
    assert_equal 'Even Better Cheese', recipe.reload.title
  ensure
    recipe&.destroy
  end

  test 'recipe show supports icons, add-to-grocery AJAX, cook mode, and Turbolinks navigation' do
    recipe = recipes(:one)
    sign_in users(:one)
    visit recipe_path(recipe)

    assert_selector 'svg'

    ingredient_li = find('[data-behavior~=recipe_ingredients] li', text: 'Cheese')
    assert_selector '[data-behavior~=recipe_ingredients] li [data-behavior~=add_grocery]', visible: :all
    ingredient_li.hover
    ingredient_li.find('[data-behavior~=add_grocery]', visible: :all).click

    assert_selector '[data-behavior~=recipe_ingredients] li [data-behavior~=add_grocery].add-grocery--done'
    assert Grocery.where(user: users(:one), name: 'Cheese').exists?

    click_link 'Cook this'

    assert_link 'Exit'
    assert_selector 'h2', text: 'Ingredients'
    assert_text 'Eat the cheese.'

    checklist_item = find('.recipe__ingredients [data-behavior~=checklist_item]', text: 'Cheese')
    checklist_item.click
    assert_selector '.recipe__ingredients [data-behavior~=checklist_item].checked', text: 'Cheese'

    initial_font_size = evaluate_script('parseFloat(getComputedStyle(document.documentElement).fontSize)')
    find('[data-behavior~=font_inc]').click
    updated_font_size = evaluate_script('parseFloat(getComputedStyle(document.documentElement).fontSize)')
    assert_equal initial_font_size + 2, updated_font_size

    click_link 'Exit'

    assert_selector 'h1', text: 'Good Cheese'
    assert_selector 'nav[data-behavior="nav"]', count: 1
    assert_selector 'svg'

    # Re-enter cook mode via Turbolinks to ensure delegated handlers do not stack across visits.
    click_link 'Cook this'
    assert_link 'Exit'

    second_checklist = find('.recipe__ingredients [data-behavior~=checklist_item]', text: 'Cheese')
    second_checklist.click
    assert_selector '.recipe__ingredients [data-behavior~=checklist_item].checked', text: 'Cheese'

    reset_font_size = evaluate_script('parseFloat(getComputedStyle(document.documentElement).fontSize)')
    find('[data-behavior~=font_inc]').click
    second_updated_font_size = evaluate_script('parseFloat(getComputedStyle(document.documentElement).fontSize)')
    assert_equal reset_font_size + 2, second_updated_font_size
  ensure
    Grocery.where(user: users(:one), name: 'Cheese').destroy_all
  end

  test 'collections home, modal creation, and public share page render' do
    sign_in users(:one)
    visit collections_path

    assert_selector 'h1', text: 'Collections'
    assert_text 'Desserts'

    find('a[href="#new"]', text: 'New collection').click
    assert_selector '#new', visible: true

    within('#new') do
      fill_in 'collection_name', with: 'Soups'
      click_button 'Create'
    end

    assert_selector '[data-react-class="CollectionPage"]'
    assert_selector 'h1.coll__name', text: 'Soups'
    soups = Collection.find_by!(user: users(:one), name: 'Soups')

    sign_out users(:one)
    visit coll_share_path(soups.shared_id)

    assert_selector '[data-react-class="CollectionPage"]'
    assert_selector 'h1.coll__name', text: 'Soups'

    visit coll_share_path(collections(:one).shared_id)
    assert_selector '[data-react-class="CollectionPage"]'
    assert_selector 'h1.coll__name', text: 'Desserts'
  ensure
    soups&.destroy
  end

  test 'groceries list, autocomplete, creation, completion, deletion, and past items render' do
    sign_in users(:one)
    visit groceries_path

    assert_selector 'h1', text: 'Grocery List'
    assert_text 'Carrots'

    grocery_input = find('#grocery_name')
    grocery_input.set('ban')
    assert_selector '[data-behavior="grocery_suggestion"]', text: 'Bananas'

    grocery_input.set('Milk')
    click_button 'Save'

    assert_selector 'li.groceries__item', text: 'Milk'
    milk = Grocery.find_by!(user: users(:one), name: 'Milk')

    # Clicking a grocery item runs native onclick -> synchronous React setState + PATCH,
    # then GroceriesController#update's redirect_to triggers a Turbolinks revisit of /groceries.
    milk_item = find('li.groceries__item', text: 'Milk')
    milk_item.find('span', text: 'Milk').click
    assert_no_selector 'li.groceries__item', text: 'Milk'
    assert_not_nil milk.reload.completed_at

    find('#grocery_name').set('Spinach')
    click_button 'Save'
    assert_selector 'li.groceries__item', text: 'Spinach'
    assert Grocery.exists?(user: users(:one), name: 'Spinach')

    spinach_item = find('li.groceries__item', text: 'Spinach')
    spinach_item.hover
    spinach_item.find('.groceries__item__delete', visible: :all).click
    assert_no_selector 'li.groceries__item', text: 'Spinach'
    assert_not Grocery.exists?(user: users(:one), name: 'Spinach')

    visit past_groceries_path
    assert_selector 'h1', text: 'Past grocery list items'
    assert_text 'Mangoes'
    assert_text 'Milk'
    assert_selector 'li.groceries__item svg.dib'
    text_decoration = evaluate_script(<<~JS.squish)
      Array.from(document.querySelectorAll('li.groceries__item'))
        .find(el => el.textContent.includes('Milk'))
        .style.textDecoration
    JS
    assert_includes text_decoration, 'line-through'
  ensure
    Grocery.where(user: users(:one), name: %w[Milk Spinach]).destroy_all
  end
end
