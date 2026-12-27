import React, { useState, useRef, useLayoutEffect } from 'react'
import PropTypes from 'prop-types'
import { readSession, writeSession } from '../storage'
import { RecipeMetaIcons } from './RecipeListItem'
import SourcePreview from './SourcePreview'

const loadedImages = new Set()
export const LAST_RECIPE_KEY = 'noodles:lastTransitionRecipeId'

export const applyCardViewTransition = card => {
  document
    .querySelectorAll('.recipe-card[style*="view-transition-name"], .recipe-card [style*="view-transition-name"]')
    .forEach(el => {
      el.style.viewTransitionName = ''
    })
  if (!card) return
  const mediaEl = card.querySelector('.recipe-card__media')
  const titleEl = card.querySelector('.recipe-card__title')
  if (mediaEl) {
    mediaEl.style.viewTransitionName = 'recipe-photo'
  } else {
    card.style.viewTransitionName = 'recipe-card'
  }
  if (titleEl) titleEl.style.viewTransitionName = 'recipe-title'
}

export const getLastTransitionRecipeId = () => readSession(LAST_RECIPE_KEY)
export const setLastTransitionRecipeId = id => writeSession(LAST_RECIPE_KEY, String(id))

const RecipeGridCard = ({ recipe, pub, showSource = false }) => {
  const { title, description, photo_url, source, path, public_path } = recipe
  const hasPhoto = Boolean(photo_url)
  const [imgLoaded, setImgLoaded] = useState(() => hasPhoto && loadedImages.has(photo_url))
  const imgRef = useRef(null)

  useLayoutEffect(() => {
    if (hasPhoto && imgRef.current?.complete && imgRef.current.naturalWidth > 0) {
      loadedImages.add(photo_url)
      setImgLoaded(true)
    }
  }, [hasPhoto, photo_url])

  const handleImgLoad = () => {
    loadedImages.add(photo_url)
    setImgLoaded(true)
  }

  return (
    <li
      data-recipe-id={recipe.id}
      className={N.cxs(['recipe-card', hasPhoto && 'recipe-card--photo'])}
    >
      {hasPhoto && (
        <div className="recipe-card__media">
          <img
            ref={imgRef}
            src={photo_url}
            alt=""
            loading="lazy"
            decoding="async"
            onLoad={handleImgLoad}
            className={N.cxs(['recipe-card__img', imgLoaded && 'recipe-card__img--loaded'])}
          />
          <div className="recipe-card__scrim" aria-hidden="true" />
        </div>
      )}
      <a
        href={pub ? public_path : path}
        className={N.cxs(['link-reset recipe-card__link', hasPhoto && 'white'])}
      >
        {showSource && source && (
          <SourcePreview
            source={source}
            size={14}
            className={N.cxs(['recipe-card__source f5 mbs', hasPhoto ? 'white' : 'grey-3'])}
          />
        )}
        <h3 className={N.cxs(['recipe-card__title f3', hasPhoto && 'white'])}>{title}</h3>
        {!hasPhoto && description && (
          <p className="recipe-card__desc text grey-3 f5">{description}</p>
        )}
        <div className={N.cxs(['recipe-card__meta flex fac', hasPhoto ? 'white' : 'grey-3'])}>
          <RecipeMetaIcons
            recipe={recipe}
            size={20}
            iconClass="mrs"
            showPhoto={false}
            light={hasPhoto}
          />
        </div>
      </a>
    </li>
  )
}

RecipeGridCard.propTypes = {
  recipe: PropTypes.object.isRequired,
  pub: PropTypes.bool,
  showSource: PropTypes.bool
}

export default RecipeGridCard
