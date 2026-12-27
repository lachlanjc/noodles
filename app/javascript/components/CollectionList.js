import React from 'react'
import PropTypes from 'prop-types'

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
      {_.map(collections, coll => (
        <CollectionListItem coll={coll} key={`coll-${coll.id}`} />
      ))}
    </section>
  )
}

CollectionList.propTypes = {
  collections: PropTypes.array.isRequired,
  className: PropTypes.string
}

export default CollectionList
