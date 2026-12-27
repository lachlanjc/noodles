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
    assert_selector 'nav .menu__content a[href="#help"][data-behavior="modal_trigger"]', text: 'Help & feedback', visible: :all
    assert_selector '#help a[href="mailto:noodles@lachlanjc.com"]', text: 'Email', visible: :all
    assert_selector '#help a[href="https://bsky.app/profile/lachlanjc.com"]', text: 'Bluesky', visible: :all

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
    select_all_key = RUBY_PLATFORM.include?('darwin') ? :meta : :control
    notes_editor.send_keys([select_all_key, 'a'])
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

    assert_selector 'h1', text: 'Grocery list'
    assert_text 'Carrots'
    form_before_list = evaluate_script(<<~JS.squish)
      (() => {
        const form = document.querySelector('form[action="/groceries"]');
        const list = document.querySelector('ul.groceries');
        return Boolean(form && list && (form.compareDocumentPosition(list) & Node.DOCUMENT_POSITION_FOLLOWING));
      })()
    JS
    assert form_before_list, 'Expected grocery add form to appear before the grocery list'

    grocery_input = find('#grocery_name')
    grocery_input.set('ban')
    assert_selector '[data-behavior="grocery_suggestion"]', text: 'Bananas'

    grocery_input.set('Milk')
    click_button 'Add'

    assert_selector 'li.groceries__item', text: 'Milk'
    milk = Grocery.find_by!(user: users(:one), name: 'Milk')

    # Clicking a grocery item runs native onclick -> synchronous React setState + XHR PATCH (204 No Content),
    # leaving the item struck through in place so accidental taps can be undone before reload.
    milk_item = find('li.groceries__item', text: 'Milk')
    milk_item.find('span', text: 'Milk').click
    assert_selector 'li.groceries__item[style*="line-through"]', text: 'Milk'
    assert_not_nil milk.reload.completed_at

    find('#grocery_name').set('Spinach')
    click_button 'Add'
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

  test 'landing page modal, explore masonry preview, and jQuery AJAX CSRF header work via Propshaft and Bun' do
    visit root_path

    assert_selector 'h1', text: 'Cook with superpowers.'
    assert evaluate_script('document.querySelector("link[rel=stylesheet][href*=\\"/assets/home-\\"]") !== null')
    assert evaluate_script('document.querySelector("script[src*=\\"/assets/home-\\"]") !== null')

    find('a[href="#signup"]', text: 'Try Noodles').click
    assert_selector '#signup', visible: true
    find('body').send_keys(:escape)
    assert_no_selector '#signup', visible: true

    stub_recipe_scrapes!
    inline_png = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII='

    epicurious_search_state = {
      transformed: {
        search: {
          items: [
            {
              contentType: 'recipe',
              dangerousHed: 'Sheet-Pan Grilled Cheese',
              dangerousDek: 'Crispy and buttery.',
              url: '/recipes/food/views/sheet-pan-grilled-cheese-56390006',
              image: { sources: { md: { url: inline_png } } }
            }
          ]
        }
      }
    }
    stub_request(:get, %r{\Ahttps://www\.epicurious\.com/search}).to_return(
      status: 200,
      body: "<html><body><script>window.__PRELOADED_STATE__ = #{epicurious_search_state.to_json};</script></body></html>",
      headers: { 'Content-Type' => 'text/html; charset=utf-8' }
    )

    nyt_search_data = {
      props: {
        pageProps: {
          results: [
            {
              type: 'recipe',
              title: 'Perfect Buttermilk Pancakes',
              url: '/recipes/1018180-perfect-buttermilk-pancakes',
              time: '10 minutes',
              contentAttribution: { cardByline: 'Alison Roman' },
              image: { src: { card: inline_png } }
            }
          ]
        }
      }
    }
    stub_request(:get, %r{\Ahttps://cooking\.nytimes\.com/search}).to_return(
      status: 200,
      body: "<html><body><script id=\"__NEXT_DATA__\" type=\"application/json\">#{nyt_search_data.to_json}</script></body></html>",
      headers: { 'Content-Type' => 'text/html; charset=utf-8' }
    )
    stub_request(:get, 'https://cooking.nytimes.com/recipes/1018180-perfect-buttermilk-pancakes')
      .to_return(status: 403, body: 'DataDome')

    sign_in users(:one)
    visit explore_path

    assert_selector 'h1', text: 'Noodles Explore'
    assert evaluate_script('document.querySelector("link[rel=stylesheet][href*=\\"/assets/application-\\"]") !== null')
    assert evaluate_script('document.querySelector("script[src*=\\"/assets/application-\\"]") !== null')
    assert evaluate_script('typeof window.$ === "function" && typeof window._ === "function" && typeof window.N === "object" && typeof window.Turbo === "object" && typeof window.Rails === "object"')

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

    # Epicurious is active by default
    find('[data-behavior~=explore_search_field]').set('cheese')
    execute_script("window.$('[data-behavior~=explore_search_field]').trigger('keypress')")

    assert_selector '[data-behavior~=explore_masonry_grid] [data-behavior~=explore_result_item]', text: 'Sheet-Pan Grilled Cheese'
    assert_equal 'absolute', evaluate_script("document.querySelector('[data-behavior~=explore_result_item]').style.position")

    find('[data-behavior~=explore_preview]').click
    assert_selector '#preview', visible: true
    assert_selector '[data-behavior~=explore_preview_title]', text: 'Sheet-Pan Grilled Cheese'
    assert_selector '[data-behavior~=explore_preview_description]', text: 'Source: Epicurious'
    assert_selector '[data-behavior~=explore_preview_body]', text: 'sharp cheddar cheese'
    assert_selector '[data-behavior~=explore_clip_from_preview]', visible: true

    find('#preview [data-behavior~=modal_close]').click
    assert_no_selector '#preview', visible: true

    # Switch source to NYT Cooking and verify graceful blocked-preview fallback
    find('[data-behavior~=explore_src_pick][data-src-name="nyt"]').click
    assert_selector '[data-behavior~=explore_masonry_grid] [data-behavior~=explore_result_item]', text: 'Perfect Buttermilk Pancakes'

    find('[data-behavior~=explore_preview]').click
    assert_selector '#preview', visible: true
    assert_selector '[data-behavior~=explore_preview_description]', text: 'Source: NYT Cooking'
    assert_selector '[data-behavior~=explore_preview_unavailable]'
    assert_no_selector '[data-behavior~=explore_clip_from_preview]', visible: true

    find('#preview [data-behavior~=modal_close]').click
    assert_no_selector '#preview', visible: true
  end

  test 'settings page lists, creates, copies with 3s checkmark tooltip, and deletes API keys' do
    existing = users(:one).api_tokens.create!(name: 'Existing CLI')
    sign_in users(:one)
    visit settings_path

    assert_selector 'h2', text: 'API keys'
    existing_item = find('[data-behavior="api_key_item"]', text: 'Existing CLI')
    assert_text "#{existing.token_prefix}…"
    within(existing_item) do
      assert_no_selector 'button[aria-label*="Copy"]'
      assert_selector 'button[aria-label="Delete key"]'
    end

    within('[data-behavior="api_keys"]') do
      fill_in 'New key name', with: 'Raycast'
      click_button 'Add'
    end

    assert_selector '[data-behavior="api_key_item"]', text: 'Raycast'
    assert_text 'Copy your new key now'

    created = users(:one).api_tokens.find_by!(name: 'Raycast')
    raycast_item = find('[data-behavior="api_key_item"]', text: 'Raycast')
    token_code = raycast_item.find('code')
    refute_includes token_code[:class].to_s.split, 'truncate'
    displayed_token = token_code.text
    assert displayed_token.start_with?('ndl_')
    assert_equal ApiToken.digest(displayed_token), created.token_digest

    execute_script(<<~JS)
      window.__copiedText = null;
      if (window.Clipboard && Clipboard.prototype) {
        Object.defineProperty(Clipboard.prototype, 'writeText', {
          configurable: true,
          value: function(text) {
            window.__copiedText = text;
            return Promise.resolve();
          }
        });
      } else {
        Object.defineProperty(navigator, 'clipboard', {
          configurable: true,
          value: {
            writeText: function(text) {
              window.__copiedText = text;
              return Promise.resolve();
            }
          }
        });
      }
    JS

    copy_btn = raycast_item.find('button[aria-label="Copy key"]')
    copy_btn.click

    assert_selector '[data-behavior="api_key_item"] button[data-copied="true"][aria-label="Copied!"].green'
    assert_equal displayed_token, evaluate_script('window.__copiedText')

    # Reverts back from Copied! after 3s
    using_wait_time(5) do
      assert_selector '[data-behavior="api_key_item"] button[data-copied="false"][aria-label="Copy key"]'
    end

    raycast_item.find('button[aria-label="Delete key"]').click
    assert_no_selector '[data-behavior="api_key_item"]', text: 'Raycast'
    assert_not ApiToken.exists?(created.id)
  ensure
    users(:one).api_tokens.where(name: ['Existing CLI', 'Raycast']).destroy_all
  end

  test 'recipe list defaults to grid view, supports toggling, grouping, persistence, and hides grouping on share pages' do
    extra = Recipe.create!(
      title: 'Zesty Pasta',
      description: 'Quick pasta.',
      ingredients: 'Pasta',
      instructions: '1. Boil.',
      source: 'https://www.bonappetit.com/recipe/zesty-pasta',
      author: 'Samin Nosrat',
      collections: [collections(:one).id.to_s],
      user: users(:one)
    )
    second_ba = Recipe.create!(
      title: 'Simple Pasta',
      description: 'Another pasta.',
      ingredients: 'Pasta',
      instructions: '1. Simmer.',
      source: 'Bon Appétit, May 2024',
      author: 'Samin Nosrat',
      user: users(:one)
    )
    sign_in users(:one)
    visit recipes_path
    execute_script("window.localStorage.removeItem('noodles:recipeListGroupBy'); window.localStorage.removeItem('noodles:recipeListView')")
    visit recipes_path

    # Defaults to grid view with Source grouping
    assert_selector 'ul.recipe-grid li.recipe-card[data-recipe-id]', text: 'Zesty Pasta'
    assert_selector 'ul.recipe-list button.recipe-group__trigger', text: 'bonappetit.com'
    assert_selector 'ul.recipe-list button.recipe-group__trigger img[src*="google.com/s2/favicons?domain=bonappetit.com"]'

    # Toggle to list view and back to grid view
    find('button[aria-label="List view"]').click
    assert_equal 'list', evaluate_script("window.localStorage.getItem('noodles:recipeListView')")
    assert_no_selector 'ul.recipe-grid'
    find('button[aria-label="Grid view"]').click
    assert_equal 'grid', evaluate_script("window.localStorage.getItem('noodles:recipeListView')")
    assert_selector 'ul.recipe-grid li.recipe-card'

    # Author search auto-expands matching groups
    search_input = find('input[inputmode="search"]')
    search_input.set('Samin Nosrat')
    assert_text 'Zesty Pasta'
    assert_text 'Simple Pasta'
    search_input.set('')

    # Switch to Author grouping and verify count (>1) next to label and collapse/expand
    find('action[aria-label="Group by"]').click
    find('popmenu a', text: 'Author').click

    author_heading = find('ul.recipe-list button.recipe-group__trigger', text: 'Samin Nosrat')
    within(author_heading) do
      assert_selector 'span', text: '2'
    end
    author_heading.click
    assert_selector 'ul.recipe-list button.recipe-group__trigger[aria-expanded="false"]', text: 'Samin Nosrat'
    assert_no_selector '.recipe-group__panel[data-open]', text: 'Zesty Pasta'
    author_heading.click
    assert_selector 'ul.recipe-list button.recipe-group__trigger[aria-expanded="true"]', text: 'Samin Nosrat'
    assert_selector '.recipe-group__panel[data-open]', text: 'Zesty Pasta'

    # Persists in localStorage across reload
    assert_equal 'author', evaluate_script("window.localStorage.getItem('noodles:recipeListGroupBy')")
    visit recipes_path
    assert_selector 'ul.recipe-list button.recipe-group__trigger', text: 'Samin Nosrat'

    # Hidden on public collection share pages (which also default to grid view)
    sign_out users(:one)
    visit coll_share_path(collections(:one).shared_id)
    assert_selector 'ul.recipe-grid li.recipe-card'
    assert_no_selector 'action[aria-label="Group by"]'
    assert_no_selector 'ul.recipe-list button.recipe-group__trigger'
  ensure
    extra&.destroy
    second_ba&.destroy
  end
end
