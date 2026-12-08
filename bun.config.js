import fs from 'fs'
import path from 'path'

const isProduction =
  process.env.RAILS_ENV === 'production' ||
  process.env.NODE_ENV === 'production'
const isTest =
  process.env.RAILS_ENV === 'test' ||
  process.env.NODE_ENV === 'test'
const nodeEnv = isProduction || isTest ? 'production' : 'development'
const watch = process.argv.includes('--watch')

const config = {
  entrypoints: [
    'app/javascript/application.js',
    'app/javascript/components.js',
    'app/javascript/home.js',
    'app/javascript/explore.js'
  ],
  outdir: 'app/assets/builds',
  target: 'browser',
  format: 'iife',
  naming: '[name].[ext]',
  sourcemap: isProduction ? 'none' : 'linked',
  minify: isProduction,
  jsx: { runtime: 'classic' },
  define: {
    global: 'window',
    'process.env.NODE_ENV': JSON.stringify(nodeEnv)
  }
}

async function build() {
  const result = await Bun.build(config)
  if (!result.success) {
    for (const log of result.logs) console.error(log)
    if (!watch) process.exit(1)
  }
}

await build()

if (watch) {
  let timer
  console.log('Watching app/javascript...')
  fs.watch(path.resolve('app/javascript'), { recursive: true }, () => {
    clearTimeout(timer)
    timer = setTimeout(build, 50)
  })
}
