import $ from 'jquery'
import { initModals } from './modals'

window.$ = window.jQuery = $
initModals($)

$(document).ready(() => {
  window.totalModalize()
})
