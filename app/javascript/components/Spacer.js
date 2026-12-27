import React from 'react'

const Spacer = ({ x, y, style, ...props }) => (
  <div
    {...props}
    style={{
      width: x,
      height: y,
      ...style
    }}
  />
)

export default Spacer
