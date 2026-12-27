import React from 'react'

import { useViewTransitionCard } from '../useViewTransitionCard'
import CollectionListItem, {
  LAST_COLLECTION_KEY,
  applyCollectionViewTransition
} from './CollectionListItem'

const CollectionList = ({ collections, className }) => {
  useViewTransitionCard({
    storageKey: LAST_COLLECTION_KEY,
    cardSelector: '.coll-card',
    idAttr: 'data-collection-id',
    apply: applyCollectionViewTransition
  })

  return (
    <section className={N.cxs(['flex-grid', className])}>
      {collections.map(coll => (
        <CollectionListItem coll={coll} key={`coll-${coll.id}`} />
      ))}
    </section>
  )
}

export default CollectionList
