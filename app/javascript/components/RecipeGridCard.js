import React, { useState, useRef, useEffect } from 'react'
import PropTypes from 'prop-types'
import { RecipeMetaIcons } from './RecipeListItem'
import SourcePreview from './SourcePreview'

const RecipeGridCard = ({ recipe, pub, showSource = false }) => {
  const { title, description, photo_url, source, path, public_path } = recipe
  const hasPhoto = Boolean(photo_url)
  const [imgLoaded, setImgLoaded] = useState(false)
  const imgRef = useRef(null)

  useEffect(() => {
    if (hasPhoto && imgRef.current?.complete) setImgLoaded(true)
  }, [hasPhoto, photo_url])

  const handleLinkClick = e => {
    document
      .querySelectorAll('[style*="view-transition-name"]')
      .forEach(el => {
        el.style.viewTransitionName = ''
      })
    const card = e.currentTarget.closest('.recipe-card')
    const photoEl = card?.querySelector('.recipe-card__img')
    const titleEl = card?.querySelector('.recipe-card__title')
    if (photoEl) photoEl.style.viewTransitionName = 'recipe-photo'
    if (titleEl) titleEl.style.viewTransitionName = 'recipe-title'
  }

  return (
    <li className={N.cxs(['recipe-card', hasPhoto && 'recipe-card--photo'])}>
      {hasPhoto && (
        <>
          <img
            ref={imgRef}
            src={photo_url}
            alt=""
            loading="lazy"
            decoding="async"
            onLoad={() => setImgLoaded(true)}
            className={N.cxs(['recipe-card__img', imgLoaded && 'recipe-card__img--loaded'])}
          />
          <div className="recipe-card__scrim" aria-hidden="true" />
        </>
      )}
      <a
        href={pub ? public_path : path}
        onClick={handleLinkClick}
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
