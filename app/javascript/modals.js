let activeModalId = null
let listenersBound = false

function ensureOverlay() {
  let overlay = document.querySelector('.modal__overlay')
  if (!overlay) {
    overlay = document.createElement('div')
    overlay.className = 'modal__overlay'
    overlay.setAttribute('data-behavior', 'modal_overlay')
    document.body.appendChild(overlay)
  }
  return overlay
}

function closeActiveModal() {
  if (activeModalId) {
    const modal = document.querySelector(activeModalId)
    if (modal) modal.style.display = 'none'
    activeModalId = null
  }
  const overlay = document.querySelector('[data-behavior~=modal_overlay]')
  if (overlay) overlay.style.display = 'none'
}

function openModal(trigger) {
  const modalId = trigger.getAttribute('href')
  if (!modalId || !modalId.startsWith('#')) return
  const modal = document.querySelector(modalId)
  if (!modal) return

  const behavior = trigger.dataset.behavior || ''
  if (behavior.includes('modal_close_first')) {
    const parentModal = trigger.closest('.modal')
    if (parentModal) parentModal.style.display = 'none'
  }

  activeModalId = modalId
  const overlay = ensureOverlay()
  overlay.style.display = 'block'
  overlay.style.opacity = '0.8'

  const scrollable = modal.classList.contains('modal--scrollable')
  modal.style.display = scrollable ? 'flex' : 'block'
  modal.style.position = 'fixed'
  modal.style.opacity = '1'
  modal.style.zIndex = '100'
  if (!modal.classList.contains('modal--photo')) {
    modal.style.left = '50%'
    modal.style.marginLeft = `${-Math.round(modal.offsetWidth / 2)}px`
  }

  const autoselect = modal.querySelector('[data-behavior~=autoselect]')
  if (autoselect) {
    autoselect.focus()
    autoselect.select?.()
  }
}

export function initModals() {
  if (!listenersBound) {
    listenersBound = true
    document.addEventListener('click', e => {
      const trigger = e.target.closest?.('[data-behavior~=modal_trigger]')
      if (trigger) {
        e.preventDefault()
        openModal(trigger)
        return
      }
      if (
        e.target.closest?.('[data-behavior~=modal_overlay]') ||
        e.target.closest?.('[data-behavior~=modal_close]')
      ) {
        closeActiveModal()
      }
    })
    document.addEventListener('keydown', e => {
      if (e.key === 'Escape' && activeModalId) {
        closeActiveModal()
      }
    })
  }

  window.totalModalize = () => {
    ensureOverlay()
  }
}
