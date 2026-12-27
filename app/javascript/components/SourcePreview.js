import React from 'react'
import PropTypes from 'prop-types'

export const formatSourceLabel = source => {
  const value = _.trim(source)
  if (!value) return 'No source'

  const urlMatch = value.match(/https?:\/\/[^\s)]+/i)
  if (urlMatch) {
    try {
      return new URL(urlMatch[0]).hostname.replace(/^www\./i, '')
    } catch (_e) {
      // Fall through to text cleanup
    }
  }

  return _.trim(value.replace(/\s*\([^)]*\)/g, '').split(',')[0]) || 'No source'
}

export const getSourceDomain = label =>
  label && label !== 'No source' && !/\s/.test(label) && label.includes('.')
    ? label
    : null

export const SourceFavicon = ({ domain, size = 14, className = 'mrs fsn' }) => (
  <img
    src={`https://www.google.com/s2/favicons?domain=${encodeURIComponent(domain)}&size=32`}
    alt=""
    width={size}
    height={size}
    loading="lazy"
    decoding="async"
    className={className}
    style={{ borderRadius: 2 }}
  />
)

const SourcePreview = ({ source, size = 14, className }) => {
  if (!_.trim(source)) return null
  const label = formatSourceLabel(source)
  const domain = getSourceDomain(label)

  return (
    <span className={N.cxs(['flex fac', className])}>
      {domain && <SourceFavicon domain={domain} size={size} />}
      <span className="truncate">{label}</span>
    </span>
  )
}

SourcePreview.propTypes = {
  source: PropTypes.string,
  size: PropTypes.number,
  className: PropTypes.string
}

export default SourcePreview
