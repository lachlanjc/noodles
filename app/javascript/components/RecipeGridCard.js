import React from 'react'
import PropTypes from 'prop-types'
import Icon, { CollectionsIcon } from './Icon'

const RecipeGridCard = ({ recipe, pub }) => {
  const { title, description, photo_url, path, public_path } = recipe
  const link = pub ? public_path : path
  const hasPhoto = Boolean(photo_url)

  return (
    <li className={N.cxs(['recipe-card', hasPhoto && 'recipe-card--photo'])}>
      {hasPhoto && (
        <>
          <img
            src={photo_url}
            alt=""
            loading="lazy"
            decoding="async"
            className="recipe-card__img"
          />
          <div className="recipe-card__scrim" aria-hidden="true" />
        </>
      )}
      <a
        href={link}
        className={N.cxs(['link-reset recipe-card__link', hasPhoto && 'white'])}
      >
        <h3 className={N.cxs(['recipe-card__title f3', hasPhoto && 'white'])}>
          {title}
        </h3>
        {!hasPhoto && description && (
          <p className="recipe-card__desc text grey-3 f5">{description}</p>
        )}
        <div
          className={N.cxs([
            'recipe-card__meta flex fac',
            hasPhoto ? 'white' : 'grey-3'
          ])}
        >
          {recipe.collections && <CollectionsIcon size={20} className="mrs" />}
          {recipe.notes && <Icon glyph="card-text" size={20} className="mrs" />}
          {/https?/i.test(recipe.source || '') && (
            <Icon glyph="web" size={20} className="mrs" />
          )}
          {recipe.favorite && (
            <Icon
              glyph="like-fill"
              size={20}
              className={hasPhoto ? 'white' : 'pink'}
            />
          )}
        </div>
      </a>
    </li>
  )
}

RecipeGridCard.propTypes = {
  recipe: PropTypes.object.isRequired,
  pub: PropTypes.bool
}

export default RecipeGridCard
