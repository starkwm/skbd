# skbd in Blood

A port of `skbd` to [Blood](https://blood-lang.org/), with no C sources. Hot keys, key names and the run loop come from [stark-blood](https://github.com/starkwm/stark-blood). It reads the same configuration, takes the same options and uses the same lock file as the Swift version, so only one of the two can run at a time.

Requires Blood 0.0.19 on Apple silicon. Blood is pre-alpha and changes without backward compatibility, so newer compilers may need source changes.

```sh
blood test            # Run tests
blood build -o skbd   # Optimized build
./skbd --config ~/.config/skbd/skbdrc
```

Grant the built executable Accessibility permission, as described in [getting started](../docs/getting-started.md#grant-accessibility-permission).

## Code

| File                                                               | Contents                                                |
| ------------------------------------------------------------------ | ------------------------------------------------------- |
| `main.blood`, `cli.blood`                                          | Startup and options                                     |
| `daemon.blood`                                                     | Handling key presses, signals and changes               |
| `lexer.blood`, `parser.blood`                                      | The configuration language                              |
| `loader.blood`, `watcher.blood`                                    | Reading configuration and watching it with `kqueue`     |
| `launcher.blood`                                                   | Starting commands                                       |
| `host.blood`                                                       | Instance lock and permission guidance                   |
| `mac.blood`                                                        | Every C declaration                                     |

Everything except starting commands runs on the main thread. Commands start on a serial dispatch queue whose thread has no Blood runtime state, so `launch` in `launcher.blood` must only make C calls.

## Differences from the Swift version

- Shortcuts follow the keyboard layout when it changes. If the new layout lacks a key the configuration uses, the old bindings stay.
- Help and usage errors call the command `skbd`; the Swift version prints `arguments`.
- Usage errors do not suggest similar option names, and `-c -h` prints help.
- Files hidden only by the Finder's hidden flag are loaded from a configuration directory. Dotfiles are still skipped.
