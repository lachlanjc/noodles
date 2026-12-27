import React from 'react'

import Button from './Button'
import Icon from './Icon'
import ModalLink from './ModalLink'

const CollectionSidebar = ({ id, createdAt, updatedAt }) => (
  <div className="dn-p">
    <div className="btn-cluster flex flex-rows" style={{ gap: '0.75rem' }}>
      <ModalLink primary is="btn" name="edit" color="blue" className="flex-i fac">
        <Icon glyph="edit" size={28} />
        <span>Edit</span>
      </ModalLink>
      <ModalLink primary is="btn" name="share" color="yellow" className="flex-i fac">
        <Icon glyph="share" size={28} />
        <span>Share</span>
      </ModalLink>
      <Button primary color="green" href={`/recipes/new?collection=${id}`} className="flex-i fac">
        <Icon glyph="post" size={28} />
        <span>New recipe</span>
      </Button>
    </div>
    <p className="grey-3 mtm mbn f5">Created on {new Date(createdAt).toLocaleDateString()}</p>
    {updatedAt !== createdAt && (
      <p className="grey-3 mtn mbn f5">Updated on {new Date(updatedAt).toLocaleDateString()}</p>
    )}
  </div>
)

export default CollectionSidebar
