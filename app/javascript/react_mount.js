import React from 'react'
import ReactDOM from 'react-dom'

const CLASS_ATTR = 'data-react-class'
const PROPS_ATTR = 'data-react-props'

const registry = {}
const mountedNodes = new WeakSet()
let initialized = false

function mountComponents() {
  const nodes = document.querySelectorAll(`[${CLASS_ATTR}]`)
  for (let i = 0; i < nodes.length; i += 1) {
    const node = nodes[i]
    if (mountedNodes.has(node)) continue

    const className = node.getAttribute(CLASS_ATTR)
    const Component = registry[className]
    if (!Component) {
      console.error(`react_mount: component "${className}" is not registered`)
      continue
    }

    const propsJson = node.getAttribute(PROPS_ATTR)
    const props = propsJson ? JSON.parse(propsJson) : {}
    ReactDOM.render(React.createElement(Component, props), node)
    mountedNodes.add(node)
  }
}

function unmountComponents() {
  const nodes = document.querySelectorAll(`[${CLASS_ATTR}]`)
  for (let i = 0; i < nodes.length; i += 1) {
    const node = nodes[i]
    if (mountedNodes.has(node)) {
      ReactDOM.unmountComponentAtNode(node)
      mountedNodes.delete(node)
    }
  }
}

export function setupReactComponents(components) {
  Object.assign(registry, components)

  if (!initialized) {
    initialized = true
    if (typeof window.Turbo !== 'undefined') {
      document.addEventListener('turbo:load', mountComponents)
      document.addEventListener('turbo:render', mountComponents)
      document.addEventListener('turbo:before-cache', unmountComponents)
      document.addEventListener('turbo:before-render', unmountComponents)
    } else {
      document.addEventListener('DOMContentLoaded', mountComponents)
    }
  }

  if (document.readyState !== 'loading') {
    mountComponents()
  }
}
