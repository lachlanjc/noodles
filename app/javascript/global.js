export function isEmpty(value) {
  if (value == null) return true
  if (typeof value === 'string' || Array.isArray(value)) return value.length === 0
  if (typeof value === 'object') {
    if (typeof value.length === 'number') return value.length === 0
    return Object.keys(value).length === 0
  }
  return true
}

export function initGlobal($) {
  const N = {
    space: [0, 4, 8, 16, 32, 64],
    openMenuSelector: '[data-behavior~=menu_toggle][aria-expanded=true]',
    exists: o => !isEmpty(o),
    s: s => $(`[data-behavior~=${s}]`),
    theres: s => $(`[data-behavior~=${s}]`).length > 0,
    cxs: args => args.filter(a => typeof a === 'string' && a.length > 0).join(' '),
    track: (name, options) => {
      if (typeof window.heap !== 'undefined') {
        window.heap.track(name, options)
      }
    }
  }

  window.N = N
  return N
}
