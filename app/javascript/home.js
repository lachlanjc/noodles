import { initModals } from './modals'

initModals()

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', () => window.totalModalize())
} else {
  window.totalModalize()
}
