import React from 'react'

import Button from './Button'
import Icon from './Icon'
import ModalLink from './ModalLink'
import GroceriesMini from './GroceriesMini'
import CollectionsMini from './CollectionsMini'

const RecipesHomeSidebar = ({
  collections = [],
  groceries = [],
  hideModules = false,
  ...props
}) => (
  <div className="dn-p">
    <div className="flex flex-rows fjb mbm" style={{ gap: '0.75rem' }}>
      <Button primary color="green" href="/recipes/new" className="flex-i fac">
        <Icon glyph="post" size={28} />
        <span>New recipe</span>
      </Button>
      <ModalLink primary is="btn" name="import" color="blue" className="flex-i fac">
        <Icon glyph="link" size={28} />
        <span>Import</span>
      </ModalLink>
    </div>
    {!hideModules && [
      <GroceriesMini groceries={groceries} key="groceries" />,
      <CollectionsMini collections={collections} key="collections" />
    ]}
  </div>
)

export default RecipesHomeSidebar
