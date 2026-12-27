import * as Turbo from '@hotwired/turbo'

import { initModals } from './modals'
import { ajaxHeaders, csrfToken, hide, initGlobal, show } from './global'
import { initPasskeys } from './passkeys'

window.Turbo = Turbo
Turbo.setFormMode('off')

initModals()
const N = initGlobal()
initPasskeys()

const submitRemoteForm = form =>
  fetch(form.action, {
    method: (form.getAttribute('method') || 'POST').toUpperCase(),
    headers: ajaxHeaders(),
    body: new FormData(form)
  })

N.toggleMenu = menu => {
  if (!menu) return
  const content = menu.querySelector('[data-behavior~=menu_content]')
  const isOpen = menu.getAttribute('aria-expanded') === 'true'
  if (content) content.style.display = isOpen ? 'none' : 'block'
  menu.setAttribute('aria-expanded', String(!isOpen))
}

N.addGroceries = el => {
  if (!el || el.querySelector('[data-behavior~=add_grocery]')) return
  const div = document.createElement('div')
  div.setAttribute('data-behavior', 'add_grocery')
  div.className = 'add-grocery sans tooltipped tooltipped--n'
  div.setAttribute('aria-label', 'Add to your grocery list')
  div.setAttribute('data-value', el.textContent.trim())
  el.appendChild(div)
}

N.getFontSize = () => Number(getComputedStyle(document.documentElement).fontSize.replace('px', ''))

N.changeFontSize = delta => {
  document.documentElement.style.fontSize = `${N.getFontSize() + delta}px`
}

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

function submitMethodLink(link) {
  const method = (link.getAttribute('data-method') || 'POST').toLowerCase()
  const form = document.createElement('form')
  form.method = 'POST'
  form.action = link.getAttribute('href')
  form.style.display = 'none'

  const methodInput = document.createElement('input')
  methodInput.type = 'hidden'
  methodInput.name = '_method'
  methodInput.value = method
  form.appendChild(methodInput)

  const token = csrfToken()
  if (token) {
    const csrfInput = document.createElement('input')
    csrfInput.type = 'hidden'
    csrfInput.name = 'authenticity_token'
    csrfInput.value = token
    form.appendChild(csrfInput)
  }

  document.body.appendChild(form)
  form.submit()
}

// Lightweight delegated handlers (replaces jQuery + @rails/ujs)
document.addEventListener('click', e => {
  const target = e.target
  if (!(target instanceof Element)) return

  // data-confirm on links and buttons
  const confirmEl = target.closest('[data-confirm]')
  if (confirmEl && !window.confirm(confirmEl.getAttribute('data-confirm'))) {
    e.preventDefault()
    e.stopPropagation()
    return
  }

  // data-method="delete" links
  const methodLink = target.closest('a[data-method]')
  if (methodLink) {
    e.preventDefault()
    submitMethodLink(methodLink)
    return
  }

  // Popover menus
  const openMenu = document.querySelector(N.openMenuSelector)
  const toggle = target.closest('[data-behavior~=menu_toggle]')
  if (openMenu || toggle) {
    N.toggleMenu(openMenu || toggle)
  }

  const copyTrigger = target.closest('[data-behavior~=copy]')
  if (copyTrigger) {
    e.preventDefault()
    const text = copyTrigger.getAttribute('data-clipboard-text')
    if (!text) return
    copyText(text).then(() => {
      copyTrigger.textContent = 'Copied!'
      setTimeout(() => {
        copyTrigger.textContent = 'Copy'
      }, 1500)
    })
    return
  }

  const flash = target.closest('[data-behavior~=flash]')
  if (flash) {
    hide(flash)
    return
  }

  if (target.closest('[data-behavior~=print]')) {
    window.print()
    return
  }

  const addGrocery = target.closest('[data-behavior~=add_grocery]')
  if (addGrocery) {
    fetch('/groceries', {
      method: 'POST',
      headers: ajaxHeaders({ 'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8' }),
      body: new URLSearchParams({ 'grocery[name]': addGrocery.dataset.value || '' })
    }).then(res => {
      if (res.ok) {
        addGrocery.classList.add('add-grocery--done')
        addGrocery.setAttribute('aria-label', 'Added!')
      }
    })
    return
  }

  const suggestion = target.closest('[data-behavior~=grocery_suggestion]')
  if (suggestion && typeof N.updateGroceryName === 'function') {
    N.updateGroceryName(suggestion.textContent, false)
    return
  }

  if (target.matches('[data-behavior~=autoselect]')) {
    target.selectionStart = 0
    target.selectionEnd = 999
    return
  }

  if (target.closest('[data-behavior~=photo_button]')) {
    N.s('photo_field')?.click()
    return
  }

  const removePhoto = target.closest('[data-behavior~=remove_current_photo]')
  if (removePhoto) {
    const desc = removePhoto.querySelector('[data-behavior~=description]')
    const preview = N.s('editor_photo_preview')
    if (desc) desc.textContent = 'Removing photo...'
    if (preview) {
      preview.style.filter = 'blur(1px) grayscale(1)'
      preview.style.webkitFilter = 'blur(1px) grayscale(1)'
    }
    const field = N.s('photo_field')
    if (field) field.value = ''
    fetch(removePhoto.dataset.href, { headers: ajaxHeaders() }).then(() => {
      if (desc) desc.textContent = 'Removed!'
      hide(N.s('editor_photo_cont'))
      if (preview) preview.removeAttribute('style')
      hide(removePhoto)
    })
    hide(N.s('recipe_errors'))
    return
  }

  if (target.closest('[data-behavior~=font_dec]')) {
    N.changeFontSize(-2)
    return
  }

  if (target.closest('[data-behavior~=font_inc]')) {
    N.changeFontSize(2)
    return
  }

  const checklistItem = target.closest('[data-behavior~=checklist_item]')
  if (checklistItem) {
    checklistItem.classList.toggle('checked')
    return
  }

  if (target.closest('[data-behavior~=embed_trigger]')) {
    const embed = document.getElementById('embed')
    if (embed && !embed.dataset.previewLoaded) {
      embed.dataset.previewLoaded = 'true'
      const copyBtn = embed.querySelector('[data-behavior~=copy]')
      if (copyBtn) {
        embed.insertAdjacentHTML('beforeend', copyBtn.dataset.clipboardText || '')
      }
      embed.querySelectorAll('.section-header').forEach(show)
    }
    return
  }

  if (target.closest('[data-behavior~=recipe_add_colls]')) {
    hide(N.s('recipe_add_colls'))
    N.all('recipe_colls_inactive').forEach(show)
    return
  }

  if (target.closest('.stripe-button-el')) {
    N.track('clicks-subscribe', {})
  }
})

document.addEventListener('keydown', e => {
  if (e.key === 'Escape') {
    const openMenu = document.querySelector(N.openMenuSelector)
    if (openMenu) N.toggleMenu(openMenu)
    return
  }

  if ((e.key === ' ' || e.key === 'Enter') && e.target instanceof Element) {
    const trigger = e.target.closest('action, [data-behavior~=r_fav]')
    if (trigger && trigger === e.target) trigger.click()
  }
})

document.addEventListener('change', e => {
  const target = e.target
  if (!(target instanceof Element)) return

  if (target.matches('[data-behavior~=r_fav_trigger], [data-behavior~=cook_photo_field]')) {
    target.form?.submit()
    return
  }

  if (target.matches('[data-behavior~=recipe_colls_check]')) {
    if (window.location.pathname.includes('/edit')) {
      const form = N.s('recipe_colls_form')
      if (form) submitRemoteForm(form)
    } else {
      show(N.s('recipe_colls_submit'))
    }
    return
  }

  if (target.matches('[data-behavior~=photo_field]')) {
    const desc = N.s('photo_button')?.querySelector('[data-behavior~=description]')
    const match = target.value.match(/[^/\\]+$/)
    if (desc && match) desc.textContent = match[0]
    hide(N.s('recipe_errors'))
    const file = target.files?.[0]
    if (file) {
      const reader = new FileReader()
      reader.addEventListener('load', () => {
        const photo = N.s('editor_photo')
        const preview = N.s('editor_photo_preview')
        if (photo) photo.style.height = '64px'
        if (preview) preview.src = reader.result
        show(N.s('editor_photo_cont'))
      })
      reader.readAsDataURL(file)
    }
  }
})

document.addEventListener('submit', e => {
  const form = e.target
  if (!(form instanceof HTMLFormElement)) return

  if (form.matches('[data-behavior~=clip_form]')) {
    N.track('clips-recipe', { URL: N.s('clip_url')?.value })
    return
  }

  if (form.matches('[data-behavior~=recipe_colls_form]')) {
    e.preventDefault()
    submitRemoteForm(form)
      .then(res => {
        if (!res.ok) throw new Error(`HTTP ${res.status}`)
        hide(N.s('recipe_colls_submit'))
      })
      .catch(err => {
        const submit = form.querySelector('input[type=submit]')
        if (submit) submit.value = '!!!!'
        console.error(err)
      })
    return
  }

  if (form.matches('[data-behavior~=inline_signup_form]')) {
    e.preventDefault()
    form.innerHTML = ''
    form.classList.add('busy', 'busy--large', 'mx-auto')
    form.querySelectorAll('[data-behavior~=hide_on_inline_submit]').forEach(hide)
    submitRemoteForm(form)
      .then(res => {
        if (!res.ok) throw new Error(`HTTP ${res.status}`)
        const btn = N.s('inline_signup_btn')
        if (btn) {
          btn.blur()
          hide(btn)
          btn.parentElement?.insertAdjacentHTML(
            'beforeend',
            '<p class="blue b">Signed up! Thanks 😊</p>'
          )
        }
        form.closest('.modal')?.querySelector('[data-behavior~=modal_close]')?.click()
        setTimeout(() => {
          if (window.location.pathname.includes('explore')) {
            location.reload()
          } else {
            window.location = '/recipes'
          }
        }, 600)
      })
      .catch(() => {
        form.classList.toggle('busy')
        form.classList.toggle('busy--large')
        form.classList.toggle('mx-auto')
        form.classList.add('bg-darken-1', 'border', 'rounded', 'pvm', 'mt2', 'tc')
        N.s('inline_signup_error')?.classList.toggle('dn')
      })
  }
})

document.addEventListener('turbo:load', () => {
  // Keep permanent navbar active tab in sync across Turbo visits
  const path = window.location.pathname
  document.querySelectorAll('#app-nav .nav__tab').forEach(tab => {
    const href = tab.getAttribute('href')
    const active = href && (path === href || path.startsWith(`${href}/`))
    tab.setAttribute('aria-current', active ? 'true' : 'false')
  })

  const rawUser = document.body.dataset.user
  N.user = rawUser && rawUser !== 'anon' ? Number(rawUser) : rawUser
  N.signed_in = typeof N.user === 'number' && !Number.isNaN(N.user)
  N.anonymous = !N.signed_in
  N.object_user = Number(N.s('object')?.dataset.user)
  N.my_object = (N.signed_in && N.user === N.object_user) || false

  const flash = N.s('flash')
  if (flash) setTimeout(() => hide(flash), 5)

  window.totalModalize()

  if (N.signed_in) {
    N.s('recipe_ingredients')?.querySelectorAll('li').forEach(N.addGroceries)
  }

  const pn = window.location.pathname
  const collsContainer = N.s('recipe_colls_container')
  if (collsContainer && pn.includes('/recipes/')) {
    if (Number(collsContainer.dataset.user) === N.user) {
      fetch(`${pn.replace('/edit', '')}/collections`, { headers: ajaxHeaders() })
        .then(res => (res.ok ? res.text() : Promise.reject(new Error(`HTTP ${res.status}`))))
        .then(html => {
          collsContainer.innerHTML = html
          N.all('recipe_colls_inactive').forEach(hide)
          if (pn.includes('/edit')) {
            N.s('recipe_colls_submit')?.remove()
            hide(N.s('recipe_add_colls'))
            N.all('recipe_colls_inactive').forEach(show)
          }
        })
        .catch(err => console.error(err))
    }
  }

  N.all('rehide').forEach(el => {
    hide(el)
    el.classList.remove('dn')
  })

  if (N.anonymous) N.all('show_if_anonymous').forEach(el => el.classList.remove('dn'))
  if (N.signed_in) N.all('show_if_signed_in').forEach(el => el.classList.remove('dn'))
  if (!N.signed_in) N.all('show_unless_mine').forEach(el => el.classList.remove('dn'))
  if (N.my_object) N.all('show_if_my_object').forEach(el => el.classList.remove('dn'))

  const autoselect = N.s('autoselect')
  if (autoselect) {
    autoselect.focus()
    autoselect.select?.()
  }

  if (N.theres('font_dec')) {
    document.documentElement.style.fontSize = '16px'
  }
})
