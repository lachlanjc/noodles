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

  test 'recipe edit mounts Tiptap composers, supports markdown preview and paste, and saves updates' do
    recipe = Recipe.create!(
      title: 'Draft Cheese',
      description: 'Draft desc',
      ingredients: 'Cheese',
      instructions: '1. Eat the cheese.',
      user: users(:one)
    )
    sign_in users(:one)
    visit edit_recipe_path(recipe)

    assert_selector '.tiptap', count: 4
    assert_selector '#recipe_instructions .tiptap ol li', text: 'Eat the cheese.'
    assert_selector '#recipe_ingredients .tiptap', text: 'Cheese'

    # Live markdown visual preview when typing
    notes_editor = find('#recipe_notes .tiptap')
    notes_editor.click
    notes_editor.send_keys('# Tip', :enter, '**Serve warm**')
    assert_selector '#recipe_notes .tiptap h1', text: 'Tip'
    assert_selector '#recipe_notes .tiptap strong', text: 'Serve warm'

    # Copy serializes selection back to Markdown text/plain
    notes_editor.send_keys([:control, 'a'])
    copied_markdown = evaluate_script(<<~JS)
      (() => {
        const el = document.querySelector('#recipe_notes .tiptap');
        const dt = new DataTransfer();
        const evt = new ClipboardEvent('copy', { clipboardData: dt, bubbles: true, cancelable: true });
        el.dispatchEvent(evt);
        return dt.getData('text/plain');
      })()
    JS
    assert_includes copied_markdown, '# Tip'
    assert_includes copied_markdown, '**Serve warm**'

    # Strip pasted HTML styles while parsing pasted markdown
    execute_script(<<~JS)
      const el = document.querySelector('#recipe_description .tiptap');
      const dt = new DataTransfer();
      dt.setData('text/html', '<span style="color: red; font-size: 40px;">Ignored HTML</span>');
      dt.setData('text/plain', 'Fresh **mozzarella**');
      const evt = new ClipboardEvent('paste', { clipboardData: dt, bubbles: true, cancelable: true });
      el.dispatchEvent(evt);
    JS
    assert_selector '#recipe_description .tiptap strong', text: 'mozzarella'
    assert_no_selector '#recipe_description .tiptap span[style]'

    fill_in 'recipe_title', with: 'Even Better Cheese'
    click_button 'Save'

    assert_selector 'h1', text: 'Even Better Cheese'
    assert_selector '[data-react-class="FlashContainer"] [data-behavior="flash"]', text: 'Saved!', visible: :all
    recipe.reload
    assert_equal 'Even Better Cheese', recipe.title
    assert_includes recipe.notes, '# Tip'
    assert_includes recipe.notes, '**Serve warm**'
    assert_includes recipe.description, '**mozzarella**'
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

  test 'landing page modal, explore masonry preview, and jQuery AJAX CSRF header work via Propshaft and esbuild' do
    visit root_path

    assert_selector 'h1', text: 'Cook with superpowers.'
    assert evaluate_script('document.querySelector("link[rel=stylesheet][href*=\\"/assets/home-\\"]") !== null')
    assert evaluate_script('document.querySelector("script[src*=\\"/assets/home-\\"]") !== null')

    find('a[href="#signup"]', text: 'Try Noodles').click
    assert_selector '#signup', visible: true
    find('body').send_keys(:escape)
    assert_no_selector '#signup', visible: true

    stub_recipe_scrapes!
    stub_request(:get, %r{\Ahttps?://cooking\.nytimes\.com/search}).to_return(
      status: 200,
      body: <<~HTML,
        <div id="search-results">
          <div class="recipe-card">
            <a href="/recipes/1016717-the-best-clam-chowder">
              <h3>The Best Clam Chowder</h3>
              <p>Warm and creamy.</p>
              <span class="cooking-time">45 minutes</span>
              <img data-src="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=" />
            </a>
          </div>
        </div>
      HTML
      headers: { 'Content-Type' => 'text/html; charset=utf-8' }
    )

    sign_in users(:one)
    visit explore_path

    assert_selector 'h1', text: 'Noodles Explore'
    assert evaluate_script('document.querySelector("link[rel=stylesheet][href*=\\"/assets/application-\\"]") !== null')
    assert evaluate_script('document.querySelector("script[src*=\\"/assets/application-\\"]") !== null')
    assert evaluate_script('typeof window.$ === "function" && typeof window._ === "function" && typeof window.N === "object" && typeof window.Turbolinks === "object" && typeof window.Rails === "object"')

    csrf_check = evaluate_script(<<~JS)
      (() => {
        let meta = document.querySelector('meta[name="csrf-token"]');
        let injectedMeta = false;
        if (!meta) {
          meta = document.createElement('meta');
          meta.name = 'csrf-token';
          meta.content = 'phase5-csrf-test-token';
          document.head.appendChild(meta);
          injectedMeta = true;
        }
        const expected = meta.content;
        let sentToken = null;
        const origSetHeader = XMLHttpRequest.prototype.setRequestHeader;
        XMLHttpRequest.prototype.setRequestHeader = function(name, value) {
          if (name.toLowerCase() === 'x-csrf-token') sentToken = value;
          return origSetHeader.apply(this, arguments);
        };
        try {
          window.$.ajax({ url: '/recipes.json', method: 'GET', async: false });
        } finally {
          XMLHttpRequest.prototype.setRequestHeader = origSetHeader;
          if (injectedMeta) meta.remove();
        }
        return Boolean(expected) && sentToken === expected;
      })()
    JS
    assert csrf_check, 'Expected $.ajaxPrefilter to send X-CSRF-Token matching meta[name="csrf-token"]'

    find('[data-behavior~=explore_search_field]').set('clam')
    execute_script("window.$('[data-behavior~=explore_search_field]').trigger('keypress')")

    assert_selector '[data-behavior~=explore_masonry_grid] [data-behavior~=explore_result_item]', text: 'The Best Clam Chowder'
    assert_equal 'absolute', evaluate_script("document.querySelector('[data-behavior~=explore_result_item]').style.position")

    find('[data-behavior~=explore_preview]').click
    assert_selector '#preview', visible: true
    assert_selector '[data-behavior~=explore_preview_title]', text: 'The Best Clam Chowder'
    assert_selector '[data-behavior~=explore_preview_body]', text: 'clams'

    find('#preview [data-behavior~=modal_close]').click
    assert_no_selector '#preview', visible: true
  end

  test 'Active Storage recipe and collection photo uploads render cleanly across show, cook, share, and CollectionHeader' do
    png_bytes = [
      '89504E470D0A1A0A0000000D49484452000000010000000108060000001F15C489',
      '0000000A49444154789C63000100000500010D0A2DB40000000049454E44AE426082'
    ].join.scan(/../).map { |x| x.to_i(16) }.pack('C*')

    png_file = Tempfile.new(['system_photo', '.png'])
    png_file.binmode
    png_file.write(png_bytes)
    png_file.rewind

    recipe = Recipe.create!(
      title: 'System Photo Recipe',
      description: 'Testing Active Storage photo upload',
      ingredients: 'Pasta',
      instructions: '1. Boil water.',
      user: users(:one)
    )
    collection = Collection.create!(
      name: 'System Photo Collection',
      description: 'Testing collection cover photo',
      user: users(:one)
    )

    sign_in users(:one)

    visit edit_recipe_path(recipe)
    attach_file 'recipe_img', png_file.path, make_visible: true
    assert_selector '[data-behavior~=editor_photo_cont]', visible: true
    click_button 'Save'

    assert_selector 'header.image-header'
    assert_selector 'h1', text: 'System Photo Recipe'
    assert recipe.reload.img.attached?
    assert_equal [1, 1], evaluate_async_script(<<~JS)
      const done = arguments[arguments.length - 1];
      const img = document.querySelector('#photo img');
      if (!img) return done([0, 0]);
      if (img.complete && img.naturalWidth > 0) return done([img.naturalWidth, img.naturalHeight]);
      img.addEventListener('load', () => done([img.naturalWidth, img.naturalHeight]), { once: true });
      img.addEventListener('error', () => done([-1, -1]), { once: true });
    JS

    visit cook_recipe_path(recipe)
    assert_selector 'img.mx-auto.rounded'
    assert_equal [1, 1], evaluate_async_script(<<~JS)
      const done = arguments[arguments.length - 1];
      const img = document.querySelector('img.mx-auto.rounded');
      if (!img) return done([0, 0]);
      if (img.complete && img.naturalWidth > 0) return done([img.naturalWidth, img.naturalHeight]);
      img.addEventListener('load', () => done([img.naturalWidth, img.naturalHeight]), { once: true });
      img.addEventListener('error', () => done([-1, -1]), { once: true });
    JS

    visit collection_path(collection)
    assert_selector '[data-react-class="CollectionPage"]'
    find('a[href="#edit"]', text: 'Edit').click
    assert_selector '#edit', visible: true
    within('#edit') do
      attach_file 'collection_photo', png_file.path, make_visible: true
      click_button 'Save'
    end

    assert_no_selector '#edit', visible: true
    assert_selector '[data-react-class="CollectionPage"] header.image-header[style*="/rails/active_storage/blobs/redirect/"]'
    assert collection.reload.photo.attached?
    expected_coll_url = collection.image_url
    header_bg = evaluate_script("getComputedStyle(document.querySelector('[data-react-class=\"CollectionPage\"] header.image-header')).backgroundImage")
    assert_includes header_bg, expected_coll_url

    sign_out users(:one)
    visit share_path(recipe.shared_id)
    assert_selector 'header.image-header'
    assert_selector 'h1', text: 'System Photo Recipe'
    assert_equal [1, 1], evaluate_async_script(<<~JS)
      const done = arguments[arguments.length - 1];
      const img = document.querySelector('#photo img');
      if (!img) return done([0, 0]);
      if (img.complete && img.naturalWidth > 0) return done([img.naturalWidth, img.naturalHeight]);
      img.addEventListener('load', () => done([img.naturalWidth, img.naturalHeight]), { once: true });
      img.addEventListener('error', () => done([-1, -1]), { once: true });
    JS
  ensure
    recipe&.img&.purge
    collection&.photo&.purge
    recipe&.destroy
    collection&.destroy
    png_file&.close!
  end
end
