import React from 'react'

const SectionHeader = ({ level = 1, className, children, ...props }) => {
  const Tag = `h${level}`
  const cx = ['section-header', className].join(' ')
  return (
    <Tag className={cx} {...props}>
      <span className="section-header__name" children={children} />
    </Tag>
  )
}

export default SectionHeader
