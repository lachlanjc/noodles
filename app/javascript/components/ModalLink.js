import React, { Component } from 'react'

import Button from './Button'

class ModalLink extends Component {
  componentDidMount() {
    totalModalize()
  }

  render() {
    const { name, is = 'a', ...props } = this.props
    const Tag = is == 'btn' ? Button : is
    return <Tag {...props} href={`#${name}`} data-behavior="modal_trigger" />
  }
}

export default ModalLink
