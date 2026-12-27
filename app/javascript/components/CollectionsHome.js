import React from 'react'

import CollectionList from './CollectionList'
import ModalLink from './ModalLink'
import Icon from './Icon'
import SplitLayout from './SplitLayout'

const CollectionsHome = ({ collections, ...props }) => (
  <SplitLayout
    heading="Collections"
    sidebar={
      <ModalLink is="btn" name="new" primary color="green" className="flex-i fac">
        <Icon glyph="plus" size={28} />
        <span>New collection</span>
      </ModalLink>
    }
    content={<CollectionList collections={collections} className="phm mtm mtn-ns" />}
  />
)

export default CollectionsHome
