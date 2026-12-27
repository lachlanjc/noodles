import { useLayoutEffect } from 'react'
import { readSession, writeSession } from './storage'

const clearTransitionNames = selector => {
  document.querySelectorAll(selector).forEach(el => {
    el.style.viewTransitionName = ''
  })
}

export function useViewTransitionCard({
  enabled = true,
  storageKey,
  cardSelector,
  idAttr,
  apply
}) {
  useLayoutEffect(() => {
    if (!enabled) return

    const clearSelector = `${cardSelector}[style*="view-transition-name"], ${cardSelector} [style*="view-transition-name"]`
    const lastId = readSession(storageKey)
    if (lastId) {
      const candidates = document.querySelectorAll(`${cardSelector}[${idAttr}="${lastId}"]`)
      const visible = Array.from(candidates).find(el => {
        const panel = el.closest('.recipe-group__panel')
        return !panel || panel.hasAttribute('data-open')
      })
      if (visible) {
        clearTransitionNames(clearSelector)
        apply(visible)
      }
    }

    const onCaptureClick = e => {
      const card = e.target.closest?.(cardSelector)
      if (!card) return
      const id = card.getAttribute(idAttr)
      if (id) writeSession(storageKey, id)
      clearTransitionNames(clearSelector)
      apply(card)
    }

    document.addEventListener('click', onCaptureClick, true)
    return () => document.removeEventListener('click', onCaptureClick, true)
  }, [enabled, storageKey, cardSelector, idAttr, apply])
}
