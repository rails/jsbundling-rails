apply "#{__dir__}/../install.rb"
apply "#{__dir__}/../install_procfile.rb"

say "Install esbuild"
if Jsbundling::PackageManager.package_manager == :pnpm && `pnpm add --help`.include?("--allow-build")
  run "pnpm add --allow-build=esbuild --save-dev esbuild"
else
  run Jsbundling::PackageManager.add_command("esbuild", dev: true)
end

say "Add build script"
build_script = "esbuild app/javascript/*.* --bundle --sourcemap --format=esm --outdir=app/assets/builds --public-path=/assets"

case `npx -v`.to_f
when 7.1...8.0
  run %(npm set-script build "#{build_script}")
  run Jsbundling::PackageManager.build_command
when (8.0..)
  run %(npm pkg set scripts.build="#{build_script}")
  run Jsbundling::PackageManager.build_command
else
  say %(Add "scripts": { "build": "#{build_script}" } to your package.json), :green
end
