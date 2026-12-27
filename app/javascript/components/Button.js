import React from 'react'

const Button = ({ is, href, serif, color = 'blue', primary, sm, className, ...props }) => {
  const Tag = is || (!href ? 'button' : 'a')
  const cx = [
    'btn',
    sm && 'btn-sm',
    primary && 'btn--primary',
    color && `bg-${color}`,
    serif && 'serif',
    className
  ]
  return <Tag {...props} href={href} className={N.cxs(cx)} />
}

export default Button
