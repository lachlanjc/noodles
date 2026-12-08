import fs from 'fs'
import path from 'path'
import * as sass from 'sass'

const isProduction =
  process.env.RAILS_ENV === 'production' ||
  process.env.NODE_ENV === 'production'
const watch = process.argv.includes('--watch')

const loadPath = path.resolve('app/assets/stylesheets')
const outDir = path.resolve('app/assets/builds')
const entrypoints = ['application', 'home', 'embed']

function compileAll() {
  fs.mkdirSync(outDir, { recursive: true })

  for (const name of entrypoints) {
    const inputPath = path.join(loadPath, `${name}.scss`)
    const outputPath = path.join(outDir, `${name}.css`)
    const result = sass.compile(inputPath, {
      loadPaths: [loadPath],
      style: isProduction ? 'compressed' : 'expanded',
      silenceDeprecations: ['import', 'global-builtin', 'color-functions']
    })
    fs.writeFileSync(outputPath, result.css)
  }
}

compileAll()

if (watch) {
  let timer
  console.log('Watching app/assets/stylesheets...')
  fs.watch(loadPath, { recursive: true }, () => {
    clearTimeout(timer)
    timer = setTimeout(() => {
      try {
        compileAll()
      } catch (err) {
        console.error(err.message)
      }
    }, 50)
  })
}
