import React from 'react'
import Icon from './Icon'

const RecipeListComplication = ({ is = 'a', tooltip, glyph, color = 'grey-3', ...props }) => {
  const Component = is
  return (
    <Component
      className={N.cxs(['dib mlm lh0 pointer tooltipped', color])}
      aria-label={tooltip}
      children={<Icon glyph={glyph} />}
      {...props}
    />
  )
}

export default RecipeListComplication
