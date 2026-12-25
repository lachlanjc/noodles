import React, { useState } from 'react'
import PropTypes from 'prop-types'

import CopyButton from './CopyButton'
import Icon from './Icon'

function csrfToken() {
  const meta = document.querySelector('meta[name="csrf-token"]')
  return meta ? meta.getAttribute('content') : ''
}

const ApiKeys = ({ initialTokens = [] }) => {
  const [tokens, setTokens] = useState(initialTokens)
  const [name, setName] = useState('')
  const [submitting, setSubmitting] = useState(false)
  const [error, setError] = useState(null)

  const handleCreate = e => {
    e.preventDefault()
    const trimmed = name.trim()
    if (!trimmed || submitting) return

    setSubmitting(true)
    setError(null)

    fetch('/api/v1/tokens', {
      method: 'POST',
      credentials: 'same-origin',
      headers: {
        'Content-Type': 'application/json',
        Accept: 'application/json',
        'X-CSRF-Token': csrfToken()
      },
      body: JSON.stringify({ name: trimmed })
    })
      .then(res => res.json().then(body => ({ ok: res.ok, body })))
      .then(({ ok, body }) => {
        if (!ok) {
          setError(body.error || 'Could not create API key.')
          return
        }
        setTokens(prev => [body, ...prev])
        setName('')
      })
      .catch(() => setError('Could not create API key.'))
      .finally(() => setSubmitting(false))
  }

  const handleDelete = id => {
    setError(null)
    fetch(`/api/v1/tokens/${id}`, {
      method: 'DELETE',
      credentials: 'same-origin',
      headers: {
        Accept: 'application/json',
        'X-CSRF-Token': csrfToken()
      }
    })
      .then(res => {
        if (res.ok) {
          setTokens(prev => prev.filter(t => t.id !== id))
        } else {
          setError('Could not delete API key.')
        }
      })
      .catch(() => setError('Could not delete API key.'))
  }

  const hasNewToken = tokens.some(t => Boolean(t.token))

  return (
    <div data-behavior="api_keys">
      <form onSubmit={handleCreate} className="flex fac mts">
        <input
          type="text"
          value={name}
          onChange={e => setName(e.target.value)}
          placeholder="New key name"
          aria-label="New API key name"
          maxLength={100}
          required
          className="text-input flex-auto mrs"
        />
        <button type="submit" disabled={submitting || !name.trim()} className="btn btn-sm bg-blue fsn">
          Create
        </button>
      </form>

      {error && <p className="red f5 mts mbn">{error}</p>}

      {hasNewToken && (
        <p className="grey-3 f5 mts mbn">
          Copy your new key now—you won’t be able to see it again.
        </p>
      )}

      {tokens.length === 0 ? (
        <p className="grey-3 f5 mts mbn">No API keys yet.</p>
      ) : (
        <ul className="list-reset man mts">
          {tokens.map(item => (
            <li
              key={item.id}
              data-behavior="api_key_item"
              className="flex fac fjb pvs border-bottom"
            >
              <div className="flex-auto mrs" style={{ minWidth: 0 }}>
                <div className="b f4 truncate">{item.name}</div>
                {item.token ? (
                  <code className="mono f5 grey-1 db" style={{ wordBreak: 'break-all' }}>
                    {item.token}
                  </code>
                ) : (
                  <code className="mono f5 grey-3 db">{`${item.token_prefix}…`}</code>
                )}
              </div>
              <div className="flex fac fsn">
                {item.token && (
                  <CopyButton value={item.token} label="Copy key" className="mrs" />
                )}
                <button
                  type="button"
                  onClick={() => handleDelete(item.id)}
                  aria-label="Delete key"
                  className="flex-i fac bw0 pointer tooltipped tooltipped--n red"
                  style={{ background: 'transparent', padding: 0 }}
                >
                  <Icon glyph="delete" size={20} />
                </button>
              </div>
            </li>
          ))}
        </ul>
      )}
    </div>
  )
}

ApiKeys.propTypes = {
  initialTokens: PropTypes.arrayOf(
    PropTypes.shape({
      id: PropTypes.number.isRequired,
      name: PropTypes.string.isRequired,
      token_prefix: PropTypes.string.isRequired,
      token: PropTypes.string
    })
  )
}

export default ApiKeys
