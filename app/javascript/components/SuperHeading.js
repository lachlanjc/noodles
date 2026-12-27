import React from 'react'

const SuperHeading = ({ className, style, ...props }) => {
  const sx = {
    fontWeight: 800,
    lineHeight: 1,
    marginTop: 0,
    paddingBottom: N.space[2],
    ...style
  }
  const cx = 'superheading f1 f0-ns mbn mbl-ns border-bottom'
  return <h1 {...props} style={sx} className={N.cxs([cx, className])} />
}

export default SuperHeading
