import { ajaxHeaders, hide, show } from './global'

const DEFAULT_SRC = 'epicurious'
const ACTIVE_CLASSES = ['bg-orange', 'b', 'tsn']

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

let listenersBound = false
let searchController = null
let searchRequestId = 0
let previewController = null
let previewRequestId = 0

function getBar() {
  return document.querySelector('[data-behavior~=explore_src_pick_bar]')
}

function getSelectedSrc() {
  return getBar()?.dataset.srcSelected || DEFAULT_SRC
}

function activateSrc(src) {
  const bar = getBar()
  if (!bar) return
  const requested = src || DEFAULT_SRC
  let active = bar.querySelector(`[data-behavior~=explore_src_pick][data-src-name="${requested}"]`)
  const resolved = active ? requested : DEFAULT_SRC
  if (!active) {
    active = bar.querySelector(`[data-behavior~=explore_src_pick][data-src-name="${DEFAULT_SRC}"]`)
  }
  bar.querySelectorAll('[data-behavior~=explore_src_pick]').forEach(el => {
    el.classList.remove(...ACTIVE_CLASSES)
  })
  active?.classList.add(...ACTIVE_CLASSES)
  bar.dataset.srcSelected = resolved
}

function logSearchToAnalytics() {
  const { N } = window
  if (!N?.signed_in || typeof window.heap === 'undefined') return
  window.heap.track('Searches Explore', {
    query: String(N.s('explore_search_field')?.value || '').trim(),
    source: getSelectedSrc()
  })
}

function searchActions() {
  const { N } = window
  const field = N.s('explore_search_field')
  if (!field) return
  const q = String(field.value || '').trim()
  if (!q) {
    hide(N.s('explore_clear_search'))
    return
  }

  const results = N.s('explore_results_container')
  if (results) {
    results.innerHTML = ''
    results.classList.remove('tc', 'mw7')
    results.classList.add('busy', 'busy--large', 'mx-auto', 'mw8')
  }

  const params = `?q=${encodeURIComponent(q)}&src=${encodeURIComponent(getSelectedSrc())}`
  window.history.replaceState(null, null, params)

  show(N.s('explore_clear_search'))
  hide(N.s('explore_suggestions'))

  searchController?.abort()
  searchController = new AbortController()
  const requestId = ++searchRequestId

  fetch(`/explore/results${params}`, {
    signal: searchController.signal,
    headers: ajaxHeaders()
  })
    .then(res => (res.ok ? res.text() : Promise.reject(new Error(`HTTP ${res.status}`))))
    .then(html => {
      if (requestId !== searchRequestId || !results) return
      results.classList.remove('busy', 'busy--large')
      results.innerHTML = html
      window.totalModalize()
    })
    .catch(err => {
      if (err.name === 'AbortError' || requestId !== searchRequestId || !results) return
      results.classList.remove('busy', 'busy--large')
      results.innerHTML =
        '<div class="mw6 bg-grey-4 rounded mvm pal tc mx-auto">' +
        '<h3 class="mtn">Something went wrong searching recipes. 😞</h3>' +
        '<p class="mbn">Please try again in a moment.</p>' +
        '</div>'
    })
}

const debouncedSearch = debounce(searchActions, 400)
const debouncedAnalytics = debounce(logSearchToAnalytics, 1000)

function bindExploreListeners() {
  if (listenersBound) return
  listenersBound = true

  document.addEventListener('click', e => {
    const target = e.target
    if (!(target instanceof Element)) return
    const { N } = window

    const srcPick = target.closest('[data-behavior~=explore_src_pick]')
    if (srcPick) {
      const src = srcPick.dataset.srcName || DEFAULT_SRC
      activateSrc(src)
      const q = String(N.s('explore_search_field')?.value || '').trim()
      if (q) {
        window.history.replaceState(
          null,
          null,
          `?q=${encodeURIComponent(q)}&src=${encodeURIComponent(src)}`
        )
        searchActions()
      }
      return
    }

    if (target.closest('[data-behavior~=explore_clear_search]')) {
      searchController?.abort()
      searchController = null
      searchRequestId += 1
      hide(N.s('explore_clear_search'))
      const field = N.s('explore_search_field')
      if (field) field.value = ''
      N.s('explore_results_container')?.classList.remove('busy', 'busy--large')
      N.s('explore_masonry_grid')?.remove()
      show(N.s('explore_suggestions'))
      window.history.replaceState(null, null, '/explore')
      return
    }

    const previewBtn = target.closest('[data-behavior~=explore_preview]')
    if (previewBtn) {
      const item = previewBtn.closest('[data-behavior~=explore_result_item]')
      const url = item?.dataset.url || ''
      const clipBtn = N.s('explore_clip_from_preview')
      if (clipBtn) clipBtn.dataset.url = url
      const openOrig = N.s('explore_open_original')
      if (openOrig) openOrig.setAttribute('href', url)

      const title = String(item?.dataset.title || '').trim()
      const previewTitle = N.s('explore_preview_title')
      if (title && previewTitle) previewTitle.textContent = title

      const activeSrc = getSelectedSrc()
      const activeBtn = document.querySelector(
        `[data-behavior~=explore_src_pick][data-src-name="${activeSrc}"]`
      )
      const sourceLabel = activeBtn?.textContent?.trim() || titleCase(activeSrc)
      const previewDesc = N.s('explore_preview_description')
      if (previewDesc) previewDesc.textContent = `Source: ${sourceLabel}`

      const body = N.s('explore_preview_body')
      if (body) {
        body.innerHTML = ''
        body.classList.add('busy', 'busy--large', 'mx-auto')
      }

      hide(N.s('explore_clipped_open'))
      if (clipBtn) {
        show(clipBtn)
        clipBtn.textContent = 'Clip'
        clipBtn.className = 'btn btn--primary bg-blue'
      }

      previewController?.abort()
      previewController = new AbortController()
      const requestId = ++previewRequestId

      fetch(`/explore/preview?url=${encodeURIComponent(url)}`, {
        signal: previewController.signal,
        headers: ajaxHeaders()
      })
        .then(res => (res.ok ? res.text() : Promise.reject(new Error(`HTTP ${res.status}`))))
        .then(html => {
          if (requestId !== previewRequestId || !body) return
          body.classList.remove('busy', 'busy--large', 'mx-auto')
          body.innerHTML = html
          if (body.querySelector('[data-behavior~=explore_preview_unavailable]')) {
            hide(clipBtn)
            return
          }
          if (N.signed_in) {
            body.querySelectorAll('[data-behavior~=recipe_ingredients] li').forEach(N.addGroceries)
          }
        })
        .catch(err => {
          if (err.name === 'AbortError' || requestId !== previewRequestId || !body) return
          body.classList.remove('busy', 'busy--large', 'mx-auto')
          hide(clipBtn)
          body.innerHTML =
            '<div class="tc pam" data-behavior="explore_preview_unavailable">' +
            '<p class="grey-2 mtm mbm">Couldn’t load a preview for this recipe.</p>' +
            '</div>'
        })
      return
    }

    const clipBtn = target.closest('[data-behavior~=explore_clip_from_preview]')
    if (clipBtn) {
      clipBtn.textContent = ''
      clipBtn.className = 'btn busy db mtm mx-auto'
      const url = clipBtn.dataset.url || ''

      fetch(`/save?url=${encodeURIComponent(url)}`, { headers: ajaxHeaders() })
        .then(res => (res.ok ? res.text() : Promise.reject(new Error(`HTTP ${res.status}`))))
        .then(slug => {
          const openLink = N.s('explore_clipped_open')
          if (openLink) {
            openLink.setAttribute('href', `/recipes/${slug}`)
            show(openLink)
          }
          hide(clipBtn)

          if (typeof window.heap !== 'undefined') {
            window.heap.track('Clips Recipe', { URL: url })
          }

          setTimeout(() => {
            hide(N.s('modal_overlay'))
            hide(N.s('explore_preview_modal'))
            clipBtn.textContent = 'Clip'
            clipBtn.className = 'btn btn--primary bg-blue'
            hide(clipBtn)
          }, 1024)
        })
        .catch(() => {
          clipBtn.textContent = 'Clip'
          clipBtn.className = 'btn btn--primary bg-blue'
        })
    }
  })

  ;['input', 'keypress'].forEach(evt => {
    document.addEventListener(evt, e => {
      if (e.target instanceof Element && e.target.matches('[data-behavior~=explore_search_field]')) {
        debouncedSearch()
      }
    })
  })

  document.addEventListener('change', e => {
    if (e.target instanceof Element && e.target.matches('[data-behavior~=explore_search_field]')) {
      debouncedAnalytics()
    }
  })
}

bindExploreListeners()

document.addEventListener('turbo:load', () => {
  if (!getBar()) return
  if (typeof window.urlParams !== 'undefined' && Object.keys(window.urlParams).length > 0) {
    const field = window.N.s('explore_search_field')
    const initialQuery = String(window.urlParams.q || '').trim()
    if (initialQuery && field) field.value = initialQuery
    activateSrc(window.urlParams.src || DEFAULT_SRC)
    if (initialQuery) setTimeout(searchActions, 1)
  } else {
    activateSrc(DEFAULT_SRC)
  }
})
