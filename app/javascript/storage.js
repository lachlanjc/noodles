import { useState } from 'react'

const read = (store, key) => {
  try {
    return store.getItem(key)
  } catch (_e) {
    return null
  }
}

const write = (store, key, value) => {
  try {
    if (value === null || value === undefined) {
      store.removeItem(key)
    } else {
      store.setItem(key, value)
    }
  } catch (_e) {
    // Ignore storage errors (e.g. private browsing)
  }
}

export const readLocal = key => read(window.localStorage, key)
export const writeLocal = (key, value) => write(window.localStorage, key, value)
export const readSession = key => read(window.sessionStorage, key)
export const writeSession = (key, value) => write(window.sessionStorage, key, value)

export const useStoredState = (key, defaultValue, allowedValues = null) => {
  const [value, setValue] = useState(() => {
    const saved = readLocal(key)
    if (saved === null) return defaultValue
    if (saved === 'none') return null
    if (allowedValues && !allowedValues.includes(saved)) return defaultValue
    return saved
  })

  const setStoredValue = next => {
    setValue(next)
    writeLocal(key, next === null ? 'none' : next)
  }

  return [value, setStoredValue]
}
