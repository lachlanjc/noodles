function setTriggerBusy(trigger, busy) {
  if (!trigger) return
  if (busy) {
    if (!trigger.dataset.originalLabel) {
      trigger.dataset.originalLabel = trigger.textContent.trim()
    }
    trigger.disabled = true
    trigger.setAttribute('aria-busy', 'true')
    trigger.textContent = 'Uploading…'
  } else {
    trigger.disabled = false
    trigger.removeAttribute('aria-busy')
    if (trigger.dataset.originalLabel) {
      trigger.textContent = trigger.dataset.originalLabel
    }
  }
}

function showImportError(form, message) {
  const errorEl = form?.querySelector('[data-bulk-import-error]')
  if (!errorEl) return
  errorEl.textContent = message
  errorEl.classList.remove('dn')
}

function clearImportError(form) {
  const errorEl = form?.querySelector('[data-bulk-import-error]')
  if (!errorEl) return
  errorEl.textContent = ''
  errorEl.classList.add('dn')
}

function acceptedExtensions(input) {
  return (input.getAttribute('accept') || '')
    .split(',')
    .map(ext => ext.trim().toLowerCase())
    .filter(Boolean)
}

function hasValidExtensions(files, allowed) {
  if (allowed.length === 0) return true
  return Array.from(files).every(file => {
    const name = (file.name || '').toLowerCase()
    return allowed.some(ext => name.endsWith(ext))
  })
}

export function initBulkImports() {
  document.addEventListener('click', event => {
    const target = event.target
    if (!(target instanceof Element)) return

    const trigger = target.closest('[data-bulk-import-trigger]')
    if (!trigger) return

    const form = trigger.closest('[data-bulk-import-form]')
    const input = form?.querySelector('[data-bulk-import-input]')
    if (!input) return

    clearImportError(form)
    input.value = ''
    input.click()
  })

  document.addEventListener('change', event => {
    const input = event.target
    if (!(input instanceof HTMLInputElement)) return
    if (!input.matches('[data-bulk-import-input]')) return
    if (!input.files || input.files.length === 0) return

    const form = input.closest('[data-bulk-import-form]')
    const trigger = form?.querySelector('[data-bulk-import-trigger]')
    const allowed = acceptedExtensions(input)

    if (!hasValidExtensions(input.files, allowed)) {
      input.value = ''
      showImportError(form, `Please select a ${allowed.join(' or ')} file.`)
      return
    }

    clearImportError(form)
    setTriggerBusy(trigger, true)
    form.submit()
  })

  document.addEventListener('turbo:before-cache', () => {
    document.querySelectorAll('[data-bulk-import-trigger]').forEach(trigger => {
      setTriggerBusy(trigger, false)
    })
    document.querySelectorAll('[data-bulk-import-input]').forEach(input => {
      input.value = ''
    })
  })
}
