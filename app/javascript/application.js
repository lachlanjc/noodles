import $ from 'jquery'
import Rails from '@rails/ujs'
import * as Turbo from '@hotwired/turbo'

import { initModals } from './modals'
import { initGlobal } from './global'
import { initPasskeys } from './passkeys'

window.$ = window.jQuery = $
window.Rails = Rails
window.Turbo = Turbo
Turbo.setFormMode('off')

Rails.start()

$.ajaxPrefilter((options, _originalOptions, xhr) => {
  if (!options.crossDomain) {
    const token = $('meta[name="csrf-token"]').attr('content')
    if (token) xhr.setRequestHeader('X-CSRF-Token', token)
  }
})

initModals($)
const N = initGlobal($)
initPasskeys()

N.toggleMenu = m => {
  const content = $(m).find('[data-behavior~=menu_content]')
  const isOpen = $(m).attr('aria-expanded') === 'true'
  if (isOpen) {
    content.stop(true, true).slideUp(50)
  } else {
    content.stop(true, true).show()
  }
  $(m).attr('aria-expanded', !isOpen)
}

N.addGroceries = el => {
  const t = $(el).text().trim()
  const p =
    "class='add-grocery sans tooltipped tooltipped--n' aria-label='Add to your grocery list'"
  if (!N.exists($(el).find(N.s('add_grocery')))) {
    $(el)
      .append(`<div data-behavior='add_grocery' ${p} data-value='${t}'></div>`)
      .find('[data-behavior~=add_grocery]')
  }
}

N.getFontSize = () => Number($('html').css('font-size').replace('px', ''))

N.changeFontSize = a => {
  $('html').css('font-size', N.getFontSize() + a)
}

function clipboardReset(t) {
  t.text('Copied!')
  setTimeout(() => t.text('Copy'), 1500)
}

// Bind delegated document listeners once so Turbo navigation never stacks handlers
$(document).on('click', e => {
  const o = $(N.openMenuSelector)
  const c = $(e.target).closest('[data-behavior~=menu_toggle]')
  if (o.length > 0 || c.length > 0) {
    N.toggleMenu(o.length > 0 ? o : c)
  }
})

$(document).on('keydown', e => {
  // Close popover menus on esc
  if (e.keyCode === 27 && $(N.openMenuSelector).length > 0) {
    N.toggleMenu($(N.openMenuSelector))
  }
})

function copyText(text) {
  if (navigator.clipboard && navigator.clipboard.writeText && window.isSecureContext) {
    return navigator.clipboard.writeText(text)
  }
  return new Promise((resolve, reject) => {
    const textarea = document.createElement('textarea')
    textarea.value = text
    textarea.style.position = 'fixed'
    textarea.style.opacity = '0'
    document.body.appendChild(textarea)
    textarea.select()
    try {
      document.execCommand('copy') ? resolve() : reject(new Error('copy failed'))
    } catch (err) {
      reject(err)
    } finally {
      textarea.remove()
    }
  })
}

$(document).on('click', '[data-behavior~=copy]', function onCopyClick(e) {
  e.preventDefault()
  const trigger = $(this)
  const text = trigger.attr('data-clipboard-text')
  if (!text) return
  copyText(text).then(() => clipboardReset(trigger))
})

$(document).on('click', '[data-behavior~=flash]', function onFlashClick() {
  $(this).fadeOut('fast')
})

$(document).on('keydown', 'action, [data-behavior~=r_fav]', function onKeyTrigger(e) {
  if (e.keyCode === 32 || e.keyCode === 13) {
    $(this).click()
  }
})

$(document).on(
  'ajax:success',
  '[data-behavior~=inline_signup_form]',
  function onSignupSuccess() {
    const t = $(this)
    const b = $('[data-behavior~=inline_signup_btn]')
    if (b.length) {
      b.blur()
      b.hide()
      b.parent().append('<p class="blue b">Signed up! Thanks 😊</p>')
    }
    t.closest('.modal').find('[data-behavior~=modal_close]').click()
    const u = window.location.pathname
    const r = u.includes('explore')
      ? () => location.reload()
      : () => {
          window.location = '/recipes'
        }
    setTimeout(r, 600)
  }
)

$(document).on('ajax:error', '[data-behavior~=inline_signup_form]', function onSignupError() {
  $(this).toggleClass('busy busy--large mx-auto bg-darken-1 border rounded pvm mt2 tc')
  $('[data-behavior~=inline_signup_error]').toggleClass('dn')
})

$(document).on('click', '[data-behavior~=print]', () => {
  window.print()
})

$(document).on('click', '[data-behavior~=add_grocery]', function onAddGrocery() {
  const t = $(this)
  $.post('/groceries', { grocery: { name: t.data('value') } }, () => {
    t.addClass('add-grocery--done')
    t.attr('aria-label', 'Added!')
  })
})

$(document).on('click', '[data-behavior~=grocery_suggestion]', function onGrocerySuggestion() {
  N.updateGroceryName($(this).text(), false)
})

$(document).on('click', '[data-behavior~=autoselect]', e => {
  const t = e.target
  t.selectionStart = 0
  t.selectionEnd = 999
})

$(document).on('click', '[data-behavior~=photo_button]', () => {
  const field = $('[data-behavior~=photo_field]')[0]
  if (field) field.click()
})

$(document).on('click', '[data-behavior~=remove_current_photo]', function onRemovePhoto() {
  const t = $(this)
  const d = t.find('[data-behavior~=description]')
  const p = N.s('editor_photo_preview')
  d.text('Removing photo...')
  const v = 'blur(1px) grayscale(1)'
  p.css({ filter: v, '-webkit-filter': v })
  $('[data-behavior~=photo_field]').val(null)
  $.get($(this).data('href'), () => {
    d.text('Removed!')
    N.s('editor_photo_cont').hide(256, () => p.attr('style', ''))
    t.hide('slow')
  })
  N.s('recipe_errors').hide(256)
})

$(document).on('click', '[data-behavior~=font_dec]', () => {
  N.changeFontSize(-2)
})

$(document).on('click', '[data-behavior~=font_inc]', () => {
  N.changeFontSize(2)
})

$(document).on('click', '[data-behavior~=checklist_item]', function onChecklistClick() {
  $(this).toggleClass('checked')
})

$(document).on('submit', '[data-behavior~=clip_form]', () => {
  N.track('clips-recipe', { URL: N.s('clip_url').val() })
})

$(document).on('click', '.stripe-button-el', () => {
  N.track('clicks-subscribe', {})
})

$(document).on('turbo:load', () => {
  // Keep permanent navbar active tab in sync across Turbo visits
  const path = window.location.pathname
  document.querySelectorAll('#app-nav .nav__tab').forEach(tab => {
    const href = tab.getAttribute('href')
    const active = href && (path === href || path.startsWith(`${href}/`))
    tab.setAttribute('aria-current', active ? 'true' : 'false')
  })
  N.user = $('body').data('user')
  N.signed_in = typeof N.user === 'number' && !Number.isNaN(N.user)
  N.anonymous = !N.signed_in
  N.my_object = (N.signed_in && N.user === N.object_user) || false

  N.s('flash').delay(5).fadeOut('fast')

  window.totalModalize()

  $('[data-behavior~=inline_signup_form]').on(
    'ajax:beforeSend',
    function onInlineSignupBeforeSend() {
      const t = $(this)
      t.html(null)
      t.toggleClass('busy busy--large mx-auto')
      t.find('[data-behavior~=hide_on_inline_submit]').hide()
    }
  )

  $('[data-behavior~=r_fav_trigger]').on('change', function onFavChange() {
    $(this)[0].form.submit()
  })

  // Add preview to embed modal, but only on the first open per page visit
  $(document)
    .off('click.embed_trigger')
    .one('click.embed_trigger', '[data-behavior~=embed_trigger]', () => {
      $('#embed').append($('#embed [data-behavior~=copy]').data('clipboard-text'))
      $('.section-header').show(0)
    })

  if (N.signed_in) {
    for (const li of N.s('recipe_ingredients').find('li').toArray()) {
      N.addGroceries(li)
    }
  }

  const pn = window.location.pathname
  $(document).off('.recipe_colls')
  if (N.theres('recipe_colls_container') && pn.includes('/recipes/')) {
    if (N.s('recipe_colls_container').data('user') === N.user) {
      $.get(`${pn.replace('/edit', '')}/collections`, html => {
        N.s('recipe_colls_container').html(html)
        N.s('recipe_colls_inactive').hide(0)
        $(document).off('.recipe_colls')
        if (pn.includes('/edit')) {
          N.s('recipe_colls_submit').remove()
          N.s('recipe_add_colls').hide()
          N.s('recipe_colls_inactive').show()
          $(document).on('change.recipe_colls', '[data-behavior~=recipe_colls_check]', () => {
            const form = N.s('recipe_colls_form')[0]
            if (form) Rails.fire(form, 'submit')
          })
        }
        $(document).on('click.recipe_colls', '[data-behavior~=recipe_add_colls]', () => {
          N.s('recipe_add_colls').fadeOut('fast')
          N.s('recipe_colls_inactive').fadeIn('fast')
        })
        $(document).on('change.recipe_colls', '[data-behavior~=recipe_colls_check]', () => {
          N.s('recipe_colls_submit').fadeIn('fast')
        })
        $(document).on(
          'ajax:error.recipe_colls',
          '[data-behavior~=recipe_colls_form]',
          (one, two) => {
            N.s('recipe_colls_form').find('input[type=submit]').text('!!!!')
            console.error(one, two)
          }
        )
        $(document).on(
          'ajax:success.recipe_colls',
          '[data-behavior~=recipe_colls_form]',
          () => {
            N.s('recipe_colls_submit').fadeOut('fast')
          }
        )
      })
    }
  }

  // Switch .dn for inline style (prevents flash on load)
  N.s('rehide').hide().removeClass('dn')

  // Show when in various user states - conditionally fill in cached pages
  if (N.anonymous) N.s('show_if_anonymous').removeClass('dn')
  if (N.signed_in) N.s('show_if_signed_in').removeClass('dn')
  if (!N.signed_in) N.s('show_unless_mine').removeClass('dn')
  if (N.my_object) N.s('show_if_my_object').removeClass('dn')

  if (N.theres('autoselect')) {
    N.s('autoselect').focus().select()
  }

  $('[data-behavior~=photo_field]').on('change', function onPhotoChange() {
    const d = N.s('photo_button').find('[data-behavior~=description]')
    const match = this.value.match(/[^/\\]+$/)
    if (match) d.text(match[0])
    N.s('recipe_errors').hide(256)
    const fileInput = document.querySelector('[data-behavior~=photo_field]')
    const f = fileInput && fileInput.files && fileInput.files[0]
    if (f) {
      const r = new FileReader()
      r.addEventListener(
        'load',
        () => {
          $('[data-behavior~=editor_photo]').animate({ height: 64 }, 150, () => {
            $('[data-behavior~=editor_photo_preview]').attr('src', r.result)
            $('[data-behavior~=editor_photo_cont]').show()
          })
        },
        false
      )
      r.readAsDataURL(f)
    }
  })

  if (N.theres('font_dec')) {
    $('html').css('font-size', 16)
  }

  $('[data-behavior~=cook_photo_field]').on('change', function onCookPhotoChange() {
    $(this)[0].form.submit()
  })
})
