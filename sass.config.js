const fs = require('fs')
const path = require('path')
const sass = require('sass')

const isProduction =
  process.env.RAILS_ENV === 'production' ||
  process.env.NODE_ENV === 'production'

const loadPath = path.resolve(__dirname, 'app/assets/stylesheets')
const outDir = path.resolve(__dirname, 'app/assets/builds')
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
