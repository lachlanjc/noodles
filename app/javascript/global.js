export function initGlobal($, _) {
  const N = {
    space: [0, 4, 8, 16, 32, 64],
    openMenuSelector: '[data-behavior~=menu_toggle][aria-expanded=true]',
    exists: o => !_.isEmpty(o),
    s: s => $(`[data-behavior~=${s}]`),
    theres: s => !_.isEmpty($(`[data-behavior~=${s}]`)),
    cxs: args =>
      _.join(
        _.filter(args, a => !_.isEmpty(a)),
        ' '
      ),
    track: (name, options) => {
      // Intercom('trackEvent', name, options)
      if (typeof window.heap !== 'undefined') {
        window.heap.track(name, options)
      }
    }
  }

  window.N = N
  return N
}
