import React from 'react'
import PropTypes from 'prop-types'

const LAST_COLLECTION_KEY = 'noodles:lastTransitionCollectionId'

export const getLastTransitionCollectionId = () => {
  try {
    return window.sessionStorage.getItem(LAST_COLLECTION_KEY)
  } catch (_e) {
    return null
  }
}

export const setLastTransitionCollectionId = id => {
  try {
    window.sessionStorage.setItem(LAST_COLLECTION_KEY, String(id))
  } catch (_e) {
    // Ignore storage errors
  }
}

export const applyCollectionViewTransition = card => {
  document
    .querySelectorAll('.coll-card [style*="view-transition-name"]')
    .forEach(el => {
      el.style.viewTransitionName = ''
    })
  if (!card) return
  const photoEl = card.querySelector('.coll-card__media')
  const titleEl = card.querySelector('.coll-card__title')
  if (photoEl) photoEl.style.viewTransitionName = 'collection-photo'
  if (titleEl) titleEl.style.viewTransitionName = 'collection-title'
}

const CollectionListItem = ({ coll }) => {
  const { id, path, photo, name, description } = coll
  const sx = {
    boxSizing: 'border-box',
    display: 'flex',
    flexDirection: 'column',
    justifyContent: 'center',
    backgroundImage: `url('${photo}')`,
    width: '100%'
  }

  const desc = !_.isEmpty(description)

  return (
    <article data-collection-id={id} className="coll-card card pan flex-grid__item flex">
      <a
        href={path}
        style={sx}
        className="coll-card__media pam pvl rounded image-header tc bg-center bg-no-repeat bg-cover"
      >
        <h2 className="coll-card__title f1 white mtn mbs">{name}</h2>
        {desc && (
          <p
            className="f3 white lh-title mvn wbw"
            children={_.truncate(description, { length: 140 })}
          />
        )}
      </a>
    </article>
  )
}

export default CollectionListItem

CollectionListItem.propTypes = {
  coll: PropTypes.object.isRequired
}
