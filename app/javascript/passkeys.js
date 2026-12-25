function syncRememberMe() {
  const checkbox = document.querySelector('#user_remember_me')
  const hiddenInputs = document.querySelectorAll('[data-passkey-remember-me]')
  if (!checkbox || hiddenInputs.length === 0) return

  const value = checkbox.checked ? '1' : '0'
  hiddenInputs.forEach(input => {
    input.value = value
  })
}

function setSubmitting(form, submitting) {
  if (!form) return
  const buttons = form.querySelectorAll('[data-passkey-submit]')
  buttons.forEach(button => {
    button.disabled = submitting
    if (submitting) {
      button.setAttribute('aria-busy', 'true')
    } else {
      button.removeAttribute('aria-busy')
    }
  })
}

function showPasskeyError(container, message) {
  if (!container) return
  const errorEl = container.querySelector('[data-passkey-error]')
  if (!errorEl) return
  errorEl.textContent = message
  errorEl.classList.remove('dn')
}

function clearPasskeyError(container) {
  if (!container) return
  const errorEl = container.querySelector('[data-passkey-error]')
  if (!errorEl) return
  errorEl.textContent = ''
  errorEl.classList.add('dn')
}

function friendlyErrorMessage(detail) {
  const error = detail && detail.error
  if (!error) return 'Passkey request failed. Please try again.'

  switch (error.name) {
    case 'NotAllowedError':
    case 'AbortError':
      return 'Passkey prompt was cancelled or timed out. Please try again.'
    case 'InvalidStateError':
      return 'This device or security key already has a passkey saved for your account.'
    default:
      return error.message || 'Passkey request failed. Please try again.'
  }
}

export function initPasskeys() {
  document.addEventListener('change', event => {
    if (event.target && event.target.id === 'user_remember_me') {
      syncRememberMe()
    }
  })

  document.addEventListener('turbolinks:load', () => {
    syncRememberMe()
  })

  document.addEventListener('submit', event => {
    const form = event.target
    if (!form || typeof form.querySelector !== 'function') return

    const webauthnEl = form.querySelector('webauthn-create, webauthn-get')
    if (!webauthnEl) return

    const container = form.closest('[data-passkey-container]')
    clearPasskeyError(container)
    syncRememberMe()

    if (!webauthnEl.dataset.ceremonyCompleted) {
      setSubmitting(form, true)
    }
  })

  document.addEventListener('webauthn:prompt:error', event => {
    event.preventDefault()

    const target = event.target
    const form = target && typeof target.closest === 'function' ? target.closest('form') : null
    const container = target && typeof target.closest === 'function' ? target.closest('[data-passkey-container]') : null

    setSubmitting(form, false)
    showPasskeyError(container, friendlyErrorMessage(event.detail))
  })

  document.addEventListener('webauthn:unsupported', event => {
    const target = event.target
    const container = target && typeof target.closest === 'function' ? target.closest('[data-passkey-container]') : null
    if (!container) return

    const form = container.querySelector('form')
    const unsupportedEl = container.querySelector('[data-passkey-unsupported]')
    if (form) form.classList.add('dn')
    if (unsupportedEl) unsupportedEl.classList.remove('dn')
  })

  document.addEventListener('turbolinks:before-cache', () => {
    document.querySelectorAll('webauthn-create, webauthn-get').forEach(el => {
      delete el.dataset.ceremonyCompleted
      setSubmitting(el.closest('form'), false)
    })
  })
}
