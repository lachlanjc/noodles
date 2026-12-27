import React, { useLayoutEffect } from 'react'
import PropTypes from 'prop-types'

import CollectionListItem, {
  applyCollectionViewTransition,
  getLastTransitionCollectionId,
  setLastTransitionCollectionId
} from './CollectionListItem'

const CollectionList = ({ collections, className }) => {
  useLayoutEffect(() => {
    const lastId = getLastTransitionCollectionId()
    if (lastId) {
      applyCollectionViewTransition(
        document.querySelector(`.coll-card[data-collection-id="${lastId}"]`)
      )
    }

    const onCaptureClick = e => {
      const card = e.target.closest?.('.coll-card')
      if (!card) return
      setLastTransitionCollectionId(card.dataset.collectionId)
      applyCollectionViewTransition(card)
    }
    document.addEventListener('click', onCaptureClick, true)
    return () => document.removeEventListener('click', onCaptureClick, true)
  }, [])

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
