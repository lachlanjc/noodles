import React from 'react'

const BlankSlate = ({ margin, className, ...props }) => (
  <article
    {...props}
    className={N.cxs(['measure border rounded pal tc mx-auto', margin || 'mvl', className])}
    style={{
      borderWidth: 2,
      borderStyle: 'dashed'
    }}
  />
)

export default BlankSlate
