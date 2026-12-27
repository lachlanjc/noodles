import React, { useEffect, useRef } from 'react'
import { Editor } from '@tiptap/core'
import StarterKit from '@tiptap/starter-kit'
import { Markdown } from '@tiptap/markdown'

const FIELD_SELECTOR = '[data-behavior~=composer_field]'

function Composer({ name, id }) {
  const containerRef = useRef(null)

  useEffect(() => {
    const fieldSelector = `${FIELD_SELECTOR}[name='${name}']`
    const fieldEl = document.querySelector(fieldSelector)
    const initialValue = fieldEl ? fieldEl.value || '' : ''

    const editor = new Editor({
      element: containerRef.current,
      extensions: [StarterKit, Markdown.configure({ markedOptions: { breaks: true } })],
      content: initialValue,
      contentType: 'markdown',
      editorProps: {
        attributes: {
          spellcheck: 'true',
          autocapitalize: 'sentences',
          autocomplete: 'on',
          autocorrect: 'on'
        },
        clipboardTextSerializer: slice =>
          editor.markdown.serialize({
            type: 'doc',
            content: slice.content.toJSON() || []
          }),
        handlePaste: (_view, event) => {
          const text = event.clipboardData && event.clipboardData.getData('text/plain')
          if (!text) return false
          editor.commands.insertContent(text, { contentType: 'markdown' })
          return true
        }
      },
      onUpdate: ({ editor: currentEditor }) => {
        const targetField = document.querySelector(fieldSelector)
        if (targetField) targetField.value = currentEditor.getMarkdown()
      }
    })

    return () => {
      editor.destroy()
    }
  }, [name])

  return <div ref={containerRef} id={id} />
}

export default Composer
