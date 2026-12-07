const esbuild = require('esbuild')

const isProduction =
  process.env.RAILS_ENV === 'production' ||
  process.env.NODE_ENV === 'production'
const isTest =
  process.env.RAILS_ENV === 'test' ||
  process.env.NODE_ENV === 'test'
const nodeEnv = isProduction || isTest ? 'production' : 'development'
const watch = process.argv.includes('--watch')

const buildOptions = {
  entryPoints: {
    application: 'app/javascript/application.js',
    components: 'app/javascript/packs/components.js',
    home: 'app/javascript/home.js',
    explore: 'app/javascript/explore.js'
  },
  outdir: 'app/assets/builds',
  bundle: true,
  sourcemap: !isProduction,
  format: 'iife',
  target: ['es2018'],
  minify: isProduction,
  loader: { '.js': 'jsx' },
  publicPath: '/assets',
  define: {
    global: 'window',
    'process.env.NODE_ENV': JSON.stringify(nodeEnv)
  }
}

async function run() {
  if (watch) {
    const ctx = await esbuild.context(buildOptions)
    await ctx.watch()
    console.log('esbuild watching app/javascript/packs/components.js...')
  } else {
    await esbuild.build(buildOptions)
  }
}

run().catch(err => {
  console.error(err)
  process.exit(1)
})
