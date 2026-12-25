import React, { useEffect, useState } from 'react'
import PropTypes from 'prop-types'

import Icon from './Icon'

const ShareButton = ({ url, title, label = 'Share', size = 20, className = '', ...props }) => {
  const [canShare, setCanShare] = useState(false)

  useEffect(() => {
    setCanShare(typeof navigator !== 'undefined' && typeof navigator.share === 'function')
  }, [])

  if (!canShare) {
    return null
  }

  const handleClick = () => {
    const data = title ? { url, title } : { url }
    navigator.share(data).catch(() => {})
  }

  return (
    <button
      type="button"
      onClick={handleClick}
      aria-label={label}
      className={N.cxs([
        'flex-i fac bw0 pointer tooltipped tooltipped--n grey-3 grey-2--hover',
        className
      ])}
      style={{ background: 'transparent', padding: 0 }}
      {...props}
    >
      <Icon glyph="share" size={size} />
    </button>
  )
}

ShareButton.propTypes = {
  url: PropTypes.string.isRequired,
  title: PropTypes.string,
  label: PropTypes.string,
  size: PropTypes.number,
  className: PropTypes.string
}

export default ShareButton
