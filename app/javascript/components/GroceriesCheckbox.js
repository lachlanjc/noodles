import React, { Component } from 'react'

import Icon from './Icon'

class GroceriesCheckbox extends Component {
  constructor(props) {
    super(props)
    this.state = {
      completedAt: props.completedAt || null,
      deleted: false
    }
  }

  componentDidMount() {
    this.checkbox.onclick = e => {
      this.handleClick(e)
      N.track('complete-grocery', { name: this.props.name })
    }
    this.delete.onclick = e => {
      this.handleDelete(e)
    }
  }

  handleClick(e) {
    const completedAt = !this.state.completedAt ? new Date().toISOString() : null
    this.setState({ completedAt })

    const data = JSON.stringify({
      grocery: { completed_at: completedAt }
    })
    fetch(`/groceries/${this.props.id}`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': window.N?.csrfToken?.() || '',
        'X-Requested-With': 'XMLHttpRequest'
      },
      body: data
    })
  }

  handleDelete(e) {
    e.preventDefault()
    fetch(`/groceries/${this.props.id}`, {
      method: 'DELETE',
      headers: {
        'X-CSRF-Token': window.N?.csrfToken?.() || '',
        'X-Requested-With': 'XMLHttpRequest'
      }
    }).then(res => {
      if (res.ok) this.setState({ deleted: true })
    })
  }

  render() {
    const { name, id, completedAt, showCompleted = false, ...props } = this.props
    const completed = Boolean(this.state.completedAt)
    const date = showCompleted && new Date(completedAt).toLocaleDateString()
    const cx = {
      root: {
        position: 'relative',
        cursor: 'pointer',
        lineHeight: '1.125',
        textDecoration: completed && 'line-through',
        display: this.state.deleted && 'none'
      },
      box: {
        boxSizing: 'border-box',
        width: 22,
        height: 22,
        backgroundColor: completed ? '#7b8c32' : '#fffcf5',
        borderRadius: 6,
        borderStyle: completed ? null : 'solid',
        borderColor: '#e8e1c9',
        borderWidth: 1,
        transition: 'background-color .2s ease-out'
      }
    }
    return (
      <li className="groceries__item f4 flex fac w-100 mtm" style={cx.root}>
        <div
          className="flex fac flex-auto"
          ref={a => {
            this.checkbox = a
          }}
        >
          <div className="flex fac fjc fsn mrs" style={cx.box}>
            <Checkmark className={completed ? 'dib' : 'dn'} />
          </div>
          <span className="man">{name}</span>
        </div>
        <div className="flex fac" ref={a => (this.delete = a)}>
          <Icon glyph="delete" size={22} className="groceries__item__delete tooltipped red mls" />
        </div>
      </li>
    )
  }
}

export default GroceriesCheckbox

const Checkmark = ({ size = 14, ...props }) => (
  <svg
    viewBox="0 0 32 32"
    alt="checkmark icon"
    style={{ width: size, height: size }}
    {...props}
  >
    <path d="M1 14 L5 10 L13 18 L27 4 L31 8 L13 26 z" fill="#f9fafc" />
  </svg>
)
