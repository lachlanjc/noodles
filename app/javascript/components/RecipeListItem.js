import React from 'react'
import PropTypes from 'prop-types'
import Icon from './Icon'
import SourcePreview from './SourcePreview'

export const RecipeMetaIcons = ({
  recipe,
  size = 24,
  iconClass = 'mls',
  showPhoto = true,
  light = false
}) => {
  const items = [
    recipe.collections && { glyph: 'apps', label: 'In a collection' },
    recipe.notes && { glyph: 'card-text', label: 'Has notes' },
    showPhoto && recipe.photo_url && { glyph: 'photo', label: 'Has photo' },
    recipe.favorite && {
      glyph: 'like-fill',
      label: 'Favorite',
      className: light ? 'white' : 'pink'
    }
  ].filter(Boolean)

  return items.map(({ glyph, label, className }) => (
    <span key={glyph} title={label} aria-label={label} className={N.cxs(['flex fac', iconClass])}>
      <Icon glyph={glyph} size={size} className={className} />
    </span>
  ))
}

const RecipeListItem = ({ recipe, pub, showSource = true }) => {
  const { title, source, author, path, public_path } = recipe
  const subtitle = showSource
    ? source && <SourcePreview source={source} size={14} />
    : author && <span className="truncate">{author}</span>

  return (
    <li className="border-top feel pam">
      <a href={pub ? public_path : path} className="link-reset">
        <div className="fr dn-p grey-3 flex fac" style={{ opacity: 0.75 }}>
          <RecipeMetaIcons recipe={recipe} size={24} iconClass="mls" />
        </div>
        <h3 className="man">{title}</h3>
        {subtitle && <p className="man text grey-3 f5">{subtitle}</p>}
      </a>
    </li>
  )
}

RecipeListItem.propTypes = {
  recipe: PropTypes.object.isRequired,
  pub: PropTypes.bool,
  showSource: PropTypes.bool
}

export default RecipeListItem
