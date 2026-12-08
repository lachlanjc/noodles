export function initModals($) {
  $.fn.extend({
    modalize(options) {
      const defaults = {
        top: 33,
        overlay: 0.8
      }
      const overlay = $(
        '<div class="modal__overlay" data-behavior="modal_overlay"></div>'
      )
      if ($('.modal__overlay').length === 0) {
        $('body').append(overlay)
      }
      const settings = $.extend({}, defaults, options)

      return this.each(function eachTrigger() {
        const o = settings
        $(this)
          .off('click.modalize')
          .on('click.modalize', function onTriggerClick(e) {
            const modalId = $(this).attr('href')

            const closeModal = id => {
              $(id).hide()
              $('[data-behavior~=modal_overlay]').hide()
            }

            $(document)
              .off('.modalize_close')
              .on(
                'click.modalize_close',
                '[data-behavior~=modal_overlay]',
                () => {
                  closeModal(modalId)
                }
              )
              .on(
                'click.modalize_close',
                '[data-behavior~=modal_close]',
                () => {
                  closeModal(modalId)
                }
              )
              .on('keydown.modalize_close', event => {
                if (event.keyCode === 27) {
                  closeModal(modalId)
                }
              })

            const behavior = $(this).data('behavior') || ''
            if (behavior.match('modal_close_first')) {
              $(this).closest('.modal').hide()
            }

            const modalWidth = $(modalId).outerWidth()
            $('[data-behavior~=modal_overlay]').fadeTo(200, o.overlay)

            const modalClasses = $(modalId).attr('class') || ''
            const scrollable = modalClasses.match('modal--scrollable') !== null

            $(modalId).css({
              display: scrollable ? 'flex' : 'block',
              position: 'fixed',
              opacity: 0,
              zIndex: 100,
              left: '50%',
              marginLeft: `${-Math.round(modalWidth / 2)}px`
            })
            $(modalId).fadeTo(200, 1)
            e.preventDefault()
            $(modalId).children('[data-behavior~=autoselect]').focus().select()
          })
      })
    }
  })

  window.totalModalize = () => {
    $('[data-behavior~=modal_trigger]').modalize()
  }
}
