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
  entryPoints: ['app/javascript/packs/components.js'],
  outdir: 'app/assets/builds',
  bundle: true,
  sourcemap: true,
  format: 'iife',
  target: ['es2018'],
  minify: isProduction,
  loader: { '.js': 'jsx' },
  publicPath: '/assets',
  banner: { js: '/* esbuild-bundle */' },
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
