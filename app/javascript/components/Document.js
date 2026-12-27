import React from 'react'

const Document = ({ className, measure, mw, ...props }) => (
  <main
    {...props}
    className={N.cxs(['document', measure && 'measure', mw && `mw${mw || 7}`, className])}
  />
)

export default Document
