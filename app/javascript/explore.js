const DEFAULT_SRC = 'epicurious'
const ACTIVE_CLASSES = 'bg-orange b tsn'

const debounce = (fn, wait) => {
  let timer = null
  return (...args) => {
    clearTimeout(timer)
    timer = setTimeout(() => fn(...args), wait)
  }
}

const titleCase = str =>
  String(str || '')
    .replace(/[_-]+/g, ' ')
    .replace(/\b\w/g, c => c.toUpperCase())

$(document).on('turbo:load', () => {
  const { $, N } = window
  let currentSearchXhr = null
  let searchRequestId = 0
  let currentPreviewXhr = null
  let previewRequestId = 0

  const activateSrc = src => {
    const b = $('[data-behavior~=explore_src_pick_bar]')
    const requested = src || DEFAULT_SRC
    let c = b.find(`[data-behavior~=explore_src_pick][data-src-name="${requested}"]`)
    const resolvedSrc = c.length ? requested : DEFAULT_SRC
    if (!c.length) {
      c = b.find(`[data-behavior~=explore_src_pick][data-src-name="${DEFAULT_SRC}"]`)
    }
    b.find('[data-behavior~=explore_src_pick]').removeClass(ACTIVE_CLASSES)
    c.addClass(ACTIVE_CLASSES)
    b.data('src-selected', resolvedSrc)
  }

  $(document).off('.explore')

  const logSearchToAnalytics = () => {
    if (N.signed_in) {
      const e = {
        user_id: N.user,
        query: String($('[data-behavior~=explore_search_field]').val() || '').trim(),
        source: $('[data-behavior~=explore_src_pick_bar]').data('src-selected')
      }
      if (typeof window.heap !== 'undefined') {
        const { user_id: _ignored, ...heapPayload } = e
        window.heap.track('Searches Explore', heapPayload)
      }
    }
  }

  const searchActions = () => {
    const t = $('[data-behavior~=explore_search_field]')
    const q = String(t.val() || '').trim()
    if (!q) {
      $('[data-behavior~=explore_clear_search]').hide('fast')
      return
    }

    const r = $('[data-behavior~=explore_results_container]')
    r.html(null)
    r.removeClass('tc mw7')
    r.addClass('busy busy--large mx-auto mw8')

    const s = $('[data-behavior~=explore_src_pick_bar]').data('src-selected') || DEFAULT_SRC
    const p = `?q=${encodeURIComponent(q)}&src=${encodeURIComponent(s)}`
    window.history.replaceState(null, null, p)

    $('[data-behavior~=explore_clear_search]').show('fast')
    $('[data-behavior~=explore_suggestions]').fadeOut()

    if (currentSearchXhr) {
      currentSearchXhr.abort()
    }
    const requestId = ++searchRequestId
    const u = `/explore/results${p}`

    currentSearchXhr = $.get(u)
      .done(html => {
        if (requestId !== searchRequestId) return
        r.removeClass('busy busy--large')
        r.html(html)
        window.totalModalize()
      })
      .fail((_xhr, status) => {
        if (status === 'abort' || requestId !== searchRequestId) return
        r.removeClass('busy busy--large')
        r.html(
          '<div class="mw6 bg-grey-4 rounded mvm pal tc mx-auto">' +
            '<h3 class="mtn">Something went wrong searching recipes. 😞</h3>' +
            '<p class="mbn">Please try again in a moment.</p>' +
            '</div>'
        )
      })
  }

  $(document).on('click.explore', '[data-behavior~=explore_src_pick]', function onSrcPick() {
    const src = $(this).data('src-name') || DEFAULT_SRC
    activateSrc(src)
    const q = String($('[data-behavior~=explore_search_field]').val() || '').trim()
    if (q) {
      window.history.replaceState(
        null,
        null,
        `?q=${encodeURIComponent(q)}&src=${encodeURIComponent(src)}`
      )
      searchActions()
    }
  })

  if (typeof window.urlParams !== 'undefined' && Object.keys(window.urlParams).length > 0) {
    const field = $('[data-behavior~=explore_search_field]')
    const initialQuery = String(window.urlParams.q || '').trim()
    if (initialQuery) {
      field.val(initialQuery)
    }
    const s = window.urlParams.src || DEFAULT_SRC
    activateSrc(s)
    if (initialQuery) {
      setTimeout(searchActions, 1)
    }
  } else {
    activateSrc(DEFAULT_SRC)
  }

  const f = $('[data-behavior~=explore_search_field]')
  const debouncedSearch = debounce(searchActions, 400)
  f.off('.explore')
  f.on('input.explore keypress.explore', debouncedSearch)
  f.on('change.explore', debounce(logSearchToAnalytics, 1000))

  $(document).on(
    'click.explore',
    '[data-behavior~=explore_clear_search]',
    function onClearSearch() {
      if (currentSearchXhr) {
        currentSearchXhr.abort()
        currentSearchXhr = null
      }
      searchRequestId += 1
      $(this).hide('fast')
      $('[data-behavior~=explore_search_field]').val(null)
      $('[data-behavior~=explore_results_container]').removeClass('busy busy--large')
      $('[data-behavior~=explore_masonry_grid]').remove()
      $('[data-behavior~=explore_suggestions]').fadeIn()
      window.history.replaceState(null, null, '/explore')
    }
  )

  $(document).on('click.explore', '[data-behavior~=explore_preview]', function onPreview() {
    const t = $(this)
    const r = t.closest('[data-behavior~=explore_result_item]')

    const u = r.data('url')
    $('[data-behavior~=explore_clip_from_preview]').data('url', u)
    $('[data-behavior~=explore_open_original]').attr('href', u)

    const n = String(r.data('title') || '').trim()
    if (n) {
      $('[data-behavior~=explore_preview_title]').text(n)
    }

    const activeSrc =
      $('[data-behavior~=explore_src_pick_bar]').data('src-selected') || DEFAULT_SRC
    const activeBtn = $(`[data-behavior~=explore_src_pick][data-src-name="${activeSrc}"]`)
    const sourceLabel = activeBtn.text().trim() || titleCase(activeSrc)
    $('[data-behavior~=explore_preview_description]').text(`Source: ${sourceLabel}`)

    const c = N.s('explore_preview_body')
    c.html(null)
    c.addClass('busy busy--large mx-auto')

    $('[data-behavior~=explore_clipped_open]').hide(0)
    const p = $('[data-behavior~=explore_clip_from_preview]')
    p.show(0)
    p.text('Clip')
    p.attr('class', 'btn btn--primary bg-blue')

    if (currentPreviewXhr) {
      currentPreviewXhr.abort()
    }
    const requestId = ++previewRequestId

    currentPreviewXhr = $.get(`/explore/preview?url=${encodeURIComponent(u)}`)
      .done(d => {
        if (requestId !== previewRequestId) return
        c.removeClass('busy busy--large mx-auto')
        c.html(d)
        if (c.find('[data-behavior~=explore_preview_unavailable]').length > 0) {
          p.hide(0)
          return
        }
        if (N.signed_in) {
          for (const li of c.find('[data-behavior~=recipe_ingredients] li').toArray()) {
            N.addGroceries(li)
          }
        }
      })
      .fail((_xhr, status) => {
        if (status === 'abort' || requestId !== previewRequestId) return
        c.removeClass('busy busy--large mx-auto')
        p.hide(0)
        c.html(
          '<div class="tc pam" data-behavior="explore_preview_unavailable">' +
            '<p class="grey-2 mtm mbm">Couldn’t load a preview for this recipe.</p>' +
            '</div>'
        )
      })
  })

  $(document).on(
    'click.explore',
    '[data-behavior~=explore_clip_from_preview]',
    function onClip() {
      const t = $(this)
      t.text('')
      t.attr('class', 'btn busy db mtm mx-auto')
      const u = t.data('url')

      $.get(`/save?url=${encodeURIComponent(u)}`)
        .done(s => {
          $('[data-behavior~=explore_clipped_open]').attr('href', `/recipes/${s}`)
          t.fadeOut(128)
          $('[data-behavior~=explore_clipped_open]').fadeIn(128)

          if (typeof window.heap !== 'undefined') {
            window.heap.track('Clips Recipe', { URL: u })
          }

          setTimeout(() => {
            $('[data-behavior~=modal_overlay]').fadeOut(256)
            $('[data-behavior~=explore_preview_modal]').fadeOut(256, () => {
              t.text('Clip')
              t.attr('class', 'btn btn--primary bg-blue')
              t.hide(0)
            })
          }, 1024)
        })
        .fail(() => {
          t.text('Clip')
          t.attr('class', 'btn btn--primary bg-blue')
        })
    }
  )
})
