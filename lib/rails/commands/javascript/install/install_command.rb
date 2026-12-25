require "jsbundling/package_manager"

module Rails
  module Command
    module Javascript
      # Adds options to the javascript:install:* Rake tasks, which can't parse any themselves.
      class InstallCommand < Base # :nodoc:
        hide_command!

        class_option :package_manager, type: :string, enum: (Jsbundling::PackageManager::MANAGERS.keys - [ :bun ]).map(&:to_s),
          desc: "Choose the package manager. Defaults to the one your lockfile belongs to, or yarn"

        def self.perform(command, args, config)
          # Rails 7.0 and earlier look up the help of a command named after the class, which doesn't exist here.
          if Rails::Command::HELP_MAPPINGS.include?(args.first)
            command_help(Thor::Base.shell.new, command)
          else
            super
          end
        rescue Thor::Error => error
          abort error.message
        end

        desc "esbuild", "Install esbuild"
        def esbuild(*args)
          install_with_rake "esbuild", args
        end

        desc "rollup", "Install rollup.js"
        def rollup(*args)
          install_with_rake "rollup", args
        end

        desc "webpack", "Install Webpack"
        def webpack(*args)
          install_with_rake "webpack", args
        end

        private
          # Remaining arguments are other tasks or Rake's own flags, such as --trace.
          def install_with_rake(bundler, args)
            if package_manager = options[:package_manager]
              # Thor uses the option's own name as the value when none is given.
              raise Thor::Error, "No value provided for option '--package-manager'" if package_manager == "package_manager"

              check_for_conflicting_package_manager(package_manager)

              # The task runs the installer in a new process.
              # Pass the package manager to the Rake task through an environment variable.
              ENV["JS_PACKAGE_MANAGER"] = package_manager
            end

            Rails::Command.find_by_namespace("rake").perform("javascript:install:#{bundler}", args, {})
          end

          # javascript:build would go on using the package manager detected from these files.
          def check_for_conflicting_package_manager(package_manager)
            detected = Jsbundling::PackageManager.detect_from_files(Rails::Command.root)

            if detected && detected.to_s != package_manager
              solution = detected == :bun ? "Omit the option, or remove its lockfile and bun.config.js first." :
                "Choose #{detected}, or remove its lockfile first."

              raise Thor::Error, "Cannot use #{package_manager} in an app with existing #{detected} files. #{solution}"
            end
          end
      end
    end
  end
end
