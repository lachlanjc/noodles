import React, { useEffect, useRef, useState } from 'react'

import Icon from './Icon'

function copyText(value) {
  if (navigator.clipboard && navigator.clipboard.writeText && window.isSecureContext) {
    return navigator.clipboard.writeText(value)
  }
  return fallbackCopy(value)
}

function fallbackCopy(value) {
  return new Promise((resolve, reject) => {
    const textarea = document.createElement('textarea')
    textarea.value = value
    textarea.setAttribute('readonly', '')
    textarea.style.position = 'fixed'
    textarea.style.opacity = '0'
    document.body.appendChild(textarea)
    textarea.select()
    try {
      const ok = document.execCommand('copy')
      document.body.removeChild(textarea)
      if (ok) {
        resolve()
      } else {
        reject(new Error('Copy command failed'))
      }
    } catch (err) {
      document.body.removeChild(textarea)
      reject(err)
    }
  })
}

const CopyButton = ({
  value,
  label = 'Copy',
  copiedLabel = 'Copied!',
  size = 20,
  className = '',
  ...props
}) => {
  const [copied, setCopied] = useState(false)
  const timerRef = useRef(null)

  useEffect(() => {
    return () => {
      if (timerRef.current) clearTimeout(timerRef.current)
    }
  }, [])

  const handleClick = () => {
    copyText(value).then(
      () => {
        setCopied(true)
        if (timerRef.current) clearTimeout(timerRef.current)
        timerRef.current = setTimeout(() => setCopied(false), 3000)
      },
      () => {}
    )
  }

  return (
    <button
      type="button"
      onClick={handleClick}
      aria-label={copied ? copiedLabel : label}
      data-copied={copied ? 'true' : 'false'}
      className={N.cxs([
        'flex-i fac bw0 pointer tooltipped tooltipped--n',
        copied ? 'green' : 'grey-3 grey-2--hover',
        className
      ])}
      style={{ background: 'transparent', padding: 0 }}
      {...props}
    >
      <Icon glyph={copied ? 'checkmark' : 'copy'} size={size} />
    </button>
  )
}

export default CopyButton
