import Masonry from 'masonry-layout'
import imagesLoaded from 'imagesloaded'

$(document).on('turbolinks:load', () => {
  const { $, _, N } = window

  const activateSrc = src => {
    const b = $('[data-behavior~=explore_src_pick_bar]')
    const c = b.find(`[data-behavior~=explore_src_pick][data-src-name=${src}]`)
    const activeClasses = 'bg-orange b tsn'
    b.find(`[data-src-name=${b.data('src-selected')}]`).toggleClass(
      activeClasses
    )
    if (
      b.data('src-selected') !== src ||
      !(c.attr('class') || '').match(activeClasses)
    ) {
      c.toggleClass(activeClasses)
    }
    b.data('src-selected', src)
  }

  $(document).off('.explore')

  $(document).on(
    'click.explore',
    '[data-behavior~=explore_src_pick]',
    function onSrcPick() {
      const src = $(this).data('src-name') || 'nyt'
      activateSrc(src)
      $('[data-behavior~=explore_search_field]').trigger('keypress')
      const q = $('[data-behavior~=explore_search_field]').val()
      if (!_.isEmpty(q)) {
        window.history.replaceState(
          null,
          null,
          `?q=${encodeURIComponent(q)}&src=${src}`
        )
      }
    }
  )

  if (typeof window.urlParams !== 'undefined' && !_.isEmpty(window.urlParams)) {
    const field = $('[data-behavior~=explore_search_field]')
    field.val(window.urlParams.q)
    const s = window.urlParams.src || 'nyt'
    $('[data-behavior~=explore_src_pick_bar]').data('src', s)
    activateSrc(s)
    const k = () => field.trigger('keypress')
    setTimeout(k, 1)
  } else if (
    typeof window.urlParams !== 'undefined' &&
    _.isEmpty(window.urlParams.src)
  ) {
    $('[data-behavior~=explore_src_pick_bar]').data('src-selected', 'nyt')
    activateSrc('nyt')
  }

  const logSearchToAnalytics = () => {
    if (N.signed_in) {
      const e = {
        user_id: N.user,
        query: _.trim($('[data-behavior~=explore_search_field]').val()),
        source: $('[data-behavior~=explore_src_pick_bar]').data('src-selected')
      }
      // Intercom('trackEvent', 'searched-explore', e)
      if (typeof window.heap !== 'undefined') {
        window.heap.track('Searches Explore', _.omit(e, 'user_id'))
      }
    }
  }

  const searchActions = () => {
    const t = $('[data-behavior~=explore_search_field]')
    const q = _.trim(t.val())
    if (!_.isEmpty(q)) {
      const r = $('[data-behavior~=explore_results_container]')
      r.html(null)
      r.removeClass('tc mw7')
      r.addClass('busy busy--large mx-auto mw8')

      const s = $('[data-behavior~=explore_src_pick_bar]').data('src-selected')

      const p = `?q=${encodeURIComponent(q)}&src=${s}`
      window.history.replaceState(null, null, p)

      $('[data-behavior~=explore_clear_search]').show('fast')
      $('[data-behavior~=explore_suggestions]').fadeOut()

      const u = `/explore/results${p}`

      $.get(u, html => {
        r.removeClass('busy busy--large')
        r.html(html)
        const g = $('[data-behavior~=explore_masonry_grid]')
        const gridEl = g[0]
        const layoutMasonry = () => {
          if (gridEl) {
            new Masonry(gridEl, {
              itemSelector: '[data-behavior~=explore_result_item]',
              gutter: 32,
              fitWidth: true
            })
          }
          window.totalModalize()
        }
        if (_.isEmpty(g.find('[data-behavior~=explore_result_item] img'))) {
          layoutMasonry()
        } else if (gridEl) {
          imagesLoaded(gridEl).on('progress', layoutMasonry)
        }
      })
    }
  }

  const f = $('[data-behavior~=explore_search_field]')
  f.off('.explore')
  f.on('keypress.explore', _.debounce(searchActions, 400))
  f.on('change.explore', _.debounce(logSearchToAnalytics, 1000))

  $(document).on(
    'click.explore',
    '[data-behavior~=explore_clear_search]',
    function onClearSearch() {
      $(this).hide('fast')
      $('[data-behavior~=explore_search_field]').val(null)
      $('[data-behavior~=explore_results_container]').removeClass(
        'busy busy--large'
      )
      $('[data-behavior~=explore_masonry_grid]').remove()
      $('[data-behavior~=explore_suggestions]').fadeIn()
      window.history.replaceState(null, null, '/explore')
    }
  )

  $(document).on(
    'click.explore',
    '[data-behavior~=explore_preview]',
    function onPreview() {
      const t = $(this)
      const r = t.closest('[data-behavior~=explore_result_item]')

      const u = r.data('url')
      $('[data-behavior~=explore_clip_from_preview]').data('url', u)
      $('[data-behavior~=explore_open_original]').attr('href', u)

      const n = _.trim(r.data('title'))
      if (n) {
        $('[data-behavior~=explore_preview_title]').text(n)
      }

      const b = $('[data-behavior~=explore_src_pick_bar]').data('src-selected')
      const s = b === 'nyt' ? 'NYT Cooking' : _.capitalize(b)
      $('[data-behavior~=explore_preview_description]').text(`Source: ${s}`)

      const c = N.s('explore_preview_body')
      c.html(null)
      c.addClass('busy busy--large mx-auto')

      $('[data-behavior~=explore_clipped_open]').hide(0)
      const p = $('[data-behavior~=explore_clip_from_preview]')
      p.show(0)
      p.text('Clip')
      p.attr('class', 'btn btn--primary bg-blue')

      $.get(`/explore/preview?url=${u}`, d => {
        c.removeClass('busy busy--large mx-auto')
        c.html(d)
        if (N.signed_in) {
          for (const li of c
            .find('[data-behavior~=recipe_ingredients] li')
            .toArray()) {
            N.addGroceries(li)
          }
        }
      })
    }
  )

  $(document).on(
    'click.explore',
    '[data-behavior~=explore_clip_from_preview]',
    function onClip() {
      const t = $(this)
      t.text('')
      t.attr('class', 'btn busy db mtm mx-auto')
      const u = t.data('url')

      $.get(`/save?url=${u}`, s => {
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
    }
  )
})
