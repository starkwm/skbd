<p align="center">
    <img src="docs/skbd-banner.png" alt="skbd" width="600">
</p>

# skbd

Keyboard shortcut daemon for macOS.

`skbd` binds keyboard shortcuts to shell commands. Configure modifiers, pass key presses through to applications, and disable shortcuts for selected applications. Configuration changes reload automatically.

## Requirements

- macOS 26 or later
- Apple silicon for Homebrew installs
- Swift 6.4 or later when building from source
- Accessibility permission for `skbd`

## Quick start

```sh
brew tap starkwm/formulae
brew install starkwm/formulae/skbd@2
```

Create `~/.config/skbd/skbdrc` with a binding:

```text
cmd + shift - k: open -a Terminal
```

Grant Accessibility permission before starting `skbd`. On macOS 27.3 or later, add the executable in System Settings > Privacy & Security > System & App Protection Override and re-add it after each upgrade or rebuild. See [getting started](docs/getting-started.md#grant-accessibility-permission).

Start the daemon now and at login:

```sh
brew services start skbd@2
```

See [getting started](docs/getting-started.md) for source builds, or the [configuration guide](docs/configuration.md) for file loading and automatic reloads.

## Documentation

Read the docs on [stark.software/skbd](https://stark.software/skbd/) or browse the [documentation index](docs/index.md).

- [Getting started](docs/getting-started.md): requirements, installation, permissions, and source builds.
- [Configuration](docs/configuration.md): files, directories, automatic reloads, and application block lists.
- [Key bindings](docs/key-bindings.md): shortcut syntax, passthrough, and shell commands.
- [Modifiers and keys](docs/key-bindings.md#modifiers): modifier names, named keys, and key codes.
- [Command line](docs/cli.md): daemon startup, configuration paths, help, and version information.
- [Development](docs/development.md): build, test, and formatting commands.

For editor syntax highlighting, see [tree-sitter-skbdrc](https://github.com/starkwm/tree-sitter-skbdrc).

For an experimental port to the Blood language, see [skbd-blood](https://github.com/starkwm/skbd-blood).

## License

BSD 3-Clause. See [LICENSE](LICENSE).
