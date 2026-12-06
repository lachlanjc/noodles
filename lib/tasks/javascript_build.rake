namespace :javascript do
  desc 'Build JavaScript bundle with esbuild (jsbundling-rails compatible shim for Rails 5.2)'
  task :build do
    unless system('yarn build')
      raise 'javascript:build failed: ensure yarn and esbuild dependencies are installed.'
    end
  end
end

if Rake::Task.task_defined?('assets:precompile')
  Rake::Task['assets:precompile'].enhance(['javascript:build'])
end

if Rake::Task.task_defined?('test:prepare')
  Rake::Task['test:prepare'].enhance(['javascript:build'])
end
